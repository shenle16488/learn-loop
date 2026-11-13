package com.learnloop.wrongbook.entity;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.Setter;

import java.time.LocalDateTime;

@Entity
@Table(name = "wrong_question")
@Getter
@Setter
public class WrongQuestion {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    private Long userId;
    private Long questionId;
    private Long knowledgePointId;
    private Integer wrongCount;
    private String status;
    private Integer srsStage;
    private LocalDateTime nextReviewAt;
    private LocalDateTime lastWrongAt;
}
