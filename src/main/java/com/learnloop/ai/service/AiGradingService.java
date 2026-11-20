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
import java.util.Arrays;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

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
            String detailed = enforceMistakePairs(question, explain(question));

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
                              - 关键参数（Markdown 表格，列固定为：参数名 | 中文含义与作用（20-40 字，说清"控制什么、默认值、调大调小会怎样"） | 类型 | 默认值/典型值 | 设错后果）
                            【选项逐个剖析】(仅当【选项】不为"无"时输出，非选择题整节跳过)
                              按 A/B/C/D 顺序每项一行：字母 选项原文 → 判定（正确/错误）→ 原因（≤60 字，说清机制、适用边界或与相近概念的差别）
                              错误选项必须指出它错在哪个具体概念、数值或适用场景，禁止只写"与题意不符""不全面"这类空话
                            【完整代码/配置示例】(≥25 行真代码，每行有关键中文注释)
                              Java 代码带 main 或测试演示。
                              代码铁律：只能用真实存在的类与 API（import 的类必须存在），示例必须能编译；
                              禁止编造 com.sun.tools.attach、agent dll/jar 之类的"运行期改 GC 参数"伪代码；
                              JVM/GC 参数只能通过启动命令行 -XX: 设置，禁止用 System.setProperty 冒充生效。
                            【执行流程】初始 → [条件A?是→B/否→C] → D → [循环直到E] → 结束。
                            【概念对比】必须是 Markdown 表格，禁止用嵌套编号列表罗列。至少 2 组，每组 4 个维度：
                              | 维度 | 方案A的具体名称 | 方案B的具体名称 | 差异要点 |
                              表头必须写真实方案名（如 G1 Mixed GC / G1 Full GC），不能写"方案A/方案B"；
                              维度必须贴合题目领域（并发题可用原子性/可见性/有序性；存储题用复杂度/IO/一致性；
                              框架题用吞吐/扩展性/复杂度），禁止套用与题目无关的维度。
                            【易错点与坑】(3-4 个，每个坑四行，紧凑)
                              ❌错误代码：必须真的写错（缺参数/顺序颠倒/用错 API/漏判空/边界判断错）
                              ✅正确代码：与上面错误代码存在实质差异
                              为什么踩：(1句，点明该差异导致的后果)
                              影响：(1句)
                            【面试追问方向】(3-4 个，每个 50 字答案)
                            【延伸阅读/实践建议】(2 个具体方向)

                            硬性要求：禁止省略号、"略"、灌水；术语首次附英文；只输出正文（不要用 ``` 包裹整篇），
                            所有表格必须使用标准 Markdown 表格语法（表头行 + |---| 分隔行 + 数据行），表格前后各留一个空行。
                            事实准确性铁律（以下是最常写错的知识点，禁止再犯）：
                              1. G1 的 Mixed GC 停顿是毫秒级（通常几十 ms），Full GC 是秒级，严禁写反
                              2. IHOP（InitiatingHeapOccupancyPercent）是"整堆占用率"阈值，默认 45%，
                                 不是"老年代占老年代的比例"；JDK 9+ 默认开启自适应 IHOP（-XX:+UseAdaptiveIHOP）
                              3. G1HeapWastePercent 默认值是 5%（不是 45%），含义是允许浪费的堆空间占比上限
                              4. MaxGCPauseMillis 默认 200ms，是"目标值"而非"保证值"
                              5. 参数默认值必须准确；不确定具体数值时写"取决于 JDK 版本"，严禁编造
                            【易错点与坑】铁律：
                              1. ❌ 与 ✅ 必须是两段真正不同的代码；去掉注释后必须不同；
                                 禁止仅靠注释/标签/全角标点/空格区分
                              2. 为什么踩里描述的差异必须在两段代码里真实存在；
                                 禁止编造代码里没有的概念（如注释说"静态方法"但代码里没有 static）
                              3. 影响必须是具体运行时会出现的问题（NPE/死锁/编译错误/性能骤降），
                                 禁止"可能导致内存泄漏或错误访问"这类模糊套话
                              4. 坑必须贴合原题考点；严禁堆砌与题目无关的 Java 内存/GC 概念（置 null 释放引用不是最佳实践；lambda 闭包只要 effectively final 就可以跨线程访问，不会编译错误）
                              5. 找不到真实错误写法就换一个坑，严禁凑数。
                            """)
                    .user(u -> u.text("""
                            【题目】{stem}
                            【选项】{options}
                            【参考答案】{reference}
                            【评分要点】{rubric}
                            """)
                            .param("stem", question.getStem())
                            .param("options", formatOptions(question.getOptions()))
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

    /** 把选项 JSON（[{key,text}]）格式化为逐行文本；非选择题返回"无" */
    private String formatOptions(String optionsJson) {
        if (optionsJson == null || optionsJson.isBlank()) {
            return "无";
        }
        try {
            var arr = objectMapper.readTree(optionsJson);
            List<String> lines = new ArrayList<>();
            arr.forEach(o -> {
                String key = o.path("key").asText();
                String text = o.path("text").asText();
                if (!key.isBlank() || !text.isBlank()) {
                    lines.add(key + ". " + text);
                }
            });
            return lines.isEmpty() ? "无" : String.join("\n", lines);
        } catch (Exception e) {
            return "无";
        }
    }

    /** 详解里的一段代码：行区间、标记类型（1=错误 2=正确 0=未知）、归一化代码 */
    private record CodeSpan(int startLine, int endLine, int kind, String normalized) {
    }

    /**
     * 详解生成后的确定性校验：同一组 ❌错误代码 / ✅正确代码 必须是两段真正不同的代码。
     * 三类失败都会触发 repair：
     *   (a) 代码本体相同（靠注释/标签/空格区分）
     *   (b) 两段都是伪代码/纯文字描述（norm 后不包含任何代码特征符号）
     *   (c) 代码不同但都是同一行简单赋值/声明，实质等价
     */
    private String enforceMistakePairs(Question question, String detailed) {
        if (detailed == null || detailed.isBlank()) {
            return detailed;
        }
        List<String> lines = Arrays.asList(detailed.split("\\R", -1));
        List<CodeSpan> spans = mistakeCodeSpans(lines);
        log.info("[易错点检测] questionId={}, spans.size={}", question.getId(), spans.size());
        for (int si = 0; si < spans.size(); si++) {
            CodeSpan s = spans.get(si);
            log.info("  span[{}] kind={} norm=[{}]", si, s.kind(), s.normalized());
        }

        List<Integer> dupIdx = duplicateCodeSpans(spans);
        List<Integer> fakeIdx = fakeCodeSpans(spans);
        log.info("[易错点检测] duplicateIdx={}, fakeIdx={}", dupIdx, fakeIdx);

        if (dupIdx.isEmpty() && fakeIdx.isEmpty()) {
            return detailed;
        }
        log.warn("详解输出存在无效代码对 questionId={} duplicateIdx={} fakeIdx={}",
                question.getId(), dupIdx, fakeIdx);

        String repaired = repairMistakeSection(question, detailed);
        if (repaired != null) {
            List<String> repairedLines = Arrays.asList(repaired.split("\\R", -1));
            List<CodeSpan> repairedSpans = mistakeCodeSpans(repairedLines);
            boolean ok = duplicateCodeSpans(repairedSpans).isEmpty() && fakeCodeSpans(repairedSpans).isEmpty();
            log.info("[易错点检测] repair 后 duplicate={} fake={}",
                    duplicateCodeSpans(repairedSpans).isEmpty(), fakeCodeSpans(repairedSpans).isEmpty());
            if (ok) {
                return repaired;
            }
            lines = repairedLines;
        }
        return dropDuplicateSpans(lines);
    }

    /** 「伪代码」判定：归一化后的内容里不含任何代码特征字符 */
    private List<Integer> fakeCodeSpans(List<CodeSpan> spans) {
        List<Integer> fake = new ArrayList<>();
        char[] features = "{}();=@<>[]&|?!.".toCharArray();
        for (int i = 0; i < spans.size(); i++) {
            CodeSpan s = spans.get(i);
            if (s.normalized() == null || s.normalized().isBlank()) {
                fake.add(i);
                continue;
            }
            boolean hasFeature = false;
            for (char c : features) {
                if (s.normalized().indexOf(c) >= 0) {
                    hasFeature = true;
                    break;
                }
            }
            if (!hasFeature) {
                fake.add(i);
            }
        }
        return fake;
    }

    /** 找出【易错点与坑】里「❌错误代码 紧跟 ✅正确代码、且代码本体相同」的块 */
    private List<Integer> duplicateSpans(List<String> lines) {
        return duplicateCodeSpans(mistakeCodeSpans(lines));
    }

    /** 直接对已收集的 spans 做两两比对（收 List<CodeSpan> 版，内部复用） */
    private List<Integer> duplicateCodeSpans(List<CodeSpan> spans) {
        List<Integer> dup = new ArrayList<>();
        for (int i = 0; i < spans.size() - 1; i++) {
            CodeSpan left = spans.get(i);
            CodeSpan right = spans.get(i + 1);
            if (left.kind() != 1 || right.kind() != 2) {
                continue;
            }
            if (!left.normalized().isEmpty() && left.normalized().equals(right.normalized())) {
                dup.add(i);
            }
        }
        return dup;
    }

    /**
     * 收集【易错点与坑】段内的代码：优先按 ``` 围栏切；没有围栏时按 ❌/✅ 标记切。
     * 不依赖具体标记写法，避免模型换一种排版就漏检。
     */
    private List<CodeSpan> mistakeCodeSpans(List<String> lines) {
        int from = 0;
        int to = lines.size();
        boolean found = false;
        for (int i = 0; i < lines.size(); i++) {
            String t = stripDecor(lines.get(i));
            if (t.startsWith("【易错点与坑】")) {
                from = i;
                found = true;
            } else if (found && t.startsWith("【")) {
                to = i;
                break;
            }
        }
        List<CodeSpan> fenced = fencedSpans(lines, from, to);
        return fenced.isEmpty() ? markedSpans(lines, from, to) : fenced;
    }

    private List<CodeSpan> fencedSpans(List<String> lines, int from, int to) {
        List<CodeSpan> spans = new ArrayList<>();
        int i = from;
        int floor = from;
        while (i < to) {
            if (!lines.get(i).trim().startsWith("```")) {
                i++;
                continue;
            }
            int start = i;
            StringBuilder sb = new StringBuilder();
            int j = i + 1;
            while (j < to && !lines.get(j).trim().startsWith("```")) {
                sb.append(lines.get(j)).append('\n');
                j++;
            }
            int end = Math.min(j, to - 1);
            spans.add(new CodeSpan(start, end, kindBefore(lines, start, floor), normalizeCode(sb.toString())));
            floor = end + 1;
            i = end + 1;
        }
        return spans;
    }

    /** 无围栏时的兜底：从 ❌/✅ 行开始收集到下一个标记或「为什么踩/影响」 */
    private List<CodeSpan> markedSpans(List<String> lines, int from, int to) {
        List<CodeSpan> spans = new ArrayList<>();
        int i = from;
        while (i < to) {
            String t = stripDecor(lines.get(i));
            int kind = markKind(t);
            if (kind == 0) {
                i++;
                continue;
            }
            int start = i;
            StringBuilder sb = new StringBuilder(t.substring(1));
            int j = i + 1;
            while (j < to) {
                String n = stripDecor(lines.get(j));
                if (markKind(n) != 0 || n.startsWith("【")
                        || n.startsWith("为什么") || n.startsWith("影响")) {
                    break;
                }
                sb.append('\n').append(lines.get(j));
                j++;
            }
            spans.add(new CodeSpan(start, j - 1, kind, normalizeCode(sb.toString())));
            i = j;
        }
        return spans;
    }

    /** 向上回看最近的 ❌/✅ 标记行，判断这段代码属于错误写法还是正确写法 */
    private int kindBefore(List<String> lines, int startLine, int floor) {
        for (int i = startLine - 1; i >= floor; i--) {
            int kind = markKind(stripDecor(lines.get(i)));
            if (kind != 0) {
                return kind;
            }
        }
        return 0;
    }

    /** 1=错误写法 2=正确写法 0=非标记行 */
    private int markKind(String decoratedLine) {
        if (decoratedLine.startsWith("❌") || decoratedLine.startsWith("✗")
                || decoratedLine.startsWith("×") || decoratedLine.startsWith("❎")) {
            return 1;
        }
        if (decoratedLine.startsWith("✅") || decoratedLine.startsWith("✓")
                || decoratedLine.startsWith("√")) {
            return 2;
        }
        return 0;
    }

    /** 去掉重复的那一段代码，保留后一段（正确写法） */
    private String dropDuplicateSpans(List<String> lines) {
        List<CodeSpan> spans = mistakeCodeSpans(lines);
        Set<Integer> drop = new HashSet<>();
        for (int idx : duplicateSpans(lines)) {
            CodeSpan s = spans.get(idx);
            for (int k = s.startLine(); k <= s.endLine(); k++) {
                drop.add(k);
            }
        }
        StringBuilder sb = new StringBuilder();
        for (int k = 0; k < lines.size(); k++) {
            if (!drop.contains(k)) {
                sb.append(lines.get(k)).append('\n');
            }
        }
        return sb.toString().trim();
    }

    /** 去掉 markdown 装饰前缀（*、-、>、#、加粗符号等），便于识别标记行 */
    private String stripDecor(String line) {
        return line.replaceAll("^[\\s*_>#\\-·•\u00A0]+", "");
    }

    /**
     * 归一化为「代码本体」用于判重：
     * 去围栏/语言标识、去各类注释、去标记与标签词、统一全角标点、压缩空白。
     * 只改注释或只换标签的两段代码归一化后必然相等。
     */
    private String normalizeCode(String code) {
        if (code == null) {
            return "";
        }
        String s = code.replaceAll("```[a-zA-Z0-9+#.\\-]*", " ");
        s = s.replace("❌", " ").replace("✅", " ")
                .replace("✗", " ").replace("×", " ").replace("❎", " ")
                .replace("✓", " ").replace("√", " ")
                .replace("错误代码", " ").replace("正确代码", " ")
                .replace("错误示例", " ").replace("正确示例", " ")
                .replace("错误写法", " ").replace("正确写法", " ")
                .replace("错误", " ").replace("正确", " ");
        s = s.replaceAll("<!--.*?-->", " ");
        s = s.replaceAll("(?s)/\\*.*?\\*/", " ");
        s = s.replaceAll("(?m)^\\s*--[^\\n]*", " ");
        s = s.replaceAll("(?<!:)\\/\\/[^\\n]*", " ");
        s = s.replaceAll("(?m)^\\s*#[^\\n]*", " ");
        s = s.replace('；', ';').replace('（', '(').replace('）', ')')
                .replace('，', ',').replace('：', ':')
                .replace('“', '"').replace('”', '"')
                .replace('‘', '\'').replace('’', '\'');
        return s.replaceAll("\\s+", "");
    }

    private String extractMistakeSection(String detailed) {
        int from = detailed.indexOf("【易错点与坑】");
        if (from < 0) {
            return "";
        }
        int to = detailed.indexOf("【面试追问方向】", from);
        return to < 0 ? detailed.substring(from) : detailed.substring(from, to);
    }

    /** 用重写后的段落替换原【易错点与坑】，其余章节保持不变 */
    private String spliceMistakeSection(String detailed, String fixed) {
        int from = detailed.indexOf("【易错点与坑】");
        if (from < 0) {
            return detailed;
        }
        int to = detailed.indexOf("【面试追问方向】", from);
        String section = fixed.endsWith("\n") ? fixed : fixed + "\n";
        return to < 0
                ? detailed.substring(0, from) + section
                : detailed.substring(0, from) + section + detailed.substring(to);
    }

    /** 只重写【易错点与坑】一段，避免整篇重生成 */
    private String repairMistakeSection(Question question, String detailed) {
        String section = extractMistakeSection(detailed);
        if (section.isBlank()) {
            return null;
        }
        try {
            String fixed = chatClientBuilder.build()
                    .prompt()
                    .options(OpenAiChatOptions.builder()
                            .temperature(0.1)
                            .maxTokens(3000)
                            .build())
                    .system("""
                            你是资深 Java/后端面试官，负责改写一段质量不合格的【易错点与坑】。
                            用户会给你：
                              1. 原题题干
                              2. 参考答案
                              3. 需要重写的【易错点与坑原文】（这段原文有缺陷，必须整段替换）
                            你的任务：重写一段【易错点与坑】，3-4 个坑，每个坑固定四行，只输出正文：
                            【易错点与坑】
                            ❌错误代码：必须是真的写错的代码（缺参数/顺序颠倒/用错 API/漏判空/边界判断错）
                            ✅正确代码：把上面改错，与上一行代码必须有实质差异
                            为什么踩：(1句，精确描述错误代码和正确代码之间的具体差异导致的后果)
                            影响：(1句)

                            八条铁律（任何一条违反都算重写失败）：
                            1. ❌ 和 ✅ 必须是两段真正不同的代码；禁止只改注释/标签/空格/全角标点；
                               两段代码去掉注释后字符串必须不同
                            2. 为什么踩里描述的差异，必须在两段代码里真实存在；
                               禁止编造代码里没有的概念（如注释说"静态方法"但代码里没有 static 关键字）
                            3. 影响必须是实际运行时会出现的问题（NPE/死锁/数据不一致/编译错误/性能骤降），
                               禁止"可能导致内存泄漏或错误访问"这类模糊套话
                            4. 坑必须贴合原题考点，严禁堆砌与题目无关的 Java 内存管理 / GC 概念
                            5. 每行代码后用 // 加关键中文注释，但注释不能当成"代码差异"
                            6. 禁止用 "略"、"..."、"// 省略" 占位
                            7. 严禁把"置 null 释放引用"这种过时写法当最佳实践
                            8. 严禁编造 lambda 闭包会"编译错误"这类不存在的规则

                            上一次重写失败的典型错误（不要再犯）：
                            - 两段代码只改了注释标签，本体完全相同
                            - 注释里说"栈内局部变量跨线程传递→编译错误"，
                              但代码里 lambda 根本没捕获外部局部变量
                            - 注释里说"直接访问静态方法中的非静态字段"，
                              但代码里根本没有静态方法，也没有非静态字段被访问
                            - 用 for 循环置 user = null 当成"正确写法"，
                              但这种置 null 对 GC 没有实际意义
                            """)
                    .user(u -> u.text("""
                            【题目】{stem}
                            【参考答案】{reference}
                            【需要重写的易错点与坑原文】{section}

                            这段原文存在两类问题：
                              (a) 部分 ❌错误代码 与 ✅正确代码 完全相同，只改了注释标签
                              (b) 部分注释里编造了代码里不存在的概念（如"静态方法""栈内局部变量跨线程传递"）

                            请整段重写，严格遵守八条铁律。
                            """)
                            .param("stem", question.getStem())
                            .param("reference", question.getReferenceAnswer())
                            .param("section", section))
                    .call()
                    .content();
            return fixed == null || fixed.isBlank() ? null : spliceMistakeSection(detailed, fixed.trim());
        } catch (Exception e) {
            log.warn("修复易错点章节失败: {}", e.getMessage());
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
