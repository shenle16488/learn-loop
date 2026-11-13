package com.learnloop.wrongbook.controller;

import com.learnloop.common.api.Result;
import com.learnloop.common.exception.BusinessException;
import com.learnloop.knowledge.entity.KnowledgePoint;
import com.learnloop.knowledge.repository.KnowledgePointRepository;
import com.learnloop.question.entity.Question;
import com.learnloop.question.repository.QuestionRepository;
import com.learnloop.wrongbook.dto.WrongItemView;
import com.learnloop.wrongbook.entity.WrongQuestion;
import com.learnloop.wrongbook.repository.WrongQuestionRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;
import java.util.function.Function;
import java.util.stream.Collectors;

@RestController
@RequestMapping("/api/wrongbook")
@RequiredArgsConstructor
public class WrongBookController {

    private final WrongQuestionRepository wrongQuestionRepository;
    private final QuestionRepository questionRepository;
    private final KnowledgePointRepository knowledgePointRepository;

    @GetMapping("/due")
    public Result<List<WrongItemView>> due(@RequestParam(defaultValue = "1") Long userId) {
        return Result.ok(toViews(wrongQuestionRepository.findDue(userId, LocalDateTime.now())));
    }

    /** 错题列表：ALL 全部 / UNRESOLVED 未解决 / RESOLVED 已掌握 */
    @GetMapping("/list")
    public Result<List<WrongItemView>> list(@RequestParam(defaultValue = "1") Long userId,
                                            @RequestParam(defaultValue = "ALL") String status) {
        List<WrongQuestion> rows = "ALL".equalsIgnoreCase(status)
                ? wrongQuestionRepository.findByUserIdOrderByLastWrongAtDesc(userId)
                : wrongQuestionRepository.findByUserIdAndStatusOrderByLastWrongAtDesc(userId, status.toUpperCase());
        return Result.ok(toViews(rows));
    }

    /** 手动移除一条错题记录 */
    @DeleteMapping("/{id}")
    public Result<Map<String, Object>> remove(@PathVariable Long id,
                                              @RequestParam(defaultValue = "1") Long userId) {
        WrongQuestion wq = wrongQuestionRepository.findByIdAndUserId(id, userId)
                .orElseThrow(() -> new BusinessException(404, "错题记录不存在: " + id));
        wrongQuestionRepository.delete(wq);
        return Result.ok(Map.of("deletedId", id));
    }

    private List<WrongItemView> toViews(List<WrongQuestion> rows) {
        List<Long> questionIds = rows.stream().map(WrongQuestion::getQuestionId).toList();
        List<Long> pointIds = rows.stream().map(WrongQuestion::getKnowledgePointId).distinct().toList();

        Map<Long, Question> questionMap = questionRepository.findAllById(questionIds).stream()
                .collect(Collectors.toMap(Question::getId, Function.identity()));
        Map<Long, KnowledgePoint> pointMap = knowledgePointRepository.findAllById(pointIds).stream()
                .collect(Collectors.toMap(KnowledgePoint::getId, Function.identity()));

        return rows.stream()
                .map(w -> {
                    Question q = questionMap.get(w.getQuestionId());
                    KnowledgePoint p = pointMap.get(w.getKnowledgePointId());
                    return new WrongItemView(
                            w.getId(),
                            w.getQuestionId(),
                            q == null ? null : q.getStem(),
                            p == null ? null : p.getName(),
                            w.getWrongCount(),
                            w.getSrsStage(),
                            w.getStatus(),
                            w.getNextReviewAt(),
                            w.getLastWrongAt());
                })
                .toList();
    }
}
