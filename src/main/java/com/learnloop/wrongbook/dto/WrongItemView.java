package com.learnloop.wrongbook.dto;

import java.time.LocalDateTime;

public record WrongItemView(
        Long id,
        Long questionId,
        String stem,
        String knowledgePointName,
        Integer wrongCount,
        Integer srsStage,
        String status,
        LocalDateTime nextReviewAt,
        LocalDateTime lastWrongAt
) {
}
