package com.learnloop.graphrag.chunking;

import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.List;

/**
 * Markdown 感知的 chunker：按一级/二级标题切分，标题作为 chunk 前缀保持语义完整。
 * maxChunkSize 单 chunk 最大字符数，overlap 相邻 chunk 重叠字符数避免边界割裂。
 */
@Component
public class MarkdownChunker {

    private static final int MAX_CHUNK = 800;
    private static final int OVERLAP = 120;

    public List<String> chunk(String markdown) {
        if (markdown == null || markdown.isBlank()) return List.of();

        // 规范化换行
        String normalized = markdown.replace("\r\n", "\n");

        // 策略 1：先按 ## / ### 标题切分语义块
        String[] sections = normalized.split("(?m)^(#{1,6}\\s+.+)$");

        // sections 数组顺序：[标题1, 内容1, 标题2, 内容2, ...]
        List<String> semanticBlocks = new ArrayList<>();
        String curTitle = "";
        StringBuilder curBlock = new StringBuilder();

        for (int i = 0; i < sections.length; i++) {
            String part = sections[i];
            if (part == null) continue;
            String trimmed = part.trim();
            if (trimmed.startsWith("#")) {
                // 遇到标题，先把上一个 block（如果有）收进去
                if (curBlock.length() > 0) {
                    semanticBlocks.add(curBlock.toString().trim());
                    curBlock.setLength(0);
                }
                curTitle = trimmed;
            } else {
                if (curBlock.length() == 0 && !curTitle.isEmpty()) {
                    curBlock.append(curTitle).append("\n\n");
                }
                curBlock.append(part).append("\n");
            }
        }
        if (curBlock.length() > 0) {
            semanticBlocks.add(curBlock.toString().trim());
        }

        // 策略 2：如果语义块仍然太大，硬切分（带 overlap）
        List<String> result = new ArrayList<>();
        for (String block : semanticBlocks) {
            if (block.length() <= MAX_CHUNK) {
                result.add(block);
            } else {
                result.addAll(splitWithOverlap(block, MAX_CHUNK, OVERLAP));
            }
        }
        return result;
    }

    private List<String> splitWithOverlap(String text, int max, int overlap) {
        List<String> chunks = new ArrayList<>();
        int start = 0;
        while (start < text.length()) {
            int end = Math.min(start + max, text.length());
            chunks.add(text.substring(start, end).trim());
            if (end == text.length()) break;
            start = end - overlap;
            // 跳过分隔符（空格/换行）避免 overlap 残留
            while (start < text.length() && Character.isWhitespace(text.charAt(start))) start++;
        }
        return chunks;
    }
}
