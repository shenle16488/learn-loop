package com.learnloop.question.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.Setter;

@Entity
@Table(name = "question")
@Getter
@Setter
public class Question {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    private Long knowledgePointId;
    private String type;
    private Integer difficulty;
    private String stem;
    private String options;
    private String referenceAnswer;
    private String scoringRubric;
    private String source;
    private String status;
    private String aiMeta;

    /** AI 生成的详细解析（按题目缓存，客观题也复用） */
    @Column(columnDefinition = "MEDIUMTEXT")
    private String explainDetail;
}
