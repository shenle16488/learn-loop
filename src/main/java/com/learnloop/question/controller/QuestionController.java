package com.learnloop.question.controller;

import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.learnloop.common.api.PageResult;
import com.learnloop.common.api.Result;
import com.learnloop.common.exception.BusinessException;
import com.learnloop.knowledge.entity.KnowledgePoint;
import com.learnloop.knowledge.repository.KnowledgePointRepository;
import com.learnloop.practice.repository.AnswerRecordRepository;
import com.learnloop.question.dto.QuestionListView;
import com.learnloop.question.dto.QuestionWriteRequest;
import com.learnloop.question.entity.Question;
import com.learnloop.question.repository.QuestionRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.HashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.function.Function;
import java.util.stream.Collectors;

@RestController
@RequestMapping("/api/questions")
@RequiredArgsConstructor
public class QuestionController {

    private static final Set<String> TYPES =
            Set.of("SHORT_ANSWER", "SINGLE_CHOICE", "MULTIPLE_CHOICE", "TRUE_FALSE");
    private static final Set<String> OBJECTIVE_TYPES =
            Set.of("SINGLE_CHOICE", "MULTIPLE_CHOICE", "TRUE_FALSE");

    private final QuestionRepository questionRepository;
    private final KnowledgePointRepository knowledgePointRepository;
    private final AnswerRecordRepository answerRecordRepository;
    private final ObjectMapper objectMapper;

    @GetMapping
    public Result<List<QuestionListView>> list(
            @RequestParam(required = false) Long knowledgePointId,
            @RequestParam(defaultValue = "APPROVED") String status) {
        List<Question> questions;
        if (knowledgePointId != null) {
            questions = questionRepository.findByKnowledgePointIdAndStatusOrderByIdAsc(knowledgePointId, status);
        } else {
            questions = questionRepository.findAll();
        }
        return Result.ok(toViews(questions));
    }

    /** 按领域/知识点/难度/题型/关键词/状态分页筛选题目 */
    @GetMapping("/search")
    public Result<PageResult<QuestionListView>> search(
            @RequestParam(required = false) Long domainId,
            @RequestParam(required = false) Long knowledgePointId,
            @RequestParam(required = false) Integer difficulty,
            @RequestParam(required = false) String keyword,
            @RequestParam(required = false) String type,
            @RequestParam(defaultValue = "APPROVED") String status,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size) {
        int safePage = Math.max(0, page);
        int safeSize = Math.clamp(size, 1, 10000);
        String kw = keyword == null || keyword.isBlank() ? null : keyword.trim();
        String statusParam = "ALL".equalsIgnoreCase(status) ? null : status;
        String typeParam = type == null || type.isBlank() ? null : type.toUpperCase(Locale.ROOT);

        Page<Question> result = questionRepository.search(
                domainId, knowledgePointId, difficulty, kw, statusParam, typeParam,
                PageRequest.of(safePage, safeSize, Sort.by(Sort.Direction.ASC, "id")));

        return Result.ok(PageResult.of(toViews(result.getContent()), result.getTotalElements(), safePage, safeSize));
    }

    /** 随机抽题，用于随机练习 / 错题连刷 */
    @GetMapping("/random")
    public Result<List<QuestionListView>> random(
            @RequestParam(required = false) Long domainId,
            @RequestParam(required = false) Integer difficulty,
            @RequestParam(defaultValue = "10") int count) {
        int safeCount = Math.clamp(count, 1, 50);
        List<Question> questions = questionRepository.findRandom(
                domainId, difficulty, PageRequest.of(0, safeCount));
        return Result.ok(toViews(questions));
    }

    @GetMapping("/{id}")
    public Result<Question> detail(@PathVariable Long id) {
        Question q = questionRepository.findById(id)
                .orElseThrow(() -> new BusinessException(404, "题目不存在: " + id));
        return Result.ok(q);
    }

    /** 新建题目 */
    @PostMapping
    public Result<Question> create(@RequestBody QuestionWriteRequest req) {
        Question q = new Question();
        apply(q, req);
        return Result.ok(questionRepository.save(q));
    }

    /** 编辑题目（全量覆盖） */
    @PutMapping("/{id}")
    public Result<Question> update(@PathVariable Long id, @RequestBody QuestionWriteRequest req) {
        Question q = questionRepository.findById(id)
                .orElseThrow(() -> new BusinessException(404, "题目不存在: " + id));
        apply(q, req);
        return Result.ok(questionRepository.save(q));
    }

    /** 上线 / 下线 */
    @PatchMapping("/{id}/status")
    public Result<Question> changeStatus(@PathVariable Long id, @RequestParam String status) {
        String target = status == null ? "" : status.toUpperCase(Locale.ROOT);
        if (!"APPROVED".equals(target) && !"DISABLED".equals(target)) {
            throw new BusinessException(400, "status 仅支持 APPROVED / DISABLED");
        }
        Question q = questionRepository.findById(id)
                .orElseThrow(() -> new BusinessException(404, "题目不存在: " + id));
        q.setStatus(target);
        return Result.ok(questionRepository.save(q));
    }

    /** 删除题目：已有作答记录的题目禁止删除，避免破坏历史数据 */
    @DeleteMapping("/{id}")
    public Result<Map<String, Object>> delete(@PathVariable Long id) {
        Question q = questionRepository.findById(id)
                .orElseThrow(() -> new BusinessException(404, "题目不存在: " + id));
        long used = answerRecordRepository.countByQuestionId(id);
        if (used > 0) {
            throw new BusinessException(400, "该题已有 " + used + " 条作答记录，请改为下线");
        }
        questionRepository.delete(q);
        return Result.ok(Map.of("deletedId", id));
    }

    private void apply(Question q, QuestionWriteRequest req) {
        if (req.knowledgePointId() == null) throw new BusinessException(400, "请选择知识点");
        knowledgePointRepository.findById(req.knowledgePointId())
                .orElseThrow(() -> new BusinessException(404, "知识点不存在: " + req.knowledgePointId()));

        String stem = req.stem() == null ? "" : req.stem().trim();
        if (stem.isEmpty()) throw new BusinessException(400, "题干不能为空");

        String type = req.type() == null || req.type().isBlank()
                ? "SHORT_ANSWER" : req.type().trim().toUpperCase(Locale.ROOT);
        if (!TYPES.contains(type)) throw new BusinessException(400, "不支持的题型: " + type);

        int difficulty = req.difficulty() == null ? 3 : req.difficulty();
        difficulty = Math.clamp(difficulty, 1, 5);

        String answer = req.referenceAnswer() == null ? "" : req.referenceAnswer().trim();
        if (answer.isEmpty()) throw new BusinessException(400, "参考答案不能为空");

        String options = req.options() == null || req.options().isBlank() ? null : req.options().trim();
        if (OBJECTIVE_TYPES.contains(type)) {
            if (options == null) throw new BusinessException(400, "客观题必须提供选项");
            Set<String> keys = parseOptionKeys(options);
            String letters = answer.toUpperCase(Locale.ROOT).replaceAll("[^A-Z]", "");
            boolean invalid = letters.isEmpty()
                    || letters.chars().anyMatch(c -> !keys.contains(String.valueOf((char) c)));
            if (invalid) throw new BusinessException(400, "客观题答案必须是已有选项字母，如 A 或 AC");
            if ("SINGLE_CHOICE".equals(type) && letters.length() != 1) {
                throw new BusinessException(400, "单选题只能有一个正确答案");
            }
            answer = letters;
        } else {
            options = null;
        }

        String rubric = req.scoringRubric();
        if (rubric != null && !rubric.isBlank()) {
            try {
                objectMapper.readTree(rubric);
            } catch (Exception e) {
                throw new BusinessException(400, "评分要点必须是合法的 JSON 数组字符串");
            }
        }

        String status = req.status() == null || req.status().isBlank()
                ? "APPROVED" : req.status().trim().toUpperCase(Locale.ROOT);
        if (!"APPROVED".equals(status) && !"DISABLED".equals(status)) {
            throw new BusinessException(400, "status 仅支持 APPROVED / DISABLED");
        }

        q.setKnowledgePointId(req.knowledgePointId());
        q.setType(type);
        q.setDifficulty(difficulty);
        q.setStem(stem);
        q.setOptions(options);
        q.setReferenceAnswer(answer);
        q.setScoringRubric(rubric);
        q.setStatus(status);
        if (q.getSource() == null) q.setSource("MANUAL");
    }

    private Set<String> parseOptionKeys(String options) {
        try {
            List<Map<String, Object>> items = objectMapper.readValue(options, new TypeReference<>() {
            });
            if (items.size() < 2 || items.size() > 8) {
                throw new BusinessException(400, "选项数量需为 2~8 个");
            }
            Set<String> keys = new HashSet<>();
            for (Map<String, Object> item : items) {
                Object key = item.get("key");
                Object text = item.get("text");
                if (key == null || text == null
                        || key.toString().isBlank() || text.toString().isBlank()) {
                    throw new BusinessException(400, "每个选项都需要 key 与 text");
                }
                keys.add(key.toString().toUpperCase(Locale.ROOT));
            }
            return keys;
        } catch (BusinessException e) {
            throw e;
        } catch (Exception e) {
            throw new BusinessException(400, "选项格式错误，应为 [{\"key\":\"A\",\"text\":\"...\"}]");
        }
    }

    private List<QuestionListView> toViews(List<Question> questions) {
        List<Long> pointIds = questions.stream().map(Question::getKnowledgePointId).distinct().toList();
        Map<Long, KnowledgePoint> pointMap = knowledgePointRepository.findAllById(pointIds).stream()
                .collect(Collectors.toMap(KnowledgePoint::getId, Function.identity()));
        return questions.stream()
                .map(q -> {
                    KnowledgePoint p = pointMap.get(q.getKnowledgePointId());
                    return new QuestionListView(
                            q.getId(),
                            q.getKnowledgePointId(),
                            p == null ? null : p.getName(),
                            q.getDifficulty(),
                            q.getStem(),
                            q.getType(),
                            q.getStatus());
                })
                .toList();
    }
}
