package com.learnloop.graphrag.controller;

import com.learnloop.common.api.Result;
import com.learnloop.graphrag.dto.GraphIndexRequest;
import com.learnloop.graphrag.dto.GraphQueryRequest;
import com.learnloop.graphrag.dto.GraphQueryResponse;
import com.learnloop.graphrag.service.GraphRagService;
import lombok.RequiredArgsConstructor;
import org.springframework.ai.vectorstore.VectorStore;
import org.springframework.ai.vectorstore.SearchRequest;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.Map;

/**
 * GraphRAG 对外接口：索引构建 / RAG 问答 / 状态查询。
 * 向量存储由 Spring AI 自动注入 QdrantVectorStore。
 */
@RestController
@RequestMapping("/api/graphrag")
@RequiredArgsConstructor
public class GraphRagController {

    private final GraphRagService graphRagService;
    private final VectorStore vectorStore;

    /** 重建向量索引（切片 + embedding + 写入 Qdrant） */
    @PostMapping("/index")
    public Result<Map<String, Object>> index(@RequestBody(required = false) GraphIndexRequest req) {
        GraphIndexRequest r = req != null ? req : new GraphIndexRequest();
        int count = graphRagService.rebuildIndex(r.knowledgePointId(), r.force());
        return Result.ok(Map.of(
                "indexedChunks", count,
                "knowledgePointId", r.knowledgePointId() == null ? "ALL" : r.knowledgePointId(),
                "force", r.force()
        ));
    }

    /** RAG 问答：向量召回 + 大模型生成 */
    @PostMapping("/query")
    public Result<GraphQueryResponse> query(@RequestBody GraphQueryRequest req) {
        if (req.query() == null || req.query().isBlank()) {
            return Result.ok(new GraphQueryResponse("请输入你的问题", List.of()));
        }
        return Result.ok(graphRagService.query(req));
    }

    /** 健康检查：跑一条向量搜索看 VectorStore 是否就绪 */
    @GetMapping("/status")
    public Result<Map<String, Object>> status() {
        boolean ready;
        int count = 0;
        try {
            var hits = vectorStore.similaritySearch(SearchRequest.builder().query("G1").topK(1).build());
            ready = true;
            count = hits.size();
        } catch (Exception e) {
            ready = false;
        }
        return Result.ok(Map.of(
                "vectorStoreReady", ready,
                "testHitCount", count,
                "embeddingModel", "embedding-3",
                "chatModel", "glm-4-flash",
                "chunking", "markdown-by-heading (max=800, overlap=120)"
        ));
    }
}
