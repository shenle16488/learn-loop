package com.learnloop.question.dto;

public record QuestionListView(
        Long id,
        Long knowledgePointId,
        String knowledgePointName,
        Integer difficulty,
        String stem,
        String type,
        String status
) {
}
