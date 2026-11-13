package com.learnloop.mastery.service;

import com.learnloop.mastery.entity.KnowledgeMastery;
import com.learnloop.mastery.entity.MasteryEvent;
import com.learnloop.mastery.repository.KnowledgeMasteryRepository;
import com.learnloop.mastery.repository.MasteryEventRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;

@Service
@RequiredArgsConstructor
public class MasteryService {

    private final KnowledgeMasteryRepository masteryRepository;
    private final MasteryEventRepository masteryEventRepository;

    @Transactional
    public void applyAnswer(Long userId, Long knowledgePointId, int score, Long answerRecordId) {
        KnowledgeMastery mastery = masteryRepository
                .findByUserIdAndKnowledgePointId(userId, knowledgePointId)
                .orElseGet(() -> {
                    KnowledgeMastery m = new KnowledgeMastery();
                    m.setUserId(userId);
                    m.setKnowledgePointId(knowledgePointId);
                    m.setMasteryScore(0);
                    m.setLevel(0);
                    m.setPracticeCount(0);
                    m.setCorrectRate(java.math.BigDecimal.ZERO);
                    return m;
                });

        int delta = Math.clamp((score - 50) / 5, -10, 10);
        int newScore = Math.clamp(mastery.getMasteryScore() + delta, 0, 100);

        mastery.setMasteryScore(newScore);
        mastery.setLevel(newScore / 20);
        mastery.setPracticeCount(mastery.getPracticeCount() + 1);
        mastery.setLastPracticedAt(LocalDateTime.now());
        masteryRepository.save(mastery);

        MasteryEvent event = new MasteryEvent();
        event.setUserId(userId);
        event.setKnowledgePointId(knowledgePointId);
        event.setDelta(delta);
        event.setReason("ANSWER");
        event.setRefId(answerRecordId);
        event.setCreatedAt(LocalDateTime.now());
        masteryEventRepository.save(event);
    }
}
