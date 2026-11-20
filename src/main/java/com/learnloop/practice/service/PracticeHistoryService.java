package com.learnloop.practice.service;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.learnloop.ai.dto.GradingResult;
import com.learnloop.common.api.PageResult;
import com.learnloop.common.exception.BusinessException;
import com.learnloop.knowledge.entity.KnowledgePoint;
import com.learnloop.knowledge.repository.KnowledgePointRepository;
import com.learnloop.practice.dto.AnswerRecordDetail;
import com.learnloop.practice.dto.AnswerRecordView;
import com.learnloop.practice.dto.PracticeStats;
import com.learnloop.practice.dto.WeeklyReport;
import com.learnloop.practice.entity.AnswerRecord;
import com.learnloop.practice.repository.AnswerRecordRepository;
import com.learnloop.question.entity.Question;
import com.learnloop.question.repository.QuestionRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

@Service
@RequiredArgsConstructor
public class PracticeHistoryService {

    private static final int TREND_DAYS = 14;
    private static final int WEEK_DAYS = 7;

    private final AnswerRecordRepository recordRepository;
    private final QuestionRepository questionRepository;
    private final KnowledgePointRepository pointRepository;
    private final ObjectMapper objectMapper;

    @Transactional(readOnly = true)
    public PageResult<AnswerRecordView> records(Long userId, int page, int size) {
        int safePage = Math.max(0, page);
        int safeSize = Math.clamp(size, 1, 100);
        Page<AnswerRecord> result = recordRepository.findByUserIdOrderByAnsweredAtDesc(
                userId, PageRequest.of(safePage, safeSize));

        List<Long> questionIds = result.getContent().stream().map(AnswerRecord::getQuestionId).distinct().toList();
        Map<Long, Question> questionMap = new HashMap<>();
        questionRepository.findAllById(questionIds).forEach(q -> questionMap.put(q.getId(), q));

        List<Long> pointIds = questionMap.values().stream().map(Question::getKnowledgePointId).distinct().toList();
        Map<Long, KnowledgePoint> pointMap = new HashMap<>();
        pointRepository.findAllById(pointIds).forEach(p -> pointMap.put(p.getId(), p));

        List<AnswerRecordView> items = result.getContent().stream()
                .map(r -> {
                    Question q = questionMap.get(r.getQuestionId());
                    KnowledgePoint p = q == null ? null : pointMap.get(q.getKnowledgePointId());
                    return new AnswerRecordView(
                            r.getId(),
                            r.getQuestionId(),
                            q == null ? null : q.getStem(),
                            p == null ? null : p.getName(),
                            r.getScore(),
                            r.getIsCorrect(),
                            r.getDurationSeconds(),
                            r.getAnsweredAt());
                })
                .toList();
        return PageResult.of(items, result.getTotalElements(), safePage, safeSize);
    }

    @Transactional(readOnly = true)
    public AnswerRecordDetail detail(Long userId, Long recordId) {
        AnswerRecord r = recordRepository.findById(recordId)
                .filter(x -> x.getUserId().equals(userId))
                .orElseThrow(() -> new BusinessException(404, "答题记录不存在: " + recordId));
        Question q = questionRepository.findById(r.getQuestionId()).orElse(null);
        KnowledgePoint p = q == null ? null
                : pointRepository.findById(q.getKnowledgePointId()).orElse(null);

        GradingResult grading = parseGrading(r.getAiFeedback());
        // 历史记录若只存了简版解析（"正确答案：..."），而题目已有 AI 详解缓存，直接用缓存展示
        String cached = q == null ? null : q.getExplainDetail();
        if (cached != null && !cached.isBlank() && grading != null
                && (grading.detailedAnswer() == null || grading.detailedAnswer().isBlank()
                    || grading.detailedAnswer().trim().startsWith("正确答案："))) {
            grading = new GradingResult(grading.score(), grading.strengths(), grading.missedPoints(),
                    grading.wrongPoints(), grading.comment(), cached);
        }

        return new AnswerRecordDetail(
                r.getId(),
                r.getQuestionId(),
                q == null ? null : q.getStem(),
                q == null ? null : q.getType(),
                q == null ? null : q.getOptions(),
                p == null ? null : p.getName(),
                q == null ? null : q.getDifficulty(),
                r.getScore(),
                r.getIsCorrect(),
                r.getUserAnswer(),
                q == null ? null : q.getReferenceAnswer(),
                q == null ? null : q.getScoringRubric(),
                grading,
                r.getAnsweredAt());
    }

    /** 某题最近一次作答详情；从未作答返回 null，供前端直接展示已保存的批改结果 */
    @Transactional(readOnly = true)
    public AnswerRecordDetail lastRecordOfQuestion(Long userId, Long questionId) {
        return recordRepository.findFirstByUserIdAndQuestionIdOrderByAnsweredAtDesc(userId, questionId)
                .map(r -> detail(userId, r.getId()))
                .orElse(null);
    }

    @Transactional(readOnly = true)
    public PracticeStats stats(Long userId) {
        long total = recordRepository.countByUserId(userId);
        Double avg = recordRepository.avgScore(userId);
        long correct = recordRepository.countCorrect(userId);

        LocalDate today = LocalDate.now();
        List<java.sql.Date> studyDates = recordRepository.findStudyDates(userId);
        Set<LocalDate> studied = new HashSet<>();
        for (java.sql.Date d : studyDates) {
            if (d != null) studied.add(d.toLocalDate());
        }
        LocalDate cursor = studied.contains(today) ? today : today.minusDays(1);
        int streak = 0;
        while (studied.contains(cursor)) {
            streak++;
            cursor = cursor.minusDays(1);
        }

        List<PracticeStats.DailyStat> daily = new ArrayList<>();
        Map<LocalDate, int[]> raw = new HashMap<>();
        for (Object[] row : recordRepository.findDailyStats(userId, today.minusDays(TREND_DAYS - 1L).atStartOfDay())) {
            LocalDate d = ((java.sql.Date) row[0]).toLocalDate();
            raw.put(d, new int[]{((Number) row[1]).intValue(), ((Number) row[2]).intValue()});
        }
        for (int i = TREND_DAYS - 1; i >= 0; i--) {
            LocalDate d = today.minusDays(i);
            int[] v = raw.get(d);
            daily.add(new PracticeStats.DailyStat(
                    d.toString(),
                    v == null ? 0 : v[0],
                    v == null ? 0 : v[1]));
        }

        int avgScore = avg == null ? 0 : (int) Math.round(avg);
        int correctRate = total == 0 ? 0 : (int) Math.round(correct * 100.0 / total);
        int todayCount = raw.get(today) == null ? 0 : raw.get(today)[0];

        return new PracticeStats(total, avgScore, correctRate, streak, todayCount, daily);
    }

    @Transactional(readOnly = true)
    public WeeklyReport weeklyReport(Long userId) {
        LocalDate today = LocalDate.now();
        LocalDate start = today.minusDays(WEEK_DAYS - 1L);
        LocalDate prevStart = start.minusDays(WEEK_DAYS);

        List<AnswerRecord> records = recordRepository
                .findByUserIdAndAnsweredAtGreaterThanEqualOrderByAnsweredAtAsc(userId, prevStart.atStartOfDay());
        List<AnswerRecord> current = records.stream()
                .filter(r -> !r.getAnsweredAt().toLocalDate().isBefore(start))
                .toList();
        List<AnswerRecord> previous = records.stream()
                .filter(r -> r.getAnsweredAt().toLocalDate().isBefore(start))
                .toList();

        Map<LocalDate, int[]> dailyRaw = new HashMap<>();
        for (AnswerRecord r : current) {
            int[] v = dailyRaw.computeIfAbsent(r.getAnsweredAt().toLocalDate(), k -> new int[2]);
            v[0]++;
            v[1] += scoreOf(r);
        }
        List<WeeklyReport.DailyStat> daily = new ArrayList<>();
        for (int i = WEEK_DAYS - 1; i >= 0; i--) {
            LocalDate d = today.minusDays(i);
            int[] v = dailyRaw.get(d);
            daily.add(new WeeklyReport.DailyStat(
                    d.toString(),
                    v == null ? 0 : v[0],
                    v == null || v[0] == 0 ? 0 : Math.round((float) v[1] / v[0])));
        }

        return new WeeklyReport(
                start.toString(),
                today.toString(),
                current.size(),
                dailyRaw.size(),
                avgScoreOf(current),
                correctRateOf(current),
                previous.size(),
                avgScoreOf(previous),
                correctRateOf(previous),
                daily,
                weakPointsOf(current));
    }

    /** 本周作答次数 >= 2 且均分最低的 5 个知识点 */
    private List<WeeklyReport.WeakPoint> weakPointsOf(List<AnswerRecord> records) {
        if (records.isEmpty()) return List.of();

        Map<Long, Long> questionToPoint = new HashMap<>();
        questionRepository.findAllById(records.stream().map(AnswerRecord::getQuestionId).distinct().toList())
                .forEach(q -> questionToPoint.put(q.getId(), q.getKnowledgePointId()));

        Map<Long, int[]> stats = new HashMap<>();
        for (AnswerRecord r : records) {
            Long pointId = questionToPoint.get(r.getQuestionId());
            if (pointId == null) continue;
            int[] v = stats.computeIfAbsent(pointId, k -> new int[2]);
            v[0]++;
            v[1] += scoreOf(r);
        }
        Map<Long, String> names = new HashMap<>();
        pointRepository.findAllById(stats.keySet()).forEach(p -> names.put(p.getId(), p.getName()));

        return stats.entrySet().stream()
                .map(e -> new WeeklyReport.WeakPoint(
                        e.getKey(),
                        names.getOrDefault(e.getKey(), "未知知识点"),
                        e.getValue()[0],
                        Math.round((float) e.getValue()[1] / e.getValue()[0])))
                .filter(w -> w.attempts() >= 2)
                .sorted(Comparator.comparingInt(WeeklyReport.WeakPoint::avgScore)
                        .thenComparing(Comparator.comparingInt(WeeklyReport.WeakPoint::attempts).reversed()))
                .limit(5)
                .toList();
    }

    private static int scoreOf(AnswerRecord record) {
        return record.getScore() == null ? 0 : record.getScore();
    }

    private static int avgScoreOf(List<AnswerRecord> records) {
        if (records.isEmpty()) return 0;
        return (int) Math.round(records.stream().mapToInt(PracticeHistoryService::scoreOf).average().orElse(0));
    }

    private static int correctRateOf(List<AnswerRecord> records) {
        if (records.isEmpty()) return 0;
        long correct = records.stream().filter(r -> Boolean.TRUE.equals(r.getIsCorrect())).count();
        return (int) Math.round(correct * 100.0 / records.size());
    }

    private GradingResult parseGrading(String json) {
        if (json == null || json.isBlank()) return null;
        try {
            return objectMapper.readValue(json, GradingResult.class);
        } catch (Exception e) {
            return null;
        }
    }
}
