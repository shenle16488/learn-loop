-- LearnLoop MVP 建表脚本（对应数据模型设计 v1）

CREATE TABLE sys_user (
  id              BIGINT AUTO_INCREMENT PRIMARY KEY,
  username        VARCHAR(64)  NOT NULL UNIQUE,
  password_hash   VARCHAR(128) NOT NULL,
  nickname        VARCHAR(64),
  target_position VARCHAR(64),
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE knowledge_domain (
  id         BIGINT AUTO_INCREMENT PRIMARY KEY,
  name       VARCHAR(64) NOT NULL,
  tech_stack VARCHAR(32) NOT NULL DEFAULT 'java',
  sort_order INT         NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE knowledge_point (
  id          BIGINT AUTO_INCREMENT PRIMARY KEY,
  domain_id   BIGINT       NOT NULL,
  parent_id   BIGINT       NOT NULL DEFAULT 0,
  name        VARCHAR(128) NOT NULL,
  difficulty  TINYINT      NOT NULL DEFAULT 3,
  frequency   TINYINT      NOT NULL DEFAULT 3,
  description VARCHAR(512),
  KEY idx_kp_domain (domain_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE knowledge_point_relation (
  id      BIGINT AUTO_INCREMENT PRIMARY KEY,
  from_id BIGINT      NOT NULL,
  to_id   BIGINT      NOT NULL,
  type    VARCHAR(16) NOT NULL,
  UNIQUE KEY uk_rel (from_id, to_id, type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE knowledge_card (
  id                 BIGINT AUTO_INCREMENT PRIMARY KEY,
  knowledge_point_id BIGINT       NOT NULL,
  title              VARCHAR(128) NOT NULL,
  content            MEDIUMTEXT,
  source_ref         VARCHAR(512),
  version            INT          NOT NULL DEFAULT 1,
  KEY idx_card_kp (knowledge_point_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE rag_chunk (
  id                 BIGINT AUTO_INCREMENT PRIMARY KEY,
  card_id            BIGINT      NOT NULL,
  knowledge_point_id BIGINT      NOT NULL,
  chunk_index        INT         NOT NULL DEFAULT 0,
  content            TEXT,
  embedding_ref      VARCHAR(64),
  KEY idx_chunk_kp (knowledge_point_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE question (
  id                 BIGINT AUTO_INCREMENT PRIMARY KEY,
  knowledge_point_id BIGINT      NOT NULL,
  type               VARCHAR(16) NOT NULL,
  difficulty         TINYINT     NOT NULL DEFAULT 3,
  stem               TEXT        NOT NULL,
  options            JSON,
  reference_answer   TEXT,
  scoring_rubric     JSON,
  source             VARCHAR(16) NOT NULL DEFAULT 'HUMAN',
  status             VARCHAR(16) NOT NULL DEFAULT 'APPROVED',
  ai_meta            JSON,
  KEY idx_q_kp (knowledge_point_id, difficulty, status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE practice_session (
  id          BIGINT AUTO_INCREMENT PRIMARY KEY,
  user_id     BIGINT      NOT NULL,
  mode        VARCHAR(16) NOT NULL DEFAULT 'PRACTICE',
  started_at  DATETIME,
  finished_at DATETIME
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE answer_record (
  id                BIGINT AUTO_INCREMENT PRIMARY KEY,
  user_id           BIGINT      NOT NULL,
  question_id       BIGINT      NOT NULL,
  session_id        BIGINT,
  user_answer       MEDIUMTEXT,
  score             TINYINT,
  is_correct        TINYINT(1),
  ai_feedback       JSON,
  ai_grading_meta   JSON,
  duration_seconds  INT,
  answered_at       DATETIME    NOT NULL,
  KEY idx_ar_user_time (user_id, answered_at),
  KEY idx_ar_question (question_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE wrong_question (
  id                 BIGINT AUTO_INCREMENT PRIMARY KEY,
  user_id            BIGINT      NOT NULL,
  question_id        BIGINT      NOT NULL,
  knowledge_point_id BIGINT      NOT NULL,
  wrong_count        INT         NOT NULL DEFAULT 1,
  status             VARCHAR(16) NOT NULL DEFAULT 'UNRESOLVED',
  srs_stage          TINYINT     NOT NULL DEFAULT 0,
  next_review_at     DATETIME,
  last_wrong_at      DATETIME,
  UNIQUE KEY uk_wq (user_id, question_id),
  KEY idx_wq_due (user_id, next_review_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE review_log (
  id                BIGINT AUTO_INCREMENT PRIMARY KEY,
  wrong_question_id BIGINT      NOT NULL,
  result            VARCHAR(8)  NOT NULL,
  next_review_at    DATETIME,
  reviewed_at       DATETIME DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE knowledge_mastery (
  id                 BIGINT AUTO_INCREMENT PRIMARY KEY,
  user_id            BIGINT        NOT NULL,
  knowledge_point_id BIGINT        NOT NULL,
  mastery_score      TINYINT       NOT NULL DEFAULT 0,
  level              TINYINT       NOT NULL DEFAULT 0,
  practice_count     INT           NOT NULL DEFAULT 0,
  correct_rate       DECIMAL(5,2)  NOT NULL DEFAULT 0,
  last_practiced_at  DATETIME,
  updated_at         DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uk_mastery (user_id, knowledge_point_id),
  KEY idx_mastery_user_score (user_id, mastery_score)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE mastery_event (
  id                 BIGINT AUTO_INCREMENT PRIMARY KEY,
  user_id            BIGINT      NOT NULL,
  knowledge_point_id BIGINT      NOT NULL,
  delta              INT         NOT NULL,
  reason             VARCHAR(16) NOT NULL,
  ref_id             BIGINT,
  created_at         DATETIME DEFAULT CURRENT_TIMESTAMP,
  KEY idx_me_user (user_id, knowledge_point_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE ai_call_log (
  id                BIGINT AUTO_INCREMENT PRIMARY KEY,
  user_id           BIGINT,
  scene             VARCHAR(16) NOT NULL,
  model             VARCHAR(64),
  prompt_tokens     INT DEFAULT 0,
  completion_tokens INT DEFAULT 0,
  latency_ms        INT DEFAULT 0,
  created_at        DATETIME DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
