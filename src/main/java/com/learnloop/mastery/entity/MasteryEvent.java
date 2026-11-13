package com.learnloop.mastery.entity;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.Setter;

import java.time.LocalDateTime;

@Entity
@Table(name = "mastery_event")
@Getter
@Setter
public class MasteryEvent {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    private Long userId;
    private Long knowledgePointId;
    private Integer delta;
    private String reason;
    private Long refId;
    private LocalDateTime createdAt;
}
