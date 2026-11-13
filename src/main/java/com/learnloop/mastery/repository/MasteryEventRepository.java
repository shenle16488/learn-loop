package com.learnloop.mastery.repository;

import com.learnloop.mastery.entity.MasteryEvent;
import org.springframework.data.jpa.repository.JpaRepository;

public interface MasteryEventRepository extends JpaRepository<MasteryEvent, Long> {
}
