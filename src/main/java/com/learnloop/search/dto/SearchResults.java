package com.learnloop.search.dto;

import java.util.List;

public record SearchResults(
        List<DomainHit> domains,
        List<PointHit> points,
        List<QuestionHit> questions
) {

    public record DomainHit(Long id, String name, String techStack) {
    }

    public record PointHit(Long id, String name, Long domainId, String domainName,
                           Integer difficulty, Integer masteryScore) {
    }

    public record QuestionHit(Long id, String stem, String type, Integer difficulty,
                              Long knowledgePointId, String pointName) {
    }
}
