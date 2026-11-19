package com.learnloop.note.dto;

public record NoteRequest(String title, String content, String tags, Long folderId) {
}
