package com.learnloop.practice.service;

import com.learnloop.practice.dto.DailyGoalView;
import com.learnloop.practice.entity.DailyGoal;
import com.learnloop.practice.repository.AnswerRecordRepository;
import com.learnloop.practice.repository.DailyGoalRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.HashSet;
import java.util.Set;

@Service
@RequiredArgsConstructor
public class DailyGoalService {

    private static final int DEFAULT_TARGET = 20;

    private final DailyGoalRepository goalRepository;
    private final AnswerRecordRepository recordRepository;

    @Transactional(readOnly = true)
    public DailyGoalView get(Long userId) {
        int target = goalRepository.findByUserId(userId)
                .map(DailyGoal::getTargetCount)
                .orElse(DEFAULT_TARGET);
        LocalDate today = LocalDate.now();
        int todayCount = (int) recordRepository.countSince(userId, today.atStartOfDay());
        return view(target, todayCount, computeStreak(userId, today));
    }

    @Transactional
    public DailyGoalView update(Long userId, int targetCount) {
        LocalDateTime now = LocalDateTime.now();
        DailyGoal goal = goalRepository.findByUserId(userId).orElseGet(() -> {
            DailyGoal created = new DailyGoal();
            created.setUserId(userId);
            created.setCreatedAt(now);
            return created;
        });
        goal.setTargetCount(targetCount);
        goal.setUpdatedAt(now);
        goalRepository.save(goal);

        LocalDate today = LocalDate.now();
        int todayCount = (int) recordRepository.countSince(userId, today.atStartOfDay());
        return view(targetCount, todayCount, computeStreak(userId, today));
    }

    private DailyGoalView view(int target, int todayCount, int streak) {
        int percent = target <= 0 ? 0 : (int) Math.min(100L, Math.round(todayCount * 100.0 / target));
        int remaining = Math.max(0, target - todayCount);
        return new DailyGoalView(target, todayCount, percent, todayCount >= target, remaining, streak);
    }

    private int computeStreak(Long userId, LocalDate today) {
        Set<LocalDate> studied = new HashSet<>();
        for (java.sql.Date d : recordRepository.findStudyDates(userId)) {
            if (d != null) studied.add(d.toLocalDate());
        }
        LocalDate cursor = studied.contains(today) ? today : today.minusDays(1);
        int streak = 0;
        while (studied.contains(cursor)) {
            streak++;
            cursor = cursor.minusDays(1);
        }
        return streak;
    }
}
