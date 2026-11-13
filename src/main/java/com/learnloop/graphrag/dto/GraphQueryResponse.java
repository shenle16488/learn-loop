package com.learnloop.graphrag.dto;

import java.util.List;

public record GraphQueryResponse(
        String answer,
        List<SourceChunk> sources
) {
    public record SourceChunk(
            String content,
            double score,
            Long knowledgePointId,
            String knowledgePointName,
            String domainName
    ) {}
}
