package com.learnloop.note.repository;

import com.learnloop.note.entity.NoteFolder;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface NoteFolderRepository extends JpaRepository<NoteFolder, Long> {

    List<NoteFolder> findByUserIdOrderByCreatedAtAsc(Long userId);

    Optional<NoteFolder> findByIdAndUserId(Long id, Long userId);

    boolean existsByUserIdAndName(Long userId, String name);
}
