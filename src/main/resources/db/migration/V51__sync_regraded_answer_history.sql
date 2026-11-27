-- 同步本轮标准答案纠正影响的历史作答。
-- 仅在记录 ID、题号、用户、原答案和原分数全部匹配时处理，避免空库或其他环境误写。
DROP TEMPORARY TABLE IF EXISTS audit_regrade;
CREATE TEMPORARY TABLE audit_regrade (
  id BIGINT PRIMARY KEY,
  user_id BIGINT NOT NULL,
  question_id BIGINT NOT NULL,
  knowledge_point_id BIGINT NOT NULL,
  old_score TINYINT NOT NULL,
  new_score TINYINT NOT NULL
);

INSERT INTO audit_regrade (id,user_id,question_id,knowledge_point_id,old_score,new_score)
SELECT ar.id,ar.user_id,ar.question_id,q.knowledge_point_id,ar.score,expected.new_score
FROM answer_record ar
JOIN question q ON q.id=ar.question_id
JOIN (
  SELECT 24 AS id,1603 AS question_id,'A' AS old_answer,100 AS old_score,0 AS new_score UNION ALL
  SELECT 42,1603,'B',0,100 UNION ALL
  SELECT 99,1603,'B',0,100 UNION ALL
  SELECT 101,1869,'B',100,0 UNION ALL
  SELECT 107,2295,'A',0,0 UNION ALL
  SELECT 110,3651,'C',0,0 UNION ALL
  SELECT 141,3614,'B',0,100 UNION ALL
  SELECT 148,5835,'A',100,0 UNION ALL
  SELECT 154,3119,'D',0,0 UNION ALL
  SELECT 157,2349,'A',100,0 UNION ALL
  SELECT 161,3928,'B',0,0
) expected ON expected.id=ar.id AND expected.question_id=ar.question_id
WHERE ar.user_id=1
  AND ar.user_answer <=> expected.old_answer
  AND ar.score=expected.old_score;

UPDATE answer_record ar
JOIN audit_regrade correction ON correction.id=ar.id
SET ar.score=correction.new_score,
    ar.is_correct=IF(correction.new_score=100,1,0);

UPDATE answer_record ar
JOIN audit_regrade correction ON correction.id=ar.id
JOIN question q ON q.id=ar.question_id
SET ar.ai_feedback = JSON_OBJECT(
  'score', ar.score,
  'comment', IF(ar.score=100,'回答正确。',CONCAT('回答错误，正确答案是 ',q.reference_answer,'。')),
  'strengths', IF(ar.score=100,JSON_ARRAY('选项判断正确'),JSON_ARRAY()),
  'wrongPoints', IF(ar.score=100,JSON_ARRAY(),JSON_ARRAY(CONCAT('你的答案：',ar.user_answer))),
  'missedPoints', IF(ar.score=100,JSON_ARRAY(),JSON_ARRAY(CONCAT('正确答案：',q.reference_answer))),
  'detailedAnswer', CONCAT(
    '正确答案：',q.reference_answer,'\n选项解析：\n',
    (SELECT GROUP_CONCAT(CONCAT(o.option_key,'. ',o.option_text,
       IF(LOCATE(o.option_key,q.reference_answer)>0,'（正确）','')) SEPARATOR '\n')
     FROM JSON_TABLE(q.options,'$[*]' COLUMNS(
       option_key VARCHAR(8) PATH '$.key', option_text TEXT PATH '$.text')) o),
    '\n评分要点：\n',
    (SELECT GROUP_CONCAT(r.item SEPARATOR '\n')
     FROM JSON_TABLE(q.scoring_rubric,'$[*]' COLUMNS(item TEXT PATH '$')) r)
  )
);

-- 掌握度不重复增加练习次数，仅按实际匹配记录的新旧分数追加净修正事件。
UPDATE knowledge_mastery km
JOIN (
  SELECT user_id,knowledge_point_id,
         SUM(((new_score-50) DIV 5)-((old_score-50) DIV 5)) AS delta
  FROM audit_regrade
  GROUP BY user_id,knowledge_point_id
  HAVING delta<>0
) correction ON correction.user_id=km.user_id
            AND correction.knowledge_point_id=km.knowledge_point_id
SET km.mastery_score=GREATEST(0,LEAST(100,km.mastery_score+correction.delta)),
    km.level=FLOOR(GREATEST(0,LEAST(100,km.mastery_score+correction.delta))/20);

INSERT INTO mastery_event (user_id,knowledge_point_id,delta,reason,ref_id,created_at)
SELECT user_id,knowledge_point_id,delta,'AUDIT_FIX',NULL,NOW()
FROM (
  SELECT user_id,knowledge_point_id,
         SUM(((new_score-50) DIV 5)-((old_score-50) DIV 5)) AS delta
  FROM audit_regrade
  GROUP BY user_id,knowledge_point_id
  HAVING delta<>0
) correction;

-- Q1603 的三条记录全部匹配后，按 0、100、100 的时间顺序重放错题本结果。
UPDATE wrong_question wq
SET wq.wrong_count=1,wq.srs_stage=2,wq.status='UNRESOLVED',
    wq.next_review_at=DATE_ADD(NOW(),INTERVAL 4 DAY)
WHERE wq.user_id=1 AND wq.question_id=1603
  AND (SELECT COUNT(*) FROM audit_regrade WHERE user_id=1 AND question_id=1603)=3;

-- Q3614 由 0 修正为 100，在既有错题记录上推进一个 SRS 阶段。
UPDATE wrong_question wq
SET wq.wrong_count=1,wq.srs_stage=1,wq.status='UNRESOLVED',
    wq.next_review_at=DATE_ADD(NOW(),INTERVAL 2 DAY)
WHERE wq.user_id=1 AND wq.question_id=3614
  AND EXISTS (SELECT 1 FROM audit_regrade WHERE user_id=1 AND question_id=3614 AND new_score=100);

-- 三题由正确修正为错误，按当前题号与知识点建立或重置错题状态。
INSERT INTO wrong_question
(user_id,question_id,knowledge_point_id,wrong_count,status,srs_stage,next_review_at,last_wrong_at)
SELECT correction.user_id,correction.question_id,correction.knowledge_point_id,
       1,'UNRESOLVED',0,DATE_ADD(NOW(),INTERVAL 1 DAY),NOW()
FROM audit_regrade correction
WHERE correction.question_id IN (1869,5835,2349) AND correction.new_score<60
ON DUPLICATE KEY UPDATE
 wrong_count=VALUES(wrong_count),knowledge_point_id=VALUES(knowledge_point_id),
 status='UNRESOLVED',srs_stage=0,next_review_at=VALUES(next_review_at),
 last_wrong_at=VALUES(last_wrong_at);

DROP TEMPORARY TABLE audit_regrade;
