package com.learnloop.practice.dto;

import com.learnloop.ai.dto.GradingResult;

public record SubmitAnswerResponse(
        Long answerId,
        int score,
        GradingResult grading
) {
}
