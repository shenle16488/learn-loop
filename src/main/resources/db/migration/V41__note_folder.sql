-- 学习笔记文件夹
CREATE TABLE IF NOT EXISTS note_folder (
  id BIGINT NOT NULL AUTO_INCREMENT,
  user_id BIGINT NOT NULL,
  name VARCHAR(100) NOT NULL,
  created_at DATETIME NOT NULL,
  updated_at DATETIME NOT NULL,
  PRIMARY KEY (id),
  KEY idx_note_folder_user (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

ALTER TABLE note ADD COLUMN folder_id BIGINT DEFAULT NULL;
ALTER TABLE note ADD KEY idx_note_folder (folder_id);
