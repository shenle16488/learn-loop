package com.learnloop.knowledge.dto;

public record PointView(
        Long id,
        String name,
        Integer difficulty,
        Integer frequency,
        Integer masteryScore
) {
}
