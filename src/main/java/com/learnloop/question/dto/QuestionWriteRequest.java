package com.learnloop.question.dto;

public record QuestionWriteRequest(
        Long knowledgePointId,
        String type,
        Integer difficulty,
        String stem,
        String options,
        String referenceAnswer,
        String scoringRubric,
        String status
) {
}
