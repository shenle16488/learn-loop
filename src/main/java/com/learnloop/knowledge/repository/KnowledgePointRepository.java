package com.learnloop.knowledge.repository;

import com.learnloop.knowledge.entity.KnowledgePoint;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

public interface KnowledgePointRepository extends JpaRepository<KnowledgePoint, Long> {

    List<KnowledgePoint> findByDomainIdOrderByIdAsc(Long domainId);

    @Query("""
            select p from KnowledgePoint p
            where lower(p.name) like lower(concat('%', :kw, '%'))
               or lower(p.description) like lower(concat('%', :kw, '%'))
            order by p.id asc
            """)
    List<KnowledgePoint> search(@Param("kw") String kw, Pageable pageable);

    interface DomainAvgView {
        Long getDomainId();
        Double getAvgScore();
    }

    @Query("""
            select p.domainId as domainId, avg(m.masteryScore) as avgScore
            from KnowledgeMastery m join KnowledgePoint p on m.knowledgePointId = p.id
            where m.userId = :userId
            group by p.domainId
            """)
    List<DomainAvgView> avgByDomain(@Param("userId") Long userId);
}
