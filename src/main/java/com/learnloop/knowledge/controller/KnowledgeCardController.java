package com.learnloop.knowledge.controller;

import com.learnloop.common.api.Result;
import com.learnloop.common.exception.BusinessException;
import com.learnloop.graphrag.service.GraphRagService;
import com.learnloop.knowledge.dto.KnowledgeCardWriteRequest;
import com.learnloop.knowledge.entity.KnowledgeCard;
import com.learnloop.knowledge.entity.KnowledgePoint;
import com.learnloop.knowledge.repository.KnowledgeCardRepository;
import com.learnloop.knowledge.repository.KnowledgePointRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.stream.Collectors;

@Slf4j
@RestController
@RequestMapping("/api/knowledge")
@RequiredArgsConstructor
public class KnowledgeCardController {

    private final KnowledgeCardRepository cardRepository;
    private final KnowledgePointRepository pointRepository;
    private final GraphRagService graphRagService;

    /** 按知识点查最新版知识卡 */
    @GetMapping("/cards")
    public Result<List<KnowledgeCard>> listByPoint(@RequestParam Long knowledgePointId) {
        List<KnowledgeCard> cards = cardRepository.findByKnowledgePointIdOrderByIdAsc(knowledgePointId);
        return Result.ok(cards);
    }

    /** 详情 */
    @GetMapping("/cards/{id}")
    public Result<KnowledgeCard> detail(@PathVariable Long id) {
        return Result.ok(cardRepository.findById(id)
                .orElseThrow(() -> new BusinessException(404, "知识卡不存在: " + id)));
    }

    /** 按知识点取最新卡 */
    @GetMapping("/points/{pointId}/card")
    public Result<KnowledgeCard> latestForPoint(@PathVariable Long pointId) {
        Optional<KnowledgeCard> opt = cardRepository.findFirstByKnowledgePointIdOrderByVersionDesc(pointId);
        return opt.map(Result::ok)
                .orElseThrow(() -> new BusinessException(404, "该知识点暂无知识卡"));
    }

    /** 批量：给一组 kpId 返回它们的最新卡 */
    @GetMapping("/cards/batch")
    public Result<Map<Long, KnowledgeCard>> batchLatest(@RequestParam List<Long> pointIds) {
        if (pointIds == null || pointIds.isEmpty()) {
            return Result.ok(Map.of());
        }
        // 只取请求中涉及的知识点，并按知识点保留版本号最大的一张
        Map<Long, KnowledgeCard> latest = cardRepository.findByKnowledgePointIdIn(pointIds).stream()
                .collect(Collectors.toMap(
                        KnowledgeCard::getKnowledgePointId,
                        c -> c,
                        (a, b) -> (a.getVersion() == null ? 0 : a.getVersion())
                                >= (b.getVersion() == null ? 0 : b.getVersion()) ? a : b));
        return Result.ok(latest);
    }

    /** 新建知识卡（版本号自动 +1），并自动重建该知识点的向量切片 */
    @PostMapping("/cards")
    public Result<Map<String, Object>> create(@RequestBody KnowledgeCardWriteRequest req) {
        if (req.knowledgePointId() == null) throw new BusinessException(400, "knowledgePointId 不能为空");
        if (req.content() == null || req.content().isBlank()) throw new BusinessException(400, "content 不能为空");
        KnowledgePoint point = pointRepository.findById(req.knowledgePointId())
                .orElseThrow(() -> new BusinessException(404, "知识点不存在: " + req.knowledgePointId()));

        int nextVersion = cardRepository.findFirstByKnowledgePointIdOrderByVersionDesc(req.knowledgePointId())
                .map(c -> (c.getVersion() == null ? 0 : c.getVersion()) + 1)
                .orElse(1);

        KnowledgeCard card = new KnowledgeCard();
        card.setKnowledgePointId(req.knowledgePointId());
        card.setTitle(req.title() == null || req.title().isBlank() ? point.getName() : req.title());
        card.setContent(req.content());
        card.setSourceRef(req.sourceRef());
        card.setVersion(nextVersion);
        KnowledgeCard saved = cardRepository.save(card);

        return Result.ok(Map.<String, Object>of(
                "card", saved,
                "indexedChunks", reindex(saved.getKnowledgePointId())));
    }

    /** 修改知识卡（内容变更则版本号 +1），并自动重建对应知识点的向量切片 */
    @PutMapping("/cards/{id}")
    public Result<Map<String, Object>> update(@PathVariable Long id, @RequestBody KnowledgeCardWriteRequest req) {
        KnowledgeCard card = cardRepository.findById(id)
                .orElseThrow(() -> new BusinessException(404, "知识卡不存在: " + id));
        Long oldPointId = card.getKnowledgePointId();

        if (req.knowledgePointId() != null && !req.knowledgePointId().equals(oldPointId)) {
            pointRepository.findById(req.knowledgePointId())
                    .orElseThrow(() -> new BusinessException(404, "知识点不存在: " + req.knowledgePointId()));
            card.setKnowledgePointId(req.knowledgePointId());
        }
        if (req.title() != null && !req.title().isBlank()) {
            card.setTitle(req.title());
        }
        if (req.content() != null && !req.content().isBlank()) {
            card.setContent(req.content());
            card.setVersion((card.getVersion() == null ? 0 : card.getVersion()) + 1);
        }
        if (req.sourceRef() != null) {
            card.setSourceRef(req.sourceRef());
        }
        KnowledgeCard saved = cardRepository.save(card);

        // 归属知识点变化时，新旧两个知识点的切片都要重建
        List<Long> targets = new ArrayList<>();
        targets.add(oldPointId);
        if (!oldPointId.equals(saved.getKnowledgePointId())) {
            targets.add(saved.getKnowledgePointId());
        }
        int chunks = 0;
        for (Long pid : targets) {
            chunks += Math.max(0, reindex(pid));
        }
        return Result.ok(Map.<String, Object>of("card", saved, "indexedChunks", chunks));
    }

    /** 删除知识卡，并清理该知识点下已失效的向量切片 */
    @DeleteMapping("/cards/{id}")
    public Result<Map<String, Object>> delete(@PathVariable Long id) {
        KnowledgeCard card = cardRepository.findById(id)
                .orElseThrow(() -> new BusinessException(404, "知识卡不存在: " + id));
        Long pointId = card.getKnowledgePointId();
        cardRepository.delete(card);
        return Result.ok(Map.<String, Object>of(
                "deletedId", id,
                "indexedChunks", reindex(pointId)));
    }

    /** 知识卡已落库，索引失败只告警不阻塞；返回 -1 标识索引未更新 */
    private int reindex(Long pointId) {
        try {
            return graphRagService.rebuildIndex(pointId, true);
        } catch (Exception e) {
            log.warn("知识卡已保存，但重建向量索引失败 (knowledgePointId={}): {}", pointId, e.getMessage());
            return -1;
        }
    }
}
