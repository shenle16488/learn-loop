package com.learnloop.search.controller;

import com.learnloop.common.api.Result;
import com.learnloop.knowledge.entity.KnowledgeDomain;
import com.learnloop.knowledge.entity.KnowledgePoint;
import com.learnloop.knowledge.repository.KnowledgeDomainRepository;
import com.learnloop.knowledge.repository.KnowledgePointRepository;
import com.learnloop.mastery.entity.KnowledgeMastery;
import com.learnloop.mastery.repository.KnowledgeMasteryRepository;
import com.learnloop.question.entity.Question;
import com.learnloop.question.repository.QuestionRepository;
import com.learnloop.search.dto.SearchResults;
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
@RequestMapping("/api/search")
@RequiredArgsConstructor
public class SearchController {

    private final KnowledgeDomainRepository domainRepository;
    private final KnowledgePointRepository pointRepository;
    private final QuestionRepository questionRepository;
    private final KnowledgeMasteryRepository masteryRepository;

    /** 全局搜索：领域 / 知识点 / 题目，按关键词模糊匹配并分组返回 */
    @GetMapping
    public Result<SearchResults> search(@RequestParam(required = false) String keyword,
                                        @RequestParam(defaultValue = "1") Long userId,
                                        @RequestParam(defaultValue = "8") int limit) {
        String kw = keyword == null ? "" : keyword.trim();
        if (kw.isEmpty()) {
            return Result.ok(new SearchResults(List.of(), List.of(), List.of()));
        }
        int safeLimit = Math.clamp(limit, 1, 20);
        PageRequest pageable = PageRequest.of(0, safeLimit);

        List<KnowledgeDomain> domains = domainRepository.search(kw, pageable);
        List<KnowledgePoint> points = pointRepository.search(kw, pageable);
        List<Question> questions = questionRepository.searchByStem(kw, pageable);

        Map<Long, KnowledgeDomain> domainMap = domainRepository.findAll().stream()
                .collect(Collectors.toMap(KnowledgeDomain::getId, Function.identity(), (a, b) -> a));
        Map<Long, KnowledgeMastery> masteryMap = masteryRepository.findByUserId(userId).stream()
                .collect(Collectors.toMap(KnowledgeMastery::getKnowledgePointId, Function.identity(), (a, b) -> a));

        List<Long> pointIds = questions.stream().map(Question::getKnowledgePointId).distinct().toList();
        Map<Long, KnowledgePoint> pointMap = pointRepository.findAllById(pointIds).stream()
                .collect(Collectors.toMap(KnowledgePoint::getId, Function.identity(), (a, b) -> a));

        List<SearchResults.DomainHit> domainHits = domains.stream()
                .map(d -> new SearchResults.DomainHit(d.getId(), d.getName(), d.getTechStack()))
                .toList();

        List<SearchResults.PointHit> pointHits = points.stream()
                .map(p -> {
                    KnowledgeDomain d = domainMap.get(p.getDomainId());
                    KnowledgeMastery m = masteryMap.get(p.getId());
                    return new SearchResults.PointHit(
                            p.getId(), p.getName(), p.getDomainId(),
                            d == null ? null : d.getName(),
                            p.getDifficulty(),
                            m == null ? null : m.getMasteryScore());
                })
                .toList();

        List<SearchResults.QuestionHit> questionHits = questions.stream()
                .map(q -> {
                    KnowledgePoint p = pointMap.get(q.getKnowledgePointId());
                    return new SearchResults.QuestionHit(
                            q.getId(), q.getStem(), q.getType(), q.getDifficulty(),
                            q.getKnowledgePointId(), p == null ? null : p.getName());
                })
                .toList();

        return Result.ok(new SearchResults(domainHits, pointHits, questionHits));
    }
}
