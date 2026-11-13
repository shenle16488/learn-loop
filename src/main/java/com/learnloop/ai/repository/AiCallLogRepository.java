package com.learnloop.ai.repository;

import com.learnloop.ai.entity.AiCallLog;
import org.springframework.data.jpa.repository.JpaRepository;

public interface AiCallLogRepository extends JpaRepository<AiCallLog, Long> {
}
