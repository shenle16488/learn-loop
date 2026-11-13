package com.learnloop.graphrag.dto;

public record GraphIndexRequest(
        Long knowledgePointId,
        Boolean force
) {
    public GraphIndexRequest {
        if (force == null) force = true;
    }
    public GraphIndexRequest() {
        this(null, true);
    }
}
