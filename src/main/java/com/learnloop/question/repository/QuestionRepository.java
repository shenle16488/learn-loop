package com.learnloop.question.repository;

import com.learnloop.question.entity.Question;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

public interface QuestionRepository extends JpaRepository<Question, Long> {

    List<Question> findByKnowledgePointIdAndStatusOrderByIdAsc(Long knowledgePointId, String status);

    long countByKnowledgePointIdAndStatus(Long knowledgePointId, String status);

    /**
     * 按领域 / 知识点 / 难度 / 关键词分页查询题目。
     * 使用显式连接条件而非实体关联，避免额外映射。
     */
    @Query("""
            select q from Question q, KnowledgePoint p
            where q.knowledgePointId = p.id
              and (:status is null or q.status = :status)
              and (:type is null or q.type = :type)
              and (:domainId is null or p.domainId = :domainId)
              and (:knowledgePointId is null or q.knowledgePointId = :knowledgePointId)
              and (:difficulty is null or q.difficulty = :difficulty)
              and (:keyword is null or q.stem like concat('%', :keyword, '%'))
            """)
    Page<Question> search(@Param("domainId") Long domainId,
                          @Param("knowledgePointId") Long knowledgePointId,
                          @Param("difficulty") Integer difficulty,
                          @Param("keyword") String keyword,
                          @Param("status") String status,
                          @Param("type") String type,
                          Pageable pageable);

    /** 全局搜索：按题干模糊匹配已上线题目 */
    @Query("""
            select q from Question q
            where q.status = 'APPROVED'
              and lower(q.stem) like lower(concat('%', :kw, '%'))
            order by q.id asc
            """)
    List<Question> searchByStem(@Param("kw") String kw, Pageable pageable);

    /** 随机抽题：数据库端 order by rand()，用分页对象限制条数 */
    @Query("""
            select q from Question q, KnowledgePoint p
            where q.knowledgePointId = p.id
              and q.status = 'APPROVED'
              and (:domainId is null or p.domainId = :domainId)
              and (:difficulty is null or q.difficulty = :difficulty)
            order by function('rand')
            """)
    List<Question> findRandom(@Param("domainId") Long domainId,
                              @Param("difficulty") Integer difficulty,
                              Pageable pageable);
}
