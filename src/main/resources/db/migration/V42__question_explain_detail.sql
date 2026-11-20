-- 题目级 AI 详细解析缓存：同一道题只生成一次，后续直接复用
ALTER TABLE question ADD COLUMN explain_detail MEDIUMTEXT DEFAULT NULL;
