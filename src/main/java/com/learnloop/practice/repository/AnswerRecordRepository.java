package com.learnloop.practice.repository;

import com.learnloop.practice.entity.AnswerRecord;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDateTime;
import java.util.List;

public interface AnswerRecordRepository extends JpaRepository<AnswerRecord, Long> {

    Page<AnswerRecord> findByUserIdOrderByAnsweredAtDesc(Long userId, Pageable pageable);

    List<AnswerRecord> findByUserIdOrderByAnsweredAtDesc(Long userId);

    long countByUserId(Long userId);

    long countByQuestionId(Long questionId);

    /** 某题最近一次作答，用于打开题目时直接复用已保存的批改结果 */
    java.util.Optional<AnswerRecord> findFirstByUserIdAndQuestionIdOrderByAnsweredAtDesc(
            Long userId, Long questionId);

    @Query("select avg(a.score) from AnswerRecord a where a.userId = :userId")
    Double avgScore(@Param("userId") Long userId);

    @Query("select count(a) from AnswerRecord a where a.userId = :userId and a.isCorrect = true")
    long countCorrect(@Param("userId") Long userId);

    /** 有作答记录的日期（去重、倒序），用于计算连续学习天数 */
    @Query(value = "select distinct date(answered_at) d from answer_record "
            + "where user_id = ?1 order by d desc", nativeQuery = true)
    List<java.sql.Date> findStudyDates(Long userId);

    /** 指定时间之后的答题数量，用于每日目标进度 */
    @Query("select count(a) from AnswerRecord a where a.userId = :userId and a.answeredAt >= :from")
    long countSince(@Param("userId") Long userId, @Param("from") LocalDateTime from);

    /** 指定时间之后的全部答题记录，用于周报聚合 */
    List<AnswerRecord> findByUserIdAndAnsweredAtGreaterThanEqualOrderByAnsweredAtAsc(
            Long userId, LocalDateTime from);

    /** 指定时间之后的每日题量与平均分 */
    @Query(value = "select date(answered_at) d, count(*) c, round(avg(score)) s from answer_record "
            + "where user_id = ?1 and answered_at >= ?2 group by date(answered_at) order by d", nativeQuery = true)
    List<Object[]> findDailyStats(Long userId, LocalDateTime from);
}
