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

    public GradingResult grade(Long userId, Question question, String userAnswer) {
        long start = System.currentTimeMillis();
        try {
            // 第一次调用：只做评分（短 JSON，flash 稳且快）
            GradingResult gradingOnly = chatClientBuilder.build()
                    .prompt()
                    .options(OpenAiChatOptions.builder()
                            .temperature(0.2)
                            .maxTokens(1500)
                            .build())
                    .system("""
                            资深 Java 面试官。严格评分。输出 JSON（仅评分字段，不要 detailedAnswer）：
                            {
                              "score": 35,
                              "strengths": ["命中要点"],
                              "missedPoints": ["未命中要点"],
                              "wrongPoints": ["你的说法→为什么错→正确说法"],
                              "comment": "30字总结 + 逐条点评（每条引用用户原文片段→为什么→对应评分要点）。至少点名 3 处。"
                            }
                            score = 100 × 命中要点数 ÷ 总要点数，取整。只提关键词=半分。
                            strengths/missed/wrong 每一条必须具体到参数名、类名、方法名。comment 必须引用用户原文。
                            只输出 JSON，不要 markdown，不要额外文字。
                            """)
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
                    .entity(GradingResult.class);

            // 第二次调用：单独生成详解（flash 输出 ~2500 字，需 20-30 秒）
            String detailed = explain(question);

            // 合并
            GradingResult merged = new GradingResult(
                    gradingOnly.score(),
                    gradingOnly.strengths(),
                    gradingOnly.missedPoints(),
                    gradingOnly.wrongPoints(),
                    gradingOnly.comment(),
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
                            【概念对比】(至少 2 组，4 个维度)
                              原子性 | 可见性 | 有序性 | 性能开销 | 适用场景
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
