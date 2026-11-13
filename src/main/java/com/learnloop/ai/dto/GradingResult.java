package com.learnloop.ai.dto;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;

import java.util.List;

@JsonIgnoreProperties(ignoreUnknown = true)
public record GradingResult(
        Integer score,
        List<String> strengths,
        List<String> missedPoints,
        List<String> wrongPoints,
        String comment,
        String detailedAnswer
) {
}
