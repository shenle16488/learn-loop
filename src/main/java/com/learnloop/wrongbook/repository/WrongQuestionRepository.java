package com.learnloop.wrongbook.repository;

import com.learnloop.wrongbook.entity.WrongQuestion;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

public interface WrongQuestionRepository extends JpaRepository<WrongQuestion, Long> {

    Optional<WrongQuestion> findByUserIdAndQuestionId(Long userId, Long questionId);

    Optional<WrongQuestion> findByIdAndUserId(Long id, Long userId);

    List<WrongQuestion> findByUserIdOrderByLastWrongAtDesc(Long userId);

    List<WrongQuestion> findByUserIdAndStatusOrderByLastWrongAtDesc(Long userId, String status);

    @Query("""
            select w from WrongQuestion w
            where w.userId = :userId and w.status = 'UNRESOLVED' and w.nextReviewAt <= :now
            order by w.nextReviewAt asc
            """)
    List<WrongQuestion> findDue(@Param("userId") Long userId, @Param("now") LocalDateTime now);
}
