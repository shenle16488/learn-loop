package com.learnloop.practice.dto;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;

public record DailyGoalRequest(
        @NotNull @Min(1) @Max(200) Integer targetCount
) {
}
