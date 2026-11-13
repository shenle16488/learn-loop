package com.learnloop.mastery.controller;

import com.learnloop.common.api.Result;
import com.learnloop.knowledge.entity.KnowledgeDomain;
import com.learnloop.knowledge.entity.KnowledgePoint;
import com.learnloop.knowledge.repository.KnowledgeDomainRepository;
import com.learnloop.knowledge.repository.KnowledgePointRepository;
import com.learnloop.mastery.dto.ReportView;
import com.learnloop.mastery.repository.KnowledgeMasteryRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.PageRequest;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.Map;
import java.util.function.Function;
import java.util.stream.Collectors;

@RestController
@RequestMapping("/api/mastery")
@RequiredArgsConstructor
public class MasteryController {

    private final KnowledgeMasteryRepository masteryRepository;
    private final KnowledgePointRepository pointRepository;
    private final KnowledgeDomainRepository domainRepository;

    @GetMapping("/report")
    public Result<ReportView> report(@RequestParam(defaultValue = "1") Long userId) {
        Map<Long, String> domainNames = domainRepository.findAll().stream()
                .collect(Collectors.toMap(KnowledgeDomain::getId, KnowledgeDomain::getName));
        Map<Long, KnowledgePoint> pointMap = pointRepository.findAll().stream()
                .collect(Collectors.toMap(KnowledgePoint::getId, Function.identity()));

        List<ReportView.DomainScore> domains = pointRepository.avgByDomain(userId).stream()
                .map(v -> new ReportView.DomainScore(
                        v.getDomainId(),
                        domainNames.getOrDefault(v.getDomainId(), "未知"),
                        v.getAvgScore() == null ? 0 : (int) Math.round(v.getAvgScore())))
                .toList();

        List<ReportView.WeakItem> weakTop = masteryRepository.findWeakest(userId, PageRequest.of(0, 3)).stream()
                .map(m -> {
                    KnowledgePoint p = pointMap.get(m.getKnowledgePointId());
                    Long domainId = p == null ? null : p.getDomainId();
                    return new ReportView.WeakItem(
                            m.getKnowledgePointId(),
                            p == null ? "未知" : p.getName(),
                            domainId == null ? "未知" : domainNames.getOrDefault(domainId, "未知"),
                            m.getMasteryScore());
                })
                .toList();

        return Result.ok(new ReportView(domains, weakTop));
    }
}
