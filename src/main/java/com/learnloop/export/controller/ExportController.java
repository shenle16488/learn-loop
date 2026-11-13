package com.learnloop.export.controller;

import com.learnloop.knowledge.entity.KnowledgePoint;
import com.learnloop.knowledge.repository.KnowledgePointRepository;
import com.learnloop.practice.entity.AnswerRecord;
import com.learnloop.practice.repository.AnswerRecordRepository;
import com.learnloop.question.entity.Question;
import com.learnloop.question.repository.QuestionRepository;
import com.learnloop.wrongbook.entity.WrongQuestion;
import com.learnloop.wrongbook.repository.WrongQuestionRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.Map;
import java.util.function.Function;
import java.util.stream.Collectors;

@RestController
@RequestMapping("/api/export")
@RequiredArgsConstructor
public class ExportController {

    private static final DateTimeFormatter TS = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");

    private final AnswerRecordRepository answerRecordRepository;
    private final WrongQuestionRepository wrongQuestionRepository;
    private final QuestionRepository questionRepository;
    private final KnowledgePointRepository knowledgePointRepository;

    /** 导出学习记录 CSV */
    @GetMapping("/records")
    public ResponseEntity<byte[]> records(@RequestParam(defaultValue = "1") Long userId) {
        List<AnswerRecord> rows = answerRecordRepository.findByUserIdOrderByAnsweredAtDesc(userId);
        Map<Long, Question> questionMap = mapQuestions(rows.stream().map(AnswerRecord::getQuestionId).toList());
        Map<Long, KnowledgePoint> pointMap = mapPoints(questionMap.values().stream()
                .map(Question::getKnowledgePointId).toList());

        StringBuilder sb = new StringBuilder();
        sb.append("作答时间,知识点,题型,题目,我的答案,得分,是否正确,耗时(秒)\r\n");
        for (AnswerRecord r : rows) {
            Question q = questionMap.get(r.getQuestionId());
            KnowledgePoint p = q == null ? null : pointMap.get(q.getKnowledgePointId());
            sb.append(cell(r.getAnsweredAt() == null ? "" : TS.format(r.getAnsweredAt()))).append(',')
                    .append(cell(p == null ? "" : p.getName())).append(',')
                    .append(cell(q == null ? "" : typeLabel(q.getType()))).append(',')
                    .append(cell(q == null ? "" : q.getStem())).append(',')
                    .append(cell(r.getUserAnswer())).append(',')
                    .append(cell(r.getScore())).append(',')
                    .append(cell(Boolean.TRUE.equals(r.getIsCorrect()) ? "是" : "否")).append(',')
                    .append(cell(r.getDurationSeconds())).append("\r\n");
        }
        return csv("学习记录-" + LocalDate.now() + ".csv", sb);
    }

    /** 导出错题本 CSV */
    @GetMapping("/wrongbook")
    public ResponseEntity<byte[]> wrongbook(@RequestParam(defaultValue = "1") Long userId) {
        List<WrongQuestion> rows = wrongQuestionRepository.findByUserIdOrderByLastWrongAtDesc(userId);
        Map<Long, Question> questionMap = mapQuestions(rows.stream().map(WrongQuestion::getQuestionId).toList());
        Map<Long, KnowledgePoint> pointMap = mapPoints(rows.stream()
                .map(WrongQuestion::getKnowledgePointId).toList());

        StringBuilder sb = new StringBuilder();
        sb.append("知识点,题目,错误次数,SRS阶段,状态,上次错误时间,下次复习时间\r\n");
        for (WrongQuestion w : rows) {
            Question q = questionMap.get(w.getQuestionId());
            KnowledgePoint p = pointMap.get(w.getKnowledgePointId());
            sb.append(cell(p == null ? "" : p.getName())).append(',')
                    .append(cell(q == null ? "" : q.getStem())).append(',')
                    .append(cell(w.getWrongCount())).append(',')
                    .append(cell(w.getSrsStage())).append(',')
                    .append(cell("RESOLVED".equals(w.getStatus()) ? "已掌握" : "未解决")).append(',')
                    .append(cell(w.getLastWrongAt() == null ? "" : TS.format(w.getLastWrongAt()))).append(',')
                    .append(cell(w.getNextReviewAt() == null ? "" : TS.format(w.getNextReviewAt()))).append("\r\n");
        }
        return csv("错题本-" + LocalDate.now() + ".csv", sb);
    }

    private Map<Long, Question> mapQuestions(List<Long> ids) {
        return questionRepository.findAllById(ids).stream()
                .collect(Collectors.toMap(Question::getId, Function.identity(), (a, b) -> a));
    }

    private Map<Long, KnowledgePoint> mapPoints(List<Long> ids) {
        return knowledgePointRepository.findAllById(ids).stream()
                .collect(Collectors.toMap(KnowledgePoint::getId, Function.identity(), (a, b) -> a));
    }

    private String typeLabel(String type) {
        if (type == null) return "";
        return switch (type) {
            case "SHORT_ANSWER" -> "简答题";
            case "SINGLE_CHOICE" -> "单选题";
            case "MULTIPLE_CHOICE" -> "多选题";
            case "TRUE_FALSE" -> "判断题";
            default -> type;
        };
    }

    /** CSV 单元格转义：统一加双引号，内部双引号翻倍 */
    private String cell(Object value) {
        String s = value == null ? "" : String.valueOf(value);
        return "\"" + s.replace("\"", "\"\"") + "\"";
    }

    private ResponseEntity<byte[]> csv(String filename, StringBuilder content) {
        byte[] body = content.toString().getBytes(StandardCharsets.UTF_8);
        byte[] withBom = new byte[body.length + 3];
        withBom[0] = (byte) 0xEF;
        withBom[1] = (byte) 0xBB;
        withBom[2] = (byte) 0xBF;
        System.arraycopy(body, 0, withBom, 3, body.length);

        String encoded = URLEncoder.encode(filename, StandardCharsets.UTF_8).replace("+", "%20");
        return ResponseEntity.ok()
                .header(HttpHeaders.CONTENT_DISPOSITION, "attachment; filename*=UTF-8''" + encoded)
                .contentType(MediaType.parseMediaType("text/csv; charset=UTF-8"))
                .body(withBom);
    }
}
