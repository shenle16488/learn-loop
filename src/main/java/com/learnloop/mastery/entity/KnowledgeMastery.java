package com.learnloop.mastery.entity;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.Setter;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Entity
@Table(name = "knowledge_mastery")
@Getter
@Setter
public class KnowledgeMastery {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    private Long userId;
    private Long knowledgePointId;
    private Integer masteryScore;
    private Integer level;
    private Integer practiceCount;
    private BigDecimal correctRate;
    private LocalDateTime lastPracticedAt;
}
