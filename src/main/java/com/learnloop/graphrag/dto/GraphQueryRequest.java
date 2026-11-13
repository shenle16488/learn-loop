package com.learnloop.graphrag.dto;

import java.util.List;

public record GraphQueryRequest(
        String query,
        Integer topK,
        Long knowledgePointId    // 可选：限定在某个知识点范围内搜索
) {
    public GraphQueryRequest(String query) {
        this(query, 5, null);
    }
}
