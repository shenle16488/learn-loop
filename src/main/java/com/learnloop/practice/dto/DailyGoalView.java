package com.learnloop.practice.dto;

public record DailyGoalView(
        int targetCount,
        int todayCount,
        int progressPercent,
        boolean completed,
        int remaining,
        int streakDays
) {
}
