package com.learnloop.mastery.repository;

import com.learnloop.mastery.entity.KnowledgeMastery;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface KnowledgeMasteryRepository extends JpaRepository<KnowledgeMastery, Long> {

    Optional<KnowledgeMastery> findByUserIdAndKnowledgePointId(Long userId, Long knowledgePointId);

    List<KnowledgeMastery> findByUserId(Long userId);

    @Query("""
            select m from KnowledgeMastery m
            where m.userId = :userId
            order by m.masteryScore asc, m.lastPracticedAt desc nulls last
            """)
    List<KnowledgeMastery> findWeakest(@Param("userId") Long userId, Pageable pageable);
}
