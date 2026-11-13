package com.learnloop.knowledge.repository;

import com.learnloop.knowledge.entity.KnowledgeCard;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface KnowledgeCardRepository extends JpaRepository<KnowledgeCard, Long> {

    List<KnowledgeCard> findByKnowledgePointIdOrderByIdAsc(Long knowledgePointId);

    List<KnowledgeCard> findByKnowledgePointIdIn(List<Long> knowledgePointIds);

    Optional<KnowledgeCard> findFirstByKnowledgePointIdOrderByVersionDesc(Long knowledgePointId);
}
