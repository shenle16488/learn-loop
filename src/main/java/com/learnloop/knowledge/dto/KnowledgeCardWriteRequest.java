package com.learnloop.knowledge.dto;

public record KnowledgeCardWriteRequest(
        Long knowledgePointId,
        String title,
        String content,
        String sourceRef
) {
}
