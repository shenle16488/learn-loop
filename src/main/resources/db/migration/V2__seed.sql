-- 种子数据：Java 后端知识树 + 示例题 + 演示用户

INSERT INTO sys_user (id, username, password_hash, nickname, target_position) VALUES
(1, 'demo', '$2a$10$demohashdemohashdemohashdemohashdemohashdemo', '码农小明', 'Java后端工程师');

INSERT INTO knowledge_domain (id, name, tech_stack, sort_order) VALUES
(1, 'JVM', 'java', 1),
(2, '并发编程', 'java', 2),
(3, 'MySQL', 'java', 3),
(4, 'Redis', 'java', 4),
(5, '分布式', 'java', 5);

INSERT INTO knowledge_point (id, domain_id, parent_id, name, difficulty, frequency, description) VALUES
(1,  1, 0, 'JVM 内存区域',        2, 4, '堆、栈、方法区、程序计数器等运行时数据区'),
(2,  1, 0, '类加载机制',          3, 3, '加载、验证、准备、解析、初始化与双亲委派'),
(3,  1, 0, '垃圾回收基础',        4, 5, 'GC 判定算法、分代假设、常见收集器对比'),
(4,  1, 0, 'G1 收集器',           4, 5, 'Region 布局、Mixed GC、停顿预测模型'),
(5,  1, 0, 'JVM 调优实战',        5, 3, '参数调优、GC 日志分析、常见 OOM 排查'),
(6,  2, 0, 'Java 内存模型',       4, 4, 'happens-before、可见性、指令重排'),
(7,  2, 0, 'synchronized 与锁',   3, 5, '锁升级、AQS、ReentrantLock 对比'),
(8,  2, 0, '线程池',              4, 5, '核心参数、执行流程、拒绝策略与调优'),
(9,  2, 0, '并发容器',            3, 3, 'ConcurrentHashMap、CopyOnWriteArrayList'),
(10, 3, 0, '索引与 B+ 树',        4, 5, 'B+ 树结构、聚簇索引、覆盖索引、索引失效'),
(11, 3, 0, '事务与 MVCC',         4, 5, '隔离级别、快照读、Read View 与 undo log'),
(12, 3, 0, '锁机制',              3, 3, '行锁、间隙锁、临键锁、死锁排查'),
(13, 4, 0, '数据结构与编码',      3, 3, 'SDS、跳表、ziplist/listpack、对象编码'),
(14, 4, 0, '持久化 RDB 与 AOF',   3, 4, 'fork 与 COW、AOF 重写、混合持久化'),
(15, 4, 0, '缓存三大问题',        4, 5, '穿透、击穿、雪崩的成因与解决方案'),
(16, 5, 0, 'CAP 与一致性',        3, 3, 'CAP 定理、BASE、共识协议初识'),
(17, 5, 0, '分布式锁',            4, 4, 'Redis/ZooKeeper/数据库实现的对比'),
(18, 5, 0, '消息队列可靠性',      4, 4, '不丢消息的三个环节与幂等消费');

INSERT INTO knowledge_point_relation (from_id, to_id, type) VALUES
(1, 3, 'PREREQUISITE'),
(3, 4, 'PREREQUISITE'),
(4, 5, 'PREREQUISITE'),
(6, 7, 'PREREQUISITE'),
(7, 8, 'PREREQUISITE'),
(10, 11, 'PREREQUISITE');

INSERT INTO knowledge_card (knowledge_point_id, title, content, source_ref) VALUES
(4, 'G1 收集器核心机制',
'## G1 核心要点\n\n1. **Region 化布局**：堆划分为约 2048 个等大 Region，Eden/Survivor/Old/Humongous 都是 Region 的逻辑角色\n2. **触发条件**：老年代占用达到 IHOP（InitiatingHeapOccupancyPercent，默认 45%）时启动并发标记周期\n3. **并发标记四阶段**：初始标记(STW) → 并发标记 → 最终标记(STW) → 筛选清理(STW)\n4. **Mixed GC**：并发标记完成后，回收全部年轻代 + 部分老年代 Region，按停顿预测模型挑选性价比最高的 Region，分多轮执行，直到老年代垃圾占比低于 G1HeapWastePercent\n5. **与 Full GC 的区别**：Full GC 是整堆串行回收（G1 中为兜底，退化为 Serial），停顿远大于 Mixed GC\n\n> 面试深挖点：IHOP 自适应调整、Humongous 对象的分配与回收、Write Barrier 与 SATB',
'https://docs.oracle.com/javase/25/gctuning/');
-- (第二条知识卡)
INSERT INTO knowledge_card (knowledge_point_id, title, content, source_ref) VALUES
(15, '缓存穿透 / 击穿 / 雪崩',
'## 三大问题的区分\n\n| 问题 | 场景 | 解法 |\n|---|---|---|\n| 穿透 | 查询**不存在**的数据，缓存永远不命中 | 布隆过滤器、缓存空值(短TTL) |\n| 击穿 | 某个**热点 key 过期**瞬间，大量请求打到 DB | 互斥锁重建、逻辑过期、热点不过期 |\n| 雪崩 | **大量 key 同时过期**或 Redis 宕机 | 过期时间加随机值、多级缓存、集群高可用 |\n\n记忆口诀：穿透查没有，击穿打一点，雪崩塌一片。',
'https://redis.io/docs/latest/');

INSERT INTO question (id, knowledge_point_id, type, difficulty, stem, reference_answer, scoring_rubric, source, status) VALUES
(1, 4, 'SHORT_ANSWER', 4,
'请说说 G1 收集器的 Mixed GC 是怎么工作的？它和 Full GC 有什么区别？',
'G1 将堆划分为多个等大 Region。当老年代占用达到 IHOP（默认45%）时启动并发标记周期（初始标记→并发标记→最终标记→筛选清理）。标记完成后进入 Mixed GC：回收整个年轻代 + 部分老年代 Region，依据停顿预测模型（MaxGCPauseMillis，默认200ms）挑选回收性价比最高的 Region，分多轮执行，直到老年代垃圾占比低于 G1HeapWastePercent。与 Full GC 的区别：Full GC 是整堆回收（G1 中是退化兜底，Serial 串行），STW 远大于 Mixed GC。',
'["提到Region化内存布局","Mixed GC回收范围=整个年轻代+部分老年代","触发条件:IHOP默认45%","并发标记四阶段","停顿预测模型与MaxGCPauseMillis","与Full GC的粒度和停顿差异","终止条件G1HeapWastePercent"]',
'HUMAN', 'APPROVED'),
(2, 8, 'SHORT_ANSWER', 4,
'线程池的核心参数有哪些？任务提交后的执行流程是怎样的？',
'核心参数 7 个：corePoolSize、maximumPoolSize、keepAliveTime、workQueue、threadFactory、handler、(unit)。执行流程：① 当前线程数 < corePoolSize 时直接创建核心线程执行；② 达到 core 后任务入队 workQueue；③ 队列满且线程数 < maximumPoolSize 时创建非核心线程执行；④ 队列满且线程数达 maximum 时触发拒绝策略 handler（AbortPolicy/CallerRunsPolicy/DiscardPolicy/DiscardOldestPolicy）。',
'["说出7个核心参数或至少core/max/queue/handler","执行顺序:核心线程→入队→扩展到max→拒绝","至少说出2种拒绝策略","能解释为什么先入队再扩线程"]',
'HUMAN', 'APPROVED'),
(3, 10, 'SHORT_ANSWER', 4,
'为什么 MySQL 选择 B+ 树作为索引结构，而不是 B 树、红黑树或 Hash？',
'对比维度：① B+ 树非叶节点不存数据，单页可存更多键，树更矮（3层可存约2000万行），磁盘 IO 次数更少；② 叶子节点有序链表，范围查询和排序极高效，而 Hash 不支持范围查询；③ 红黑树是二叉的，树高远大于 B+ 树，且不面向磁盘页设计；④ B 树非叶节点也存数据，扇出更小，且范围查询需中序回溯。',
'["树矮IO少:非叶节点不存数据扇出更大","叶子链表支持范围查询","Hash不支持范围/排序","红黑树树高二叉不适合磁盘页"]',
'HUMAN', 'APPROVED');

INSERT INTO knowledge_mastery (user_id, knowledge_point_id, mastery_score, level, practice_count, correct_rate, last_practiced_at) VALUES
(1, 1, 88, 4, 14, 0.93, DATE_SUB(NOW(), INTERVAL 3 DAY)),
(1, 2, 70, 3, 8,  0.75, DATE_SUB(NOW(), INTERVAL 2 DAY)),
(1, 3, 45, 2, 6,  0.50, DATE_SUB(NOW(), INTERVAL 1 DAY)),
(1, 4, 38, 2, 5,  0.40, DATE_SUB(NOW(), INTERVAL 1 DAY)),
(1, 6, 66, 3, 7,  0.71, DATE_SUB(NOW(), INTERVAL 4 DAY)),
(1, 8, 61, 3, 6,  0.67, DATE_SUB(NOW(), INTERVAL 2 DAY)),
(1, 9, 42, 2, 3,  0.33, DATE_SUB(NOW(), INTERVAL 5 DAY)),
(1, 10, 55, 3, 5, 0.60, DATE_SUB(NOW(), INTERVAL 1 DAY)),
(1, 11, 30, 1, 2, 0.50, DATE_SUB(NOW(), INTERVAL 6 DAY)),
(1, 14, 12, 1, 1, 0.00, DATE_SUB(NOW(), INTERVAL 7 DAY)),
(1, 15, 25, 1, 2, 0.50, DATE_SUB(NOW(), INTERVAL 3 DAY)),
(1, 16, 5,  0, 0, 0.00, NULL);

INSERT INTO wrong_question (user_id, question_id, knowledge_point_id, wrong_count, status, srs_stage, next_review_at, last_wrong_at) VALUES
(1, 3, 10, 3, 'UNRESOLVED', 2, NOW(), DATE_SUB(NOW(), INTERVAL 1 HOUR)),
(1, 2, 8, 1, 'UNRESOLVED', 0, DATE_ADD(NOW(), INTERVAL 1 DAY), DATE_SUB(NOW(), INTERVAL 3 DAY)),
(1, 1, 4, 2, 'UNRESOLVED', 1, NOW(), DATE_SUB(NOW(), INTERVAL 2 HOUR));
