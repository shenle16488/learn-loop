package com.learnloop.ai.service;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.learnloop.ai.dto.GradingResult;
import com.learnloop.ai.entity.AiCallLog;
import com.learnloop.ai.repository.AiCallLogRepository;
import com.learnloop.question.entity.Question;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.ai.chat.client.ChatClient;
import org.springframework.ai.openai.OpenAiChatOptions;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

@Slf4j
@Service
@RequiredArgsConstructor
public class AiGradingService {

    private final ChatClient.Builder chatClientBuilder;
    private final AiCallLogRepository aiCallLogRepository;
    private final ObjectMapper objectMapper;

    /** 逐条判定结果；分数与展示文案全部由 Java 依据它生成，避免模型自相矛盾 */
    record RubricVerdict(String verdict, String evidence) {
    }

    record AiGradeDraft(List<RubricVerdict> verdicts) {
    }

    private static final String GRADING_SYSTEM_PROMPT = """
            你是资深 Java 面试官，只做一件事：对【评分要点】逐条判定 HIT/PARTIAL/MISS，并摘抄用户原文做证据。

            【判定协议】
            - HIT：用户明确写出了该要点的核心结论且要素齐全，允许中文口语、允许与参考答案用词不同。
            - PARTIAL：写出了部分实质内容，但数量或深度不够。
            - MISS：完全没提及，或结论与正确机制相反，或只写了名词没有任何实质内容。
            术语中英对照视为同一物：时间单位=unit，阻塞队列=workQueue/BlockingQueue，
            线程工厂=threadFactory，拒绝策略=handler/RejectedExecutionHandler。

            【按要点类型对照判定，不允许自行放宽】
            | 要点类型 | MISS | PARTIAL | HIT |
            | 列举型（至少N种/7个参数） | 一个具体项都没列 | 列了但少于N | 列到N项即可 |
            | 解释型（为什么/原理） | 完全没提原因 | 说了原因但因果含糊 | 因果正确清楚 |
            | 普通概念型 | 没提 | 只写名词没展开 | 结论正确 |
            只写"拒绝策略"四个字且一个策略名都没列 = MISS。

            【硬性规则】
            1. 只有用户答案里能摘出对应原文才可判 HIT；靠推测、靠常识补全、靠参考答案扩展一律不算。
            2. 用户答案空泛、答非所问、只有"不知道/记不清"之类内容时，所有条目必须判 MISS。
            3. 执行流程类要点只看因果是否符合正确机制（核心线程→入队→扩到 max→拒绝），
               不要求用户按要点的书写顺序表达；把入队与扩容的先后颠倒才算 MISS。
            4. 不因表述简略、没用英文名、没分段而判 MISS。
            5. 列举型要点以要点里写明的数量为准，达到数量就是 HIT；绝不允许要求穷举所有可能取值，
               也不要求覆盖参考答案里出现的全部示例（拒绝策略 JDK 内置仅 4 种、自定义可无限，答 2 种即达标）。
               要点未写数量的，给出 1-2 个具体例子即算 HIT。

            【示例（另一道题，只示范判定粒度，禁止照抄文字）】
            要点：["保证可见性","禁止指令重排","不保证复合操作原子性"]
            用户答案：volatile 能让一个线程改了值另一个线程马上看到，但 i++ 这种还是会丢更新。
            判定：
            {"verdicts":[
              {"verdict":"HIT","evidence":"一个线程改了值另一个线程马上看到"},
              {"verdict":"MISS","evidence":"未提及指令重排或 happens-before"},
              {"verdict":"HIT","evidence":"i++ 这种还是会丢更新"}]}

            【输出】只输出这个 JSON，不要任何其他字段、不要 markdown、不要解释：
            {"verdicts":[{"verdict":"HIT|PARTIAL|MISS","evidence":"本题用户答案原文片段，≤30字；MISS 时写未提及的关键词"}]}
            verdicts 条数必须等于评分要点条数，顺序一一对应。
            """;

    public GradingResult grade(Long userId, Question question, String userAnswer) {
        long start = System.currentTimeMillis();
        try {
            List<String> rubricItems = rubricItems(question.getScoringRubric());

            // 只让模型做判定，分数与点评文字由本地生成
            AiGradeDraft draft = chatClientBuilder.build()
                    .prompt()
                    .options(OpenAiChatOptions.builder()
                            .temperature(0.0)
                            .maxTokens(800)
                            .build())
                    .system(GRADING_SYSTEM_PROMPT)
                    .user(u -> u.text("""
                            【题目】{stem}
                            【参考答案】{reference}
                            【评分要点】{rubric}
                            【用户答案】{answer}
                            """)
                            .param("stem", question.getStem())
                            .param("reference", question.getReferenceAnswer())
                            .param("rubric", question.getScoringRubric())
                            .param("answer", userAnswer))
                    .call()
                    .entity(AiGradeDraft.class);

            List<RubricVerdict> verdicts = alignVerdicts(draft == null ? null : draft.verdicts(), rubricItems);
            int score = computeScore(verdicts);

            // 第二次调用：单独生成详解（flash 输出 ~2500 字，需 20-30 秒）
            String detailed = explain(question);

            GradingResult merged = new GradingResult(
                    score,
                    buildStrengths(verdicts, rubricItems),
                    buildMissedPoints(verdicts, rubricItems),
                    List.of(),
                    buildComment(verdicts, rubricItems),
                    detailed == null ? "" : detailed
            );
            saveLog(userId, System.currentTimeMillis() - start);
            return normalize(merged);
        } catch (Exception e) {
            log.warn("AI grading failed, fallback: {}", e.getMessage());
            saveLog(userId, System.currentTimeMillis() - start);
            return offlineFallback(userAnswer, question);
        }
    }

    /** 把模型返回的判定对齐到评分要点条数：缺的补 MISS，多的截断 */
    private List<RubricVerdict> alignVerdicts(List<RubricVerdict> raw, List<String> rubricItems) {
        List<RubricVerdict> aligned = new ArrayList<>();
        for (int i = 0; i < rubricItems.size(); i++) {
            RubricVerdict v = raw != null && i < raw.size() ? raw.get(i) : null;
            aligned.add(new RubricVerdict(
                    normalizeVerdict(v == null ? null : v.verdict()),
                    v == null || v.evidence() == null ? "" : v.evidence().trim()));
        }
        return aligned;
    }

    private String normalizeVerdict(String verdict) {
        if (verdict == null) {
            return "MISS";
        }
        return switch (verdict.trim().toUpperCase()) {
            case "HIT" -> "HIT";
            case "PARTIAL" -> "PARTIAL";
            default -> "MISS";
        };
    }

    /** HIT=1、PARTIAL=0.5、MISS=0，除以评分要点总数 */
    private int computeScore(List<RubricVerdict> verdicts) {
        if (verdicts.isEmpty()) {
            return 0;
        }
        double hit = 0;
        for (RubricVerdict v : verdicts) {
            switch (v.verdict()) {
                case "HIT" -> hit += 1;
                case "PARTIAL" -> hit += 0.5;
                default -> {
                }
            }
        }
        return Math.clamp((int) Math.round(100.0 * hit / verdicts.size()), 0, 100);
    }

    private List<String> buildStrengths(List<RubricVerdict> verdicts, List<String> rubricItems) {
        List<String> out = new ArrayList<>();
        for (int i = 0; i < verdicts.size(); i++) {
            RubricVerdict v = verdicts.get(i);
            if ("HIT".equals(v.verdict())) {
                String evidence = v.evidence().isEmpty() ? rubricItems.get(i) : v.evidence();
                out.add("第" + (i + 1) + "条命中：" + evidence);
            }
        }
        return out;
    }

    private List<String> buildMissedPoints(List<RubricVerdict> verdicts, List<String> rubricItems) {
        List<String> out = new ArrayList<>();
        for (int i = 0; i < verdicts.size(); i++) {
            RubricVerdict v = verdicts.get(i);
            if ("PARTIAL".equals(v.verdict())) {
                String evidence = v.evidence().isEmpty() ? "要素不全" : v.evidence();
                out.add("第" + (i + 1) + "条部分命中：" + evidence + "（关键内容未展开）");
            } else if ("MISS".equals(v.verdict())) {
                out.add("第" + (i + 1) + "条未覆盖：" + rubricItems.get(i));
            }
        }
        return out;
    }

    private String buildComment(List<RubricVerdict> verdicts, List<String> rubricItems) {
        long hit = verdicts.stream().filter(v -> "HIT".equals(v.verdict())).count();
        long partial = verdicts.stream().filter(v -> "PARTIAL".equals(v.verdict())).count();
        long miss = verdicts.size() - hit - partial;
        StringBuilder sb = new StringBuilder();
        sb.append("共 ").append(verdicts.size()).append(" 条要点：命中 ").append(hit)
                .append("、部分命中 ").append(partial).append("、未覆盖 ").append(miss).append("。");
        for (int i = 0; i < verdicts.size(); i++) {
            sb.append("第").append(i + 1).append("条").append(verdicts.get(i).verdict()).append(";");
        }
        for (int i = 0; i < verdicts.size(); i++) {
            if ("MISS".equals(verdicts.get(i).verdict())) {
                sb.append(" 优先补：").append(rubricItems.get(i));
                break;
            }
        }
        return sb.toString();
    }

    private List<String> rubricItems(String rubricJson) {
        List<String> items = new ArrayList<>();
        if (rubricJson == null || rubricJson.isBlank()) {
            return items;
        }
        try {
            var node = objectMapper.readTree(rubricJson);
            if (node.isArray()) {
                node.forEach(n -> items.add(n.asText()));
            }
        } catch (Exception e) {
            log.warn("parse rubric failed: {}", e.getMessage());
        }
        return items;
    }
    /** 为历史作答记录单独生成详细标准答案（不改变原评分） */
    public String explain(Question question) {
        try {
            String content = chatClientBuilder.build()
                    .prompt()
                    .options(OpenAiChatOptions.builder()
                            .temperature(0.3)
                            .maxTokens(8000)
                            .build())
                    .system("""
                            资深 Java 面试官 + 技术博客作者。输出详细标准详解，总字数 2000-2500 中文字，每句有实质信息。flash 模型能力有限，在有限字数内最大化密度。

                            【一句话回答】30 字结论。
                            【核心定义与机制】
                              - 英文 + 中文定义（紧凑）
                              - 解决什么问题（列具体痛点）
                              - 分步骤工作原理（每步 ≤30 字）
                              - 关键参数（表格：名称 | 类型 | 默认/典型值 | 后果）
                            【完整代码/配置示例】(≥25 行真代码，每行有关键中文注释)
                              Java 代码带 main 或测试演示。
                            【执行流程】初始 → [条件A?是→B/否→C] → D → [循环直到E] → 结束。
                            【概念对比】至少 2 组、每组 4 个维度，维度必须贴合题目领域
                              （并发题可用原子性/可见性/有序性；存储题用复杂度/IO/一致性；框架题用吞吐/扩展性/复杂度），
                              禁止套用与题目无关的维度。
                            【易错点与坑】(3-4 个，紧凑)
                              ❌错误代码 紧邻 ✅正确代码，每行注释。为什么踩(1句)。影响(1句)。
                            【面试追问方向】(3-4 个，每个 50 字答案)
                            【延伸阅读/实践建议】(2 个具体方向)

                            硬性要求：禁止省略号、"略"、灌水；术语首次附英文；只输出正文不要 JSON/markdown 标记。
                            """)
                    .user(u -> u.text("""
                            【题目】{stem}
                            【参考答案】{reference}
                            【评分要点】{rubric}
                            """)
                            .param("stem", question.getStem())
                            .param("reference", question.getReferenceAnswer())
                            .param("rubric", question.getScoringRubric()))
                    .call()
                    .content();
            return content == null ? null : content.trim();
        } catch (Exception e) {
            log.warn("AI explain failed: {}", e.getMessage());
            return null;
        }
    }

    private GradingResult normalize(GradingResult r) {
        return new GradingResult(
                Math.clamp(r.score() == null ? 0 : r.score(), 0, 100),
                r.strengths() == null ? List.of() : r.strengths(),
                r.missedPoints() == null ? List.of() : r.missedPoints(),
                r.wrongPoints() == null ? List.of() : r.wrongPoints(),
                r.comment() == null ? "" : r.comment(),
                r.detailedAnswer() == null ? "" : r.detailedAnswer()
        );
    }

    private GradingResult offlineFallback(String userAnswer, Question question) {
        int lengthScore = Math.min(40, userAnswer.length() / 20);
        int score = 40 + lengthScore;
        List<String> missed = new ArrayList<>();
        try {
            var rubric = objectMapper.readTree(question.getScoringRubric());
            rubric.forEach(p -> missed.add("未确认命中: " + p.asText()));
        } catch (Exception ignored) {
        }
        return new GradingResult(score, List.of("离线规则批改：答案长度达到基本要求"),
                missed, List.of(), "AI 服务暂不可用，本次为离线规则批改结果，仅供参考。",
                "（离线模式）参考答案：\n" + (question.getReferenceAnswer() == null ? "" : question.getReferenceAnswer()));
    }

    private void saveLog(Long userId, long latencyMs) {
        try {
            AiCallLog logRow = new AiCallLog();
            logRow.setUserId(userId);
            logRow.setScene("GRADE");
            logRow.setModel("glm-4-flash");
            logRow.setPromptTokens(0);
            logRow.setCompletionTokens(0);
            logRow.setLatencyMs((int) latencyMs);
            logRow.setCreatedAt(LocalDateTime.now());
            aiCallLogRepository.save(logRow);
        } catch (Exception e) {
            log.warn("save ai call log failed: {}", e.getMessage());
        }
    }
}
