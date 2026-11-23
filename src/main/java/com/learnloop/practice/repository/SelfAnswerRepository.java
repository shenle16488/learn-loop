package com.learnloop.practice.repository;

import com.learnloop.practice.entity.SelfAnswer;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface SelfAnswerRepository extends JpaRepository<SelfAnswer, Long> {

    Optional<SelfAnswer> findByUserIdAndQuestionId(Long userId, Long questionId);
}
