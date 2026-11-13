package com.learnloop.practice.dto;

import java.util.List;

public record PracticeStats(
        long totalAnswers,
        int avgScore,
        int correctRate,
        int streakDays,
        int todayCount,
        List<DailyStat> daily
) {
    public record DailyStat(String date, int count, int avgScore) {
    }
}
