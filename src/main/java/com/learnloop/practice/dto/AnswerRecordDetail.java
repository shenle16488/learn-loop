package com.learnloop.practice.dto;

import com.learnloop.ai.dto.GradingResult;

import java.time.LocalDateTime;

public record AnswerRecordDetail(
        Long id,
        Long questionId,
        String stem,
        String type,
        String options,
        String knowledgePointName,
        Integer difficulty,
        Integer score,
        Boolean isCorrect,
        String userAnswer,
        String referenceAnswer,
        String scoringRubric,
        GradingResult grading,
        LocalDateTime answeredAt
) {
}
