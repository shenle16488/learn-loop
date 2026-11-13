package com.learnloop.wrongbook.service;

import com.learnloop.wrongbook.entity.WrongQuestion;
import com.learnloop.wrongbook.repository.WrongQuestionRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;

@Service
@RequiredArgsConstructor
public class WrongBookService {

    private static final int[] SRS_INTERVAL_DAYS = {1, 2, 4, 7, 15, 30, 60};
    private static final int PASS_THRESHOLD_SCORE = 80;
    private static final int WRONG_THRESHOLD_SCORE = 60;

    private final WrongQuestionRepository wrongQuestionRepository;

    @Transactional
    public void applyAnswerResult(Long userId, Long questionId, Long knowledgePointId, int score) {
        LocalDateTime now = LocalDateTime.now();
        WrongQuestion wq = wrongQuestionRepository
                .findByUserIdAndQuestionId(userId, questionId)
                .orElse(null);

        if (score < WRONG_THRESHOLD_SCORE) {
            if (wq == null) {
                wq = new WrongQuestion();
                wq.setUserId(userId);
                wq.setQuestionId(questionId);
                wq.setKnowledgePointId(knowledgePointId);
                wq.setWrongCount(0);
                wq.setSrsStage(0);
            }
            wq.setWrongCount(wq.getWrongCount() + 1);
            wq.setSrsStage(0);
            wq.setStatus("UNRESOLVED");
            wq.setLastWrongAt(now);
            wq.setNextReviewAt(now.plusDays(SRS_INTERVAL_DAYS[0]));
            wrongQuestionRepository.save(wq);
        } else if (wq != null && score >= PASS_THRESHOLD_SCORE) {
            int nextStage = wq.getSrsStage() + 1;
            if (nextStage >= SRS_INTERVAL_DAYS.length) {
                wq.setStatus("RESOLVED");
                wq.setNextReviewAt(null);
            } else {
                wq.setSrsStage(nextStage);
                wq.setNextReviewAt(now.plusDays(SRS_INTERVAL_DAYS[nextStage]));
            }
            wrongQuestionRepository.save(wq);
        }
    }

    @Transactional(readOnly = true)
    public List<WrongQuestion> findDue(Long userId) {
        return wrongQuestionRepository.findDue(userId, LocalDateTime.now());
    }
}
