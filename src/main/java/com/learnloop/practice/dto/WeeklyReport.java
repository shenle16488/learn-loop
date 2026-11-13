package com.learnloop.practice.dto;

import java.util.List;

/**
 * 学习周报：近 7 天聚合数据，并与上一个 7 天做对比。
 */
public record WeeklyReport(
        String startDate,
        String endDate,
        int totalAnswers,
        int activeDays,
        int avgScore,
        int correctRate,
        int prevAnswers,
        int prevAvgScore,
        int prevCorrectRate,
        List<DailyStat> daily,
        List<WeakPoint> weakPoints
) {
    public record DailyStat(String date, int count, int avgScore) {
    }

    public record WeakPoint(Long knowledgePointId, String name, int attempts, int avgScore) {
    }
}
