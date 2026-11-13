package com.learnloop.knowledge.repository;

import com.learnloop.knowledge.entity.KnowledgeDomain;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

public interface KnowledgeDomainRepository extends JpaRepository<KnowledgeDomain, Long> {

    List<KnowledgeDomain> findAllByOrderBySortOrderAsc();

    @Query("""
            select d from KnowledgeDomain d
            where lower(d.name) like lower(concat('%', :kw, '%'))
               or lower(d.techStack) like lower(concat('%', :kw, '%'))
            order by d.sortOrder asc
            """)
    List<KnowledgeDomain> search(@Param("kw") String kw, Pageable pageable);
}
