package com.learnloop.note.repository;

import com.learnloop.note.entity.Note;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface NoteRepository extends JpaRepository<Note, Long> {

    List<Note> findByUserIdOrderByUpdatedAtDesc(Long userId);

    Optional<Note> findByIdAndUserId(Long id, Long userId);

    @Query("""
            select n from Note n
            where n.userId = :userId
              and (lower(n.title) like lower(concat('%', :kw, '%'))
                   or lower(n.content) like lower(concat('%', :kw, '%'))
                   or lower(n.tags) like lower(concat('%', :kw, '%')))
            order by n.updatedAt desc
            """)
    List<Note> search(@Param("userId") Long userId, @Param("kw") String kw);
}
