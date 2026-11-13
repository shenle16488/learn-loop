package com.learnloop.practice.dto;

import java.time.LocalDateTime;

public record AnswerRecordView(
        Long id,
        Long questionId,
        String stem,
        String knowledgePointName,
        Integer score,
        Boolean isCorrect,
        Integer durationSeconds,
        LocalDateTime answeredAt
) {
}
