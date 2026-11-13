package com.learnloop.knowledge.dto;

import java.util.List;

public record KnowledgeGraphView(List<Node> nodes, List<Link> links) {

    public record Node(
            String id,
            String type,
            Long refId,
            String name,
            Long domainId,
            String domainName,
            Integer difficulty,
            Integer frequency,
            Integer masteryScore,
            Integer pointCount
    ) {
    }

    public record Link(String source, String target, String type) {
    }
}
