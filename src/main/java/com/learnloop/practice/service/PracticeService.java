package com.learnloop.practice.service;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ObjectNode;
import com.learnloop.ai.dto.GradingResult;
import com.learnloop.ai.service.AiGradingService;
import com.learnloop.common.exception.BusinessException;
import com.learnloop.mastery.service.MasteryService;
import com.learnloop.practice.dto.SubmitAnswerRequest;
import com.learnloop.practice.dto.SubmitAnswerResponse;
import com.learnloop.practice.entity.AnswerRecord;
import com.learnloop.practice.repository.AnswerRecordRepository;
import com.learnloop.question.entity.Question;
import com.learnloop.question.repository.QuestionRepository;
import com.learnloop.wrongbook.service.WrongBookService;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.Set;

@Service
@RequiredArgsConstructor
public class PracticeService {

    /** 客观题：直接比对答案，不走大模型批改 */
    private static final Set<String> OBJECTIVE_TYPES =
            Set.of("SINGLE_CHOICE", "MULTIPLE_CHOICE", "TRUE_FALSE");

    private final QuestionRepository questionRepository;
    private final AnswerRecordRepository answerRecordRepository;
    private final AiGradingService aiGradingService;
    private final MasteryService masteryService;
    private final WrongBookService wrongBookService;
    private final ObjectMapper objectMapper;

    @Transactional
    public SubmitAnswerResponse submit(Long userId, SubmitAnswerRequest request) {
        Question question = questionRepository.findById(request.questionId())
                .orElseThrow(() -> new BusinessException(404, "题目不存在: " + request.questionId()));

        GradingResult grading = isObjective(question.getType())
                ? gradeObjective(question, request.userAnswer())
                : aiGradingService.grade(userId, question, request.userAnswer());

        AnswerRecord record = new AnswerRecord();
        record.setUserId(userId);
        record.setQuestionId(question.getId());
        record.setUserAnswer(request.userAnswer());
        record.setScore(grading.score());
        record.setIsCorrect(grading.score() >= 60);
        record.setDurationSeconds(request.durationSeconds());
        record.setAnsweredAt(LocalDateTime.now());
        try {
            record.setAiFeedback(objectMapper.writeValueAsString(grading));
        } catch (Exception e) {
            record.setAiFeedback("{\"comment\":\"feedback serialize failed\"}");
        }
        record = answerRecordRepository.save(record);

        masteryService.applyAnswer(userId, question.getKnowledgePointId(), grading.score(), record.getId());
        wrongBookService.applyAnswerResult(userId, question.getId(), question.getKnowledgePointId(), grading.score());

        return new SubmitAnswerResponse(record.getId(), grading.score(), grading);
    }

    /** 为历史作答记录补充/重新生成详细标准答案，原评分保持不变 */
    public String regenerateExplanation(Long userId, Long recordId) {
        AnswerRecord record = answerRecordRepository.findById(recordId)
                .filter(x -> x.getUserId().equals(userId))
                .orElseThrow(() -> new BusinessException(404, "答题记录不存在: " + recordId));

        // 走题目级缓存：同一道题只生成一次详细解析
        String detail = explainQuestion(record.getQuestionId());
        try {
            ObjectNode node = record.getAiFeedback() == null || record.getAiFeedback().isBlank()
                    ? objectMapper.createObjectNode()
                    : (ObjectNode) objectMapper.readTree(record.getAiFeedback());
            node.put("detailedAnswer", detail);
            record.setAiFeedback(objectMapper.writeValueAsString(node));
        } catch (Exception e) {
            throw new BusinessException(500, "解析保存失败");
        }
        answerRecordRepository.save(record);
        return detail;
    }

    /**
     * 题目级详细解析：命中 question.explain_detail 缓存直接返回，否则调用 AI 生成并缓存。
     * 客观题提交时若已有缓存会直接复用，避免每次作答都展示简版解析。
     */
    public String explainQuestion(Long questionId) {
        Question question = questionRepository.findById(questionId)
                .orElseThrow(() -> new BusinessException(404, "题目不存在: " + questionId));
        String cached = question.getExplainDetail();
        if (cached != null && !cached.isBlank()) {
            return cached;
        }
        String detail = aiGradingService.explain(question);
        if (detail == null || detail.isBlank()) {
            throw new BusinessException(500, "解析生成失败，请稍后重试");
        }
        question.setExplainDetail(detail);
        questionRepository.save(question);
        return detail;
    }

    private boolean isObjective(String type) {
        return type != null && OBJECTIVE_TYPES.contains(type.toUpperCase(Locale.ROOT));
    }

    /** 客观题按选项字母比对，忽略大小写、顺序与分隔符 */
    private GradingResult gradeObjective(Question question, String userAnswer) {
        String correct = normalizeChoice(question.getReferenceAnswer());
        String given = normalizeChoice(userAnswer);
        boolean right = !correct.isEmpty() && correct.equals(given);

        List<String> strengths = new ArrayList<>();
        List<String> missed = new ArrayList<>();
        List<String> wrong = new ArrayList<>();
        if (right) {
            strengths.add("选项判断正确");
        } else {
            missed.add("正确答案：" + correct);
            wrong.add("你的答案：" + (given.isEmpty() ? "未作答" : given));
        }
        // 已生成过详细解析的题目直接复用，避免客观题只给简版选项对错
        String cached = question.getExplainDetail();
        String detail = (cached != null && !cached.isBlank()) ? cached : objectiveDetail(question, correct);
        return new GradingResult(
                right ? 100 : 0,
                strengths,
                missed,
                wrong,
                right ? "回答正确。" : "回答错误，正确答案是 " + correct + "。",
                detail);
    }

    /** 客观题标准解析：列出正确选项内容与评分要点，便于复盘 */
    private String objectiveDetail(Question question, String correct) {
        StringBuilder sb = new StringBuilder("正确答案：").append(correct);
        String options = question.getOptions();
        if (options != null && !options.isBlank()) {
            try {
                var arr = objectMapper.readTree(options);
                List<String> lines = new ArrayList<>();
                arr.forEach(o -> {
                    String key = o.path("key").asText();
                    String text = o.path("text").asText();
                    lines.add(key + ". " + text + (correct.contains(key) ? "（正确）" : ""));
                });
                if (!lines.isEmpty()) {
                    sb.append("\n选项解析：\n").append(String.join("\n", lines));
                }
            } catch (Exception ignored) {
            }
        }
        String rubric = question.getScoringRubric();
        if (rubric != null && !rubric.isBlank()) {
            try {
                var arr = objectMapper.readTree(rubric);
                List<String> items = new ArrayList<>();
                arr.forEach(n -> items.add(n.asText()));
                if (!items.isEmpty()) {
                    sb.append("\n评分要点：\n").append(String.join("\n", items));
                }
            } catch (Exception ignored) {
            }
        }
        return sb.toString();
    }

    private String normalizeChoice(String raw) {
        if (raw == null) return "";
        String letters = raw.toUpperCase(Locale.ROOT).replaceAll("[^A-Z]", "");
        char[] chars = letters.toCharArray();
        java.util.Arrays.sort(chars);
        return new String(chars);
    }
}
