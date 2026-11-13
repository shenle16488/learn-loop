package com.learnloop.graphrag.service;

import com.learnloop.common.exception.BusinessException;
import com.learnloop.graphrag.chunking.MarkdownChunker;
import com.learnloop.graphrag.dto.GraphQueryRequest;
import com.learnloop.graphrag.dto.GraphQueryResponse;
import com.learnloop.knowledge.entity.KnowledgeCard;
import com.learnloop.knowledge.entity.KnowledgeDomain;
import com.learnloop.knowledge.entity.KnowledgePoint;
import com.learnloop.knowledge.repository.KnowledgeCardRepository;
import com.learnloop.knowledge.repository.KnowledgeDomainRepository;
import com.learnloop.knowledge.repository.KnowledgePointRepository;
import io.qdrant.client.ConditionFactory;
import io.qdrant.client.QdrantClient;
import io.qdrant.client.grpc.Points.Filter;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.ai.chat.client.ChatClient;
import org.springframework.ai.document.Document;
import org.springframework.ai.vectorstore.SearchRequest;
import org.springframework.ai.vectorstore.VectorStore;
import org.springframework.ai.vectorstore.qdrant.autoconfigure.QdrantVectorStoreProperties;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ExecutionException;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.TimeoutException;
import java.util.stream.Collectors;

@Slf4j
@Service
@RequiredArgsConstructor
public class GraphRagService {

    private final VectorStore vectorStore;
    private final MarkdownChunker chunker;
    private final KnowledgeCardRepository cardRepository;
    private final KnowledgePointRepository pointRepository;
    private final KnowledgeDomainRepository domainRepository;
    private final ChatClient.Builder chatClientBuilder;
    private final QdrantClient qdrantClient;
    private final QdrantVectorStoreProperties qdrantProperties;

    /**
     * 全量 / 局部重建索引：把 KnowledgeCard.content 切片 + embedding + 写入 Qdrant。
     * force=true 时先删除旧切片（pointId 为空删全库，否则只删该知识点的切片），避免重复堆积。
     * 返回实际写入的 chunk 总数。
     */
    @Transactional
    public int rebuildIndex(Long pointId, boolean force) {
        List<KnowledgeCard> all;
        if (pointId != null) {
            all = cardRepository.findByKnowledgePointIdOrderByIdAsc(pointId);
        } else {
            all = cardRepository.findAll();
        }

        // 同一知识点只索引最新版本，避免历史版本造成重复召回
        List<KnowledgeCard> cards = all.stream()
                .collect(Collectors.groupingBy(KnowledgeCard::getKnowledgePointId))
                .values().stream()
                .map(list -> list.stream()
                        .max(Comparator.comparingInt(c -> c.getVersion() == null ? 0 : c.getVersion()))
                        .orElseThrow())
                .toList();

        // 先清理旧切片：即使该知识点已无知识卡（卡片被删除），也要把残留向量删掉
        if (force) {
            deleteChunks(pointId);
        }
        if (cards.isEmpty()) return 0;

        // metadata 映射
        List<Long> pointIds = cards.stream().map(KnowledgeCard::getKnowledgePointId).distinct().toList();
        Map<Long, KnowledgePoint> points = pointRepository.findAllById(pointIds).stream()
                .collect(Collectors.toMap(KnowledgePoint::getId, p -> p));
        List<Long> domainIds = points.values().stream().map(KnowledgePoint::getDomainId).distinct().toList();
        Map<Long, String> domainNames = domainRepository.findAllById(domainIds).stream()
                .collect(Collectors.toMap(KnowledgeDomain::getId, KnowledgeDomain::getName));

        List<Document> docs = new ArrayList<>();
        for (KnowledgeCard card : cards) {
            KnowledgePoint kp = points.get(card.getKnowledgePointId());
            String domainName = kp != null ? domainNames.getOrDefault(kp.getDomainId(), "") : "";
            String pointName = kp != null ? kp.getName() : "";

            List<String> chunks = chunker.chunk(card.getContent());
            log.info("Card [id={}] '{}' -> {} chunks", card.getId(), card.getTitle(), chunks.size());

            for (int i = 0; i < chunks.size(); i++) {
                Map<String, Object> meta = new HashMap<>();
                meta.put("knowledge_point_id", card.getKnowledgePointId());
                meta.put("card_id", card.getId());
                meta.put("title", card.getTitle() == null ? pointName : card.getTitle());
                meta.put("domain_name", domainName);
                meta.put("point_name", pointName);
                meta.put("chunk_index", i);
                meta.put("total_chunks", chunks.size());
                if (card.getVersion() != null) meta.put("version", card.getVersion());

                docs.add(new Document(chunks.get(i), meta));
            }
        }

        if (docs.isEmpty()) return 0;

        vectorStore.add(docs);
        log.info("Indexed {} documents into Qdrant (knowledgePointId={}, force={})",
                docs.size(), pointId == null ? "ALL" : pointId, force);
        return docs.size();
    }

    /**
     * 按 knowledge_point_id 删除旧切片；pointId 为空表示清空整个 collection 的切片。
     * 注意：Spring AI 会把 Long 型 metadata 以字符串写入 payload，必须用 keyword 匹配。
     */
    private void deleteChunks(Long pointId) {
        String collection = qdrantProperties.getCollectionName();
        Filter filter = pointId == null
                ? Filter.newBuilder().build()
                : Filter.newBuilder()
                        .addMust(ConditionFactory.matchKeyword("knowledge_point_id", String.valueOf(pointId)))
                        .build();
        try {
            qdrantClient.deleteAsync(collection, filter).get(30, TimeUnit.SECONDS);
            log.info("Deleted old chunks from '{}' (knowledgePointId={})",
                    collection, pointId == null ? "ALL" : pointId);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            throw new BusinessException(500, "清理旧向量切片被中断");
        } catch (ExecutionException | TimeoutException e) {
            throw new BusinessException(500, "清理旧向量切片失败: " + e.getMessage());
        }
    }

    /**
     * RAG 问答：向量召回 + Prompt 组装 + 大模型生成。
     */
    public GraphQueryResponse query(GraphQueryRequest req) {
        int topK = req.topK() != null ? req.topK() : 5;

        // 向量搜索
        List<Document> hits = vectorStore.similaritySearch(
                SearchRequest.builder().query(req.query()).topK(topK).build());
        log.info("Qdrant returned {} hits for query='{}'", hits.size(), req.query());

        // 组装 RAG 上下文
        StringBuilder context = new StringBuilder();
        List<GraphQueryResponse.SourceChunk> sources = new ArrayList<>();
        for (int i = 0; i < hits.size(); i++) {
            Document d = hits.get(i);
            context.append("[段落 ").append(i + 1).append("]\n");
            context.append(d.getText()).append("\n\n");

            Map<String, Object> m = d.getMetadata();
            Object score = m.getOrDefault("distance", m.getOrDefault("score", null));
            sources.add(new GraphQueryResponse.SourceChunk(
                    d.getText().length() > 200 ? d.getText().substring(0, 200) + "…" : d.getText(),
                    score instanceof Number ? ((Number) score).doubleValue() : 0.0,
                    toLong(m.get("knowledge_point_id")),
                    (String) m.get("point_name"),
                    (String) m.get("domain_name")
            ));
        }

        String answer = generateRagAnswer(req.query(), context.toString(), hits.size());
        return new GraphQueryResponse(answer, sources);
    }

    private String generateRagAnswer(String question, String context, int hitCount) {
        if (hitCount == 0) {
            return "我没有在已知知识卡里找到和这个问题相关的内容。建议：\n" +
                    "1. 确认你问的方向是否在 JVM / 并发 / MySQL / Redis / 分布式 五大领域内\n" +
                    "2. 或者先访问知识库页面阅读相关主题的知识卡";
        }

        String systemPrompt = """
                你是一位资深 Java 后端面试官兼知识图谱答疑助手。
                你的回答只能基于下方【参考材料】，不要编造材料以外的内容。
                如果【参考材料】里没有答案，坦诚说明，不要强行回答。
                回答风格：结构清晰、要点前置、适当类比、标注参考材料来源。
                用中文回答，字数控制在 300-600 字。""";

        String userPrompt = """
                【参考材料】
                %s

                【问题】
                %s""".formatted(context, question);

        try {
            return chatClientBuilder.build()
                    .prompt()
                    .system(systemPrompt)
                    .user(userPrompt)
                    .call()
                    .content();
        } catch (Exception e) {
            log.warn("Chat generation failed, returning offline fallback: {}", e.getMessage());
            return "（AI 服务暂时不可用，以下为召回材料的摘要）\n\n" +
                    (context.length() > 500 ? context.substring(0, 500) + "…" : context);
        }
    }

    private Long toLong(Object o) {
        if (o == null) return null;
        if (o instanceof Long) return (Long) o;
        if (o instanceof Integer) return ((Integer) o).longValue();
        if (o instanceof Number) return ((Number) o).longValue();
        try { return Long.parseLong(o.toString()); } catch (Exception e) { return null; }
    }
}
