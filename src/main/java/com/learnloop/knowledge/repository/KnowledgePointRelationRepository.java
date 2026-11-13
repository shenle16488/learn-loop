package com.learnloop.knowledge.repository;

import com.learnloop.knowledge.entity.KnowledgePointRelation;
import org.springframework.data.jpa.repository.JpaRepository;

public interface KnowledgePointRelationRepository extends JpaRepository<KnowledgePointRelation, Long> {
}
