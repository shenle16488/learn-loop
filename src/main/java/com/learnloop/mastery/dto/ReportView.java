package com.learnloop.mastery.dto;

import java.util.List;

public record ReportView(
        List<DomainScore> domains,
        List<WeakItem> weakTop
) {

    public record DomainScore(Long domainId, String domainName, int avgScore) {
    }

    public record WeakItem(Long knowledgePointId, String pointName, String domainName, int masteryScore) {
    }
}
