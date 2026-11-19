package com.learnloop.note.repository;

import com.learnloop.note.entity.Note;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface NoteRepository extends JpaRepository<Note, Long> {

    List<Note> findByUserIdOrderByUpdatedAtDesc(Long userId);

    Optional<Note> findByIdAndUserId(Long id, Long userId);

    /**
     * folderMode: 0=全部，1=指定文件夹（folderId），2=未分类
     */
    @Query("""
            select n from Note n
            where n.userId = :userId
              and (:folderMode = 0
                   or (:folderMode = 1 and n.folderId = :folderId)
                   or (:folderMode = 2 and n.folderId is null))
              and (:kw = ''
                   or lower(n.title) like lower(concat('%', :kw, '%'))
                   or lower(n.content) like lower(concat('%', :kw, '%'))
                   or lower(n.tags) like lower(concat('%', :kw, '%')))
            order by n.updatedAt desc
            """)
    List<Note> query(@Param("userId") Long userId,
                     @Param("folderMode") int folderMode,
                     @Param("folderId") Long folderId,
                     @Param("kw") String kw);

    @Modifying
    @Query("update Note n set n.folderId = null where n.userId = :userId and n.folderId = :folderId")
    int clearFolder(@Param("userId") Long userId, @Param("folderId") Long folderId);
}
