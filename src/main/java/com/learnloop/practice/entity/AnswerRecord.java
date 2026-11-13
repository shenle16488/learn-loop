package com.learnloop.practice.entity;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.Setter;

import java.time.LocalDateTime;

@Entity
@Table(name = "answer_record")
@Getter
@Setter
public class AnswerRecord {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    private Long userId;
    private Long questionId;
    private Long sessionId;
    private String userAnswer;
    private Integer score;
    private Boolean isCorrect;
    private String aiFeedback;
    private String aiGradingMeta;
    private Integer durationSeconds;
    private LocalDateTime answeredAt;
}
