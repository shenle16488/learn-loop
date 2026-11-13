package com.learnloop.knowledge.controller;

import com.learnloop.common.api.Result;
import com.learnloop.knowledge.dto.KnowledgeGraphView;
import com.learnloop.knowledge.dto.PointView;
import com.learnloop.knowledge.entity.KnowledgeDomain;
import com.learnloop.knowledge.entity.KnowledgePoint;
import com.learnloop.knowledge.entity.KnowledgePointRelation;
import com.learnloop.knowledge.repository.KnowledgeDomainRepository;
import com.learnloop.knowledge.repository.KnowledgePointRelationRepository;
import com.learnloop.knowledge.repository.KnowledgePointRepository;
import com.learnloop.mastery.entity.KnowledgeMastery;
import com.learnloop.mastery.repository.KnowledgeMasteryRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.function.Function;
import java.util.stream.Collectors;

@RestController
@RequestMapping("/api/knowledge")
@RequiredArgsConstructor
public class KnowledgeController {

    private final KnowledgeDomainRepository domainRepository;
    private final KnowledgePointRepository pointRepository;
    private final KnowledgePointRelationRepository relationRepository;
    private final KnowledgeMasteryRepository masteryRepository;

    @GetMapping("/domains")
    public Result<List<KnowledgeDomain>> domains() {
        return Result.ok(domainRepository.findAllByOrderBySortOrderAsc());
    }

    @GetMapping("/points")
    public Result<List<PointView>> points(@RequestParam(required = false) Long domainId,
                                          @RequestParam(defaultValue = "1") Long userId) {
        List<KnowledgePoint> points = domainId == null
                ? pointRepository.findAll()
                : pointRepository.findByDomainIdOrderByIdAsc(domainId);

        Map<Long, KnowledgeMastery> masteryMap = masteryRepository.findByUserId(userId).stream()
                .collect(Collectors.toMap(KnowledgeMastery::getKnowledgePointId, Function.identity()));

        List<PointView> views = points.stream()
                .map(p -> {
                    KnowledgeMastery m = masteryMap.get(p.getId());
                    return new PointView(p.getId(), p.getName(), p.getDifficulty(), p.getFrequency(),
                            m == null ? null : m.getMasteryScore());
                })
                .toList();
        return Result.ok(views);
    }

    /** 题库管理用：全部知识点的精简列表（含所属领域） */
    @GetMapping("/points/options")
    public Result<List<Map<String, Object>>> pointOptions() {
        List<Map<String, Object>> options = pointRepository.findAll().stream()
                .map(p -> Map.<String, Object>of(
                        "id", p.getId(),
                        "name", p.getName(),
                        "domainId", p.getDomainId()))
                .toList();
        return Result.ok(options);
    }

    /** 知识图谱：领域枢纽节点 + 知识点节点 + 归属/前置依赖边 */
    @GetMapping("/graph")
    public Result<KnowledgeGraphView> graph(@RequestParam(defaultValue = "1") Long userId) {
        List<KnowledgeDomain> domains = domainRepository.findAllByOrderBySortOrderAsc();
        List<KnowledgePoint> points = pointRepository.findAll();
        Map<Long, KnowledgeMastery> masteryMap = masteryRepository.findByUserId(userId).stream()
                .collect(Collectors.toMap(KnowledgeMastery::getKnowledgePointId,
                        Function.identity(), (a, b) -> a));
        Map<Long, String> domainNames = domains.stream()
                .collect(Collectors.toMap(KnowledgeDomain::getId, KnowledgeDomain::getName));
        Map<Long, List<KnowledgePoint>> pointsByDomain = points.stream()
                .collect(Collectors.groupingBy(KnowledgePoint::getDomainId));

        List<KnowledgeGraphView.Node> nodes = new ArrayList<>();
        for (KnowledgeDomain d : domains) {
            List<KnowledgePoint> domainPoints = pointsByDomain.getOrDefault(d.getId(), List.of());
            double avg = domainPoints.stream()
                    .map(p -> masteryMap.get(p.getId()))
                    .filter(Objects::nonNull)
                    .mapToInt(KnowledgeMastery::getMasteryScore)
                    .average().orElse(-1);
            nodes.add(new KnowledgeGraphView.Node(
                    "d" + d.getId(), "DOMAIN", d.getId(), d.getName(), d.getId(), d.getName(),
                    null, null, avg < 0 ? null : (int) Math.round(avg), domainPoints.size()));
        }
        for (KnowledgePoint p : points) {
            KnowledgeMastery m = masteryMap.get(p.getId());
            nodes.add(new KnowledgeGraphView.Node(
                    "p" + p.getId(), "POINT", p.getId(), p.getName(), p.getDomainId(),
                    domainNames.get(p.getDomainId()), p.getDifficulty(), p.getFrequency(),
                    m == null ? null : m.getMasteryScore(), null));
        }

        List<KnowledgeGraphView.Link> links = new ArrayList<>();
        for (KnowledgePoint p : points) {
            links.add(new KnowledgeGraphView.Link("d" + p.getDomainId(), "p" + p.getId(), "BELONGS"));
        }
        for (KnowledgePointRelation r : relationRepository.findAll()) {
            links.add(new KnowledgeGraphView.Link("p" + r.getFromId(), "p" + r.getToId(), r.getType()));
        }
        return Result.ok(new KnowledgeGraphView(nodes, links));
    }
}
