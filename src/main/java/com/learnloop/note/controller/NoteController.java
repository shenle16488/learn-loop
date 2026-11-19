package com.learnloop.note.controller;

import com.learnloop.common.api.Result;
import com.learnloop.common.exception.BusinessException;
import com.learnloop.note.dto.NoteRequest;
import com.learnloop.note.entity.Note;
import com.learnloop.note.repository.NoteFolderRepository;
import com.learnloop.note.repository.NoteRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/notes")
@RequiredArgsConstructor
public class NoteController {

    private final NoteRepository noteRepository;
    private final NoteFolderRepository folderRepository;

    @GetMapping
    public Result<List<Note>> list(@RequestParam(defaultValue = "1") Long userId,
                                   @RequestParam(required = false) String keyword,
                                   @RequestParam(required = false) Long folderId,
                                   @RequestParam(defaultValue = "false") boolean uncategorized) {
        String kw = keyword == null ? "" : keyword.trim();
        int mode = uncategorized ? 2 : (folderId != null ? 1 : 0);
        return Result.ok(noteRepository.query(userId, mode, folderId, kw));
    }

    @GetMapping("/{id}")
    public Result<Note> get(@PathVariable Long id, @RequestParam(defaultValue = "1") Long userId) {
        return Result.ok(require(id, userId));
    }

    @PostMapping
    public Result<Note> create(@RequestBody NoteRequest req,
                               @RequestParam(defaultValue = "1") Long userId) {
        Note note = new Note();
        note.setUserId(userId);
        apply(note, req);
        return Result.ok(noteRepository.save(note));
    }

    @PutMapping("/{id}")
    public Result<Note> update(@PathVariable Long id, @RequestBody NoteRequest req,
                               @RequestParam(defaultValue = "1") Long userId) {
        Note note = require(id, userId);
        apply(note, req);
        return Result.ok(noteRepository.save(note));
    }

    @DeleteMapping("/{id}")
    public Result<Map<String, Object>> delete(@PathVariable Long id,
                                             @RequestParam(defaultValue = "1") Long userId) {
        noteRepository.delete(require(id, userId));
        return Result.ok(Map.of("deletedId", id));
    }

    private Note require(Long id, Long userId) {
        return noteRepository.findByIdAndUserId(id, userId)
                .orElseThrow(() -> new BusinessException(404, "笔记不存在: " + id));
    }

    private void apply(Note note, NoteRequest req) {
        String title = req.title() == null ? "" : req.title().trim();
        if (title.isEmpty()) {
            throw new BusinessException(400, "笔记标题不能为空");
        }
        note.setTitle(title);
        note.setContent(req.content() == null ? "" : req.content());
        note.setTags(req.tags() == null ? "" : req.tags().trim());
        Long folderId = req.folderId();
        if (folderId != null) {
            folderRepository.findByIdAndUserId(folderId, note.getUserId())
                    .orElseThrow(() -> new BusinessException(400, "文件夹不存在: " + folderId));
        }
        note.setFolderId(folderId);
    }
}
