package com.learnloop.note.controller;

import com.learnloop.common.api.Result;
import com.learnloop.common.exception.BusinessException;
import com.learnloop.note.dto.NoteFolderRequest;
import com.learnloop.note.entity.NoteFolder;
import com.learnloop.note.repository.NoteFolderRepository;
import com.learnloop.note.repository.NoteRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.transaction.annotation.Transactional;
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
@RequestMapping("/api/note-folders")
@RequiredArgsConstructor
public class NoteFolderController {

    private final NoteFolderRepository folderRepository;
    private final NoteRepository noteRepository;

    @GetMapping
    public Result<List<NoteFolder>> list(@RequestParam(defaultValue = "1") Long userId) {
        return Result.ok(folderRepository.findByUserIdOrderByCreatedAtAsc(userId));
    }

    @PostMapping
    public Result<NoteFolder> create(@RequestBody NoteFolderRequest req,
                                     @RequestParam(defaultValue = "1") Long userId) {
        String name = req.name() == null ? "" : req.name().trim();
        if (name.isEmpty()) {
            throw new BusinessException(400, "文件夹名称不能为空");
        }
        if (name.length() > 100) {
            throw new BusinessException(400, "文件夹名称最长 100 个字符");
        }
        if (folderRepository.existsByUserIdAndName(userId, name)) {
            throw new BusinessException(400, "已存在同名文件夹：" + name);
        }
        NoteFolder folder = new NoteFolder();
        folder.setUserId(userId);
        folder.setName(name);
        return Result.ok(folderRepository.save(folder));
    }

    @PutMapping("/{id}")
    public Result<NoteFolder> rename(@PathVariable Long id, @RequestBody NoteFolderRequest req,
                                     @RequestParam(defaultValue = "1") Long userId) {
        NoteFolder folder = require(id, userId);
        String name = req.name() == null ? "" : req.name().trim();
        if (name.isEmpty()) {
            throw new BusinessException(400, "文件夹名称不能为空");
        }
        folder.setName(name);
        return Result.ok(folderRepository.save(folder));
    }

    @DeleteMapping("/{id}")
    @Transactional
    public Result<Map<String, Object>> delete(@PathVariable Long id,
                                             @RequestParam(defaultValue = "1") Long userId) {
        require(id, userId);
        int moved = noteRepository.clearFolder(userId, id);
        folderRepository.deleteById(id);
        return Result.ok(Map.of("deletedId", id, "movedNotes", moved));
    }

    private NoteFolder require(Long id, Long userId) {
        return folderRepository.findByIdAndUserId(id, userId)
                .orElseThrow(() -> new BusinessException(404, "文件夹不存在: " + id));
    }
}
