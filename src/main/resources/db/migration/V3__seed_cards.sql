-- V3: 依据官方文档整理的知识卡片（补齐缺失知识点）

INSERT INTO knowledge_card (knowledge_point_id, title, content, source_ref) VALUES
(1, 'JVM 运行时数据区：五大区域与直接内存',
'## 线程私有与线程共享
- 线程私有：程序计数器（PC）、虚拟机栈、本地方法栈
- 线程共享：堆、方法区（JDK 8+ 由元空间 Metaspace 实现，使用本地内存）
- 直接内存不属于 JVM 运行时数据区，但受 -XX:MaxDirectMemorySize 限制

## 各区域职责
| 区域 | 作用 | 异常 |
|---|---|---|
| 程序计数器 | 记录当前线程执行字节码的位置；执行 native 方法时值未定义 | 无 OOM |
| 虚拟机栈 | 每个方法对应一个栈帧：局部变量表、操作数栈、动态链接、返回地址 | StackOverflowError / OOM |
| 本地方法栈 | 为 native 方法服务 | StackOverflowError / OOM |
| 堆 | 对象实例与数组，GC 主战场，分新生代与老年代 | OutOfMemoryError: Java heap space |
| 方法区 | 类元信息、运行时常量池、静态变量、方法字节码 | OutOfMemoryError: Metaspace |

## 易错点
1. 字符串常量池在 JDK 7 起移到堆中；JDK 8 用元空间取代永久代。
2. 栈帧随方法调用入栈、随返回或异常出栈；栈深度由 -Xss 控制。
3. 运行时常量池属于方法区，但字符串常量池在堆，二者不要混淆。
4. 元空间默认不设上限（受本地内存限制），生产环境建议用 -XX:MaxMetaspaceSize 兜底。
5. 排查 OOM 先分清是堆、元空间、直接内存还是 native 线程，再选工具。',
'https://docs.oracle.com/javase/specs/jvms/se21/html/jvms-2.html'),
(2, '类加载五阶段与双亲委派模型',
'## 生命周期
加载 → 链接（验证 → 准备 → 解析）→ 初始化 → 使用 → 卸载
- 加载：类加载器读取 class 字节码，在方法区生成类的运行时结构，并在堆中创建 Class 对象
- 验证：文件格式、元数据、字节码、符号引用验证
- 准备：为 static 变量分配内存并赋零值；static final 常量在准备阶段赋值
- 解析：符号引用替换为直接引用，可延迟到首次使用
- 初始化：执行 <clinit>()，即 static 变量赋值与 static 代码块

## 双亲委派
ClassLoader.loadClass 默认先委托父加载器，父加载器无法完成才自己加载。作用是保证核心类库唯一、避免被篡改。JDK 9+ 层次为 Bootstrap → Platform → Application。

## 打破双亲委派
1. 重写 loadClass()（而不是 findClass）
2. 使用线程上下文类加载器，典型如 JDBC 的 SPI
3. Tomcat、OSGi 等模块化容器，实现类隔离与热部署

## 易错点
- 同一个 class 文件被不同类加载器加载，会得到两个不同的 Class 对象，instanceof 不成立
- 初始化触发：new、访问非编译期常量静态字段、调用静态方法、反射、子类初始化、启动主类
- 被动引用不触发初始化：子类访问父类静态字段、定义数组、引用编译期常量
- Class.forName 默认初始化，ClassLoader.loadClass 默认不初始化',
'https://docs.oracle.com/en/java/javase/21/docs/api/java.base/java/lang/ClassLoader.html'),
(3, '分代回收、可达性分析与三色标记',
'## 判定对象存活
- 引用计数：实现简单，但无法处理循环引用，JVM 不采用
- 可达性分析：从 GC Roots 出发（栈帧局部变量、静态变量、常量、JNI 引用等），不可达即可回收

## 分代假设
弱分代假说：绝大多数对象朝生夕灭；强分代假说：熬过越多次 GC 的对象越难死亡。堆分新生代（Eden + 两个 Survivor）与老年代，分别触发 Minor GC 与 Major/Mixed GC。

## 回收算法对比
| 算法 | 优点 | 缺点 | 典型场景 |
|---|---|---|---|
| 标记-清除 | 实现简单 | 产生内存碎片 | CMS |
| 标记-复制 | 无碎片、效率高 | 浪费一半空间 | 新生代 |
| 标记-整理 | 无碎片 | 移动对象成本高 | 老年代 |

## 常见收集器
Serial、ParNew、Parallel Scavenge/Old、CMS、G1、ZGC、Shenandoah。JDK 9 起 G1 为默认收集器；ZGC 在 JDK 15 转正，JDK 21 支持分代 ZGC。

## 易错点
- finalize 最多执行一次且不保证及时，不应依赖它释放资源
- System.gc() 只是建议，可用 -XX:+DisableExplicitGC 屏蔽
- Minor GC 也可能触发 Full GC：晋升失败、担保失败、元空间不足等
- 三色标记的漏标问题靠增量更新（CMS）或 SATB（G1）解决',
'https://docs.oracle.com/en/java/javase/21/gctuning/introduction-garbage-collection-tuning.html'),
(5, 'JVM 调优目标、参数与 OOM 排查路径',
'## 先定目标
调优不是参数越多越好，先明确吞吐量、最大停顿时间、内存占用三者的取舍。服务端常用做法：-Xms 与 -Xmx 设为相同值、合理设置新生代比例、选择低停顿收集器（G1/ZGC）。

## 常用参数
- 堆：-Xms / -Xmx / -Xmn / -XX:NewRatio / -XX:SurvivorRatio
- 元空间：-XX:MetaspaceSize / -XX:MaxMetaspaceSize
- 栈：-Xss；直接内存：-XX:MaxDirectMemorySize
- GC：-XX:+UseG1GC、-XX:MaxGCPauseMillis、-XX:InitiatingHeapOccupancyPercent
- 日志（JDK 9+ 统一日志）：-Xlog:gc*,gc+heap=debug:file=gc.log:time,uptime

## GC 日志看什么
1. Young GC 频率与耗时
2. 每次回收后老年代占用是否持续上升，这是内存泄漏的重要信号
3. Full GC 次数与停顿
4. 晋升速率与 Humongous 对象分配

## OOM 排查
| 报错 | 方向 |
|---|---|
| Java heap space | 堆不足或对象泄漏，先 dump 再分析 |
| GC overhead limit exceeded | 存活对象几乎占满堆 |
| Metaspace | 类加载过多或类加载器泄漏 |
| Direct buffer memory | NIO 直接内存未释放 |
| unable to create new native thread | 线程数超限或栈过大 |
工具链：jps → jstat -gcutil → jmap -dump → MAT/JProfiler；线上可用 Arthas、async-profiler。

## 易错点
- 只加 -Xmx 不加 -Xms 会导致堆反复伸缩
- 频繁 Full GC 不一定是堆太小，也可能是 Metaspace 或显式 System.gc()
- 调大堆可能让单次 Full GC 更久，必须结合停顿目标评估',
'https://docs.oracle.com/en/java/javase/21/troubleshoot/troubleshooting-memory-leaks.html'),
(6, 'happens-before 规则与 volatile 语义',
'## 三个核心问题
原子性、可见性、有序性。JMM 通过 happens-before 定义跨线程操作的可见性与顺序，它是规范层面的约束，不等同于硬件内存屏障。

## happens-before 规则（JLS 17.4.5）
1. 程序顺序：同一线程内，前面的操作 hb 后面的操作
2. 监视器锁：对同一把锁的 unlock hb 后续的 lock
3. volatile：对 volatile 变量的写 hb 后续的读
4. 线程启动：Thread.start() hb 新线程中的任何操作
5. 线程终止：线程中的所有操作 hb 其他线程检测到该线程终止（join 返回）
6. 中断：对线程 interrupt() hb 被中断线程检测到中断
7. 终结器：对象构造完成 hb finalizer 开始
8. 传递性：A hb B，B hb C，则 A hb C

## volatile
- 保证可见性与有序性，不保证复合操作原子性，i++ 仍然不安全
- 写操作前插入 StoreStore，写后插入 StoreLoad；读操作后插入 LoadLoad/LoadStore（HotSpot 实现）
- 典型用法：状态标志、双重检查锁单例的实例字段

## 易错点
- happens-before 不是时间上先发生，而是可见性与顺序保证
- synchronized 释放锁会把写回主内存，获取锁会使本地副本失效
- final 字段有特殊的初始化安全保证，构造器结束前引用不应逸出
- 未同步的 64 位 long/double 读写可能被拆分为两次 32 位操作，不是原子的',
'https://docs.oracle.com/javase/specs/jls/se21/html/jls-17.html'),
(7, 'synchronized 原理、锁升级与 ReentrantLock 对比',
'## 语义
每个对象关联一个 monitor（内置锁）。synchronized 提供互斥与可见性：释放锁 hb 后续获取同一把锁。实例方法锁住 this，静态方法锁住 Class 对象，代码块锁住括号内对象。

## 可重入
同一线程可重复获取已持有的锁，依靠 monitor 的持有者与重入计数，避免自死锁。

## HotSpot 锁升级（实现层面）
无锁 → 偏向锁 → 轻量级锁 → 重量级锁
- 偏向锁：无竞争时把 Mark Word 偏向首个线程；JDK 15 起默认禁用（JEP 374）
- 轻量级锁：CAS 将 Mark Word 指向栈上的 Lock Record，失败则自旋
- 重量级锁：竞争激烈时进入 ObjectMonitor 队列，涉及用户态与内核态切换

## 与 ReentrantLock 对比
| 维度 | synchronized | ReentrantLock |
|---|---|---|
| 释放 | 自动，异常也会释放 | 必须 finally unlock |
| 公平性 | 非公平 | 可选公平或非公平 |
| 中断 | 不可中断 | lockInterruptibly |
| 超时 | 不支持 | tryLock(timeout) |
| 条件队列 | 单个 wait/notify | 多个 Condition |
| 实现 | JVM monitor | AQS + CAS |

## 易错点
- 锁对象不要用 String 常量、基本类型包装类缓存对象，容易被其他代码共享
- wait 会释放锁，sleep 不会；wait 必须在 synchronized 内调用
- 锁升级通常不可逆，重量级锁不会退回轻量级
- 死锁四条件：互斥、占有且等待、不可抢占、循环等待',
'https://docs.oracle.com/javase/tutorial/essential/concurrency/locksync.html'),
(8, 'ThreadPoolExecutor 执行流程与拒绝策略',
'## 七个核心参数
corePoolSize、maximumPoolSize、keepAliveTime、unit、workQueue、threadFactory、handler。

## 提交流程（execute）
1. 运行线程数小于 corePoolSize：新建核心线程执行，即使存在空闲线程
2. 否则尝试把任务放入 workQueue
3. 入队失败且线程数小于 maximumPoolSize：新建非核心线程
4. 仍失败：交给 RejectedExecutionHandler

## 队列选择
- SynchronousQueue：直接交接，适合高并发短任务，通常需要较大的 maximumPoolSize
- LinkedBlockingQueue 无界队列：线程数不会超过 core，maximumPoolSize 失效，有堆积 OOM 风险
- ArrayBlockingQueue 有界队列：容量可控，需要配合合理的拒绝策略

## 四种拒绝策略
AbortPolicy（默认，抛 RejectedExecutionException）、CallerRunsPolicy（调用线程执行，形成反压）、DiscardPolicy（静默丢弃）、DiscardOldestPolicy（丢弃队头最旧任务后重试）。

## 易错点
- Executors.newFixedThreadPool 使用无界队列，可能 OOM；newCachedThreadPool 最大线程数为 Integer.MAX_VALUE
- 核心线程默认不会超时回收，除非 allowCoreThreadTimeOut(true)
- 状态流转：RUNNING、SHUTDOWN、STOP、TIDYING、TERMINATED；shutdown 不接新任务但执行完队列，shutdownNow 中断线程并返回未执行任务
- 建议自定义 ThreadFactory 设置有意义的线程名，便于排查问题',
'https://docs.oracle.com/en/java/javase/21/docs/api/java.base/java/util/concurrent/ThreadPoolExecutor.html'),
(9, 'ConcurrentHashMap 与写时复制容器取舍',
'## ConcurrentHashMap 关键设计（JDK 8+）
- 数组 + 链表 + 红黑树；链表长度达到 8 且容量不小于 64 时树化，退化阈值为 6
- put 时空桶用 CAS 插入，非空桶对桶头节点 synchronized，锁粒度是单个桶
- get 基本无锁，依赖 volatile 读
- size 通过 baseCount 与 CounterCell 分散计数，结果是弱一致的
- 扩容支持多线程协助迁移（helpTransfer）
- 不允许 null 键和 null 值，避免 get 返回 null 的歧义

## CopyOnWriteArrayList
写时复制：写操作加锁并复制新数组，读操作无锁读旧数组，适合读多写极少、数据量小的场景，如监听器列表。迭代器是快照，不会抛 ConcurrentModificationException。

## 其他容器
| 容器 | 特点 |
|---|---|
| ConcurrentLinkedQueue | 无界、CAS、非阻塞 |
| ArrayBlockingQueue/LinkedBlockingQueue | 支持阻塞的生产消费 |
| ConcurrentSkipListMap | 有序、跳表、O(log n) |
| Collections.synchronizedMap | 全表锁，性能差 |

## 易错点
- CHM 的 size/isEmpty 是估计值，不能用于强一致判断
- 复合操作要用 computeIfAbsent / merge / putIfAbsent，不能先 get 再 put
- CHM 迭代器弱一致，遍历时可能看到新值，也可能看不到
- COW 写操作开销大，频繁写会频繁复制数组',
'https://docs.oracle.com/en/java/javase/21/docs/api/java.base/java/util/concurrent/ConcurrentHashMap.html'),
(10, 'InnoDB 聚簇索引、二级索引与 B+ 树',
'## 为什么是 B+ 树
- 非叶节点只存键，扇出大、树矮，3 到 4 层即可支撑千万级数据，减少磁盘 IO
- 叶子节点按键有序并用链表连接，范围查询与排序高效
- 相比 B 树，非叶节点不存数据，单页能容纳更多键；相比 Hash，支持范围与排序
- 红黑树是二叉结构，树高远大于 B+ 树，不适合磁盘页访问

## 聚簇索引
InnoDB 表数据就存放在聚簇索引的叶子节点。有主键则主键为聚簇索引；无主键选第一个全 NOT NULL 的唯一索引；都没有则生成隐藏的 GEN_CLUST_INDEX（6 字节 row ID）。因此推荐自增主键，避免随机插入导致页分裂。

## 二级索引与回表
二级索引叶子存索引列与主键值，查询非索引列需要按主键回表。主键越长，二级索引越大，所以主键要尽量短。

## 覆盖索引与最左前缀
- 覆盖索引：查询列全在索引中，无需回表，Explain 出现 Using index
- 联合索引遵循最左前缀；范围查询之后的列无法继续用于索引定位
- 索引失效常见原因：对列使用函数或运算、隐式类型转换、前导模糊 LIKE、OR 两侧未都建索引、优化器估算全表更快

## 易错点
- 索引不是越多越好：占空间、拖慢写入、增加优化器成本
- 区分度低的列单独建索引意义不大
- 页默认 16KB（innodb_page_size），这是估算树高的关键
- 自增主键可减少页分裂与随机 IO，但要考虑分库分表后的全局唯一改造
- 联合索引的列顺序要按区分度与查询频率设计，而不是机械照搬最左前缀',
'https://dev.mysql.com/doc/refman/8.4/en/innodb-index-types.html'),
(11, 'MVCC、Read View 与隔离级别',
'## 隔离级别
| 级别 | 脏读 | 不可重复读 | 幻读 |
|---|---|---|---|
| READ UNCOMMITTED | 可能 | 可能 | 可能 |
| READ COMMITTED | 否 | 可能 | 可能 |
| REPEATABLE READ | 否 | 否 | InnoDB 用间隙锁基本避免 |
| SERIALIZABLE | 否 | 否 | 否 |

MySQL 默认隔离级别是 REPEATABLE READ。

## MVCC 实现
- 行内隐藏字段：DB_TRX_ID（6 字节，最后修改事务 ID）、DB_ROLL_PTR（7 字节，指向 undo log）、DB_ROW_ID（6 字节）
- undo log 保存旧版本，回滚指针把版本串成链
- Read View 包含 m_ids（活跃事务集合）、min_trx_id、max_trx_id、creator_trx_id
- 可见性判断：trx_id 小于 min_trx_id 可见；大于等于 max_trx_id 不可见；在 m_ids 中不可见；否则可见；不可见则沿版本链回溯

## RC 与 RR 的差别
- RC：每次快照读都生成新的 Read View，能看到其他事务已提交的最新数据
- RR：事务第一次快照读时生成 Read View 并复用，从而实现可重复读

## 当前读
SELECT ... FOR UPDATE / FOR SHARE、UPDATE、DELETE、INSERT 走当前读，读取最新版本并加锁，不是快照读。

## 易错点
- MVCC 主要解决快照读的读写冲突，写写冲突仍靠锁
- 长事务导致 undo log 无法 purge，版本链膨胀
- RR 下快照读不能完全避免幻读，当前读靠 Next-Key Lock 防幻读
- 二级索引记录不含隐藏事务字段，需要回表判断可见性',
'https://dev.mysql.com/doc/refman/8.4/en/innodb-consistent-read.html'),
(12, 'InnoDB 行锁、间隙锁与临键锁',
'## 锁类型
- 共享锁 S 与排他锁 X：S 与 S 兼容，其余互斥
- 意向锁 IS/IX：表级标记，表示事务准备在行上加 S/X 锁，用于快速判断表锁兼容性
- 记录锁 Record Lock：锁住索引记录本身
- 间隙锁 Gap Lock：锁住索引记录之间的间隙，阻止插入
- 临键锁 Next-Key Lock：记录锁加前面的间隙锁，左开右闭区间
- 插入意向锁：插入前设置，表示插入意图，多个插入意向锁在相同间隙可以共存

## 加锁规则（RR）
- 唯一索引等值命中：退化为记录锁
- 非唯一索引等值：Next-Key Lock 加间隙锁
- 范围查询：扫描到的索引记录加 Next-Key Lock
- 无索引或索引失效：全表扫描，锁住所有记录及间隙，近似表锁

## 死锁
死锁四条件：互斥、占有且等待、不可抢占、循环等待。InnoDB 有死锁检测（wait-for graph），检测到后回滚代价较小的事务。
排查：SHOW ENGINE INNODB STATUS 查看 LATEST DETECTED DEADLOCK；开启 innodb_print_all_deadlocks 记录全部死锁；通过 information_schema.INNODB_TRX 与 performance_schema.data_locks 查看事务与锁。

## 易错点
- 间隙锁只在 REPEATABLE READ 及以上生效，READ COMMITTED 基本不加间隙锁
- 间隙锁之间不互斥，它的目的是阻止插入
- 行锁锁的是索引记录，不是数据行；对非索引列更新会退化为全表扫描加锁
- 避免死锁：固定加锁顺序、缩短事务、合理建索引、必要时降低隔离级别',
'https://dev.mysql.com/doc/refman/8.4/en/innodb-locking.html'),
(13, 'Redis 五大数据结构与底层编码',
'## 五大基础类型
String、List、Set、Hash、ZSet（Sorted Set），另有 Bitmap、HyperLogLog、GEO、Stream 等扩展类型。

## 底层编码（OBJECT ENCODING 可查）
| 类型 | 小数据量编码 | 大数据量编码 |
|---|---|---|
| String | int / embstr（不超过 44 字节） | raw |
| List | listpack（Redis 7+，之前是 ziplist） | quicklist |
| Set | intset（全整数）/ listpack（7.2+） | hashtable |
| Hash | listpack（7+，之前是 ziplist） | hashtable |
| ZSet | listpack（7+，之前是 ziplist） | skiplist |

## 关键结构
- SDS：带长度与预分配，O(1) 取长度，二进制安全
- 渐进式 rehash：dictht 双表，rehashidx 记录进度，避免一次性阻塞
- 跳表：多层索引，平均 O(log n)，支持范围查询；ZSet 大数据量使用跳表加字典
- quicklist：由 listpack 组成的双向链表，兼顾内存与操作效率
- listpack：紧凑连续内存，替代 ziplist，解决级联更新问题

## 易错点
- 编码会自动转换且通常不可逆，超过阈值（如 hash-max-listpack-entries）转为 hashtable
- 单 key 过大是 Redis 大 key 问题的主要来源，遍历与删除可能阻塞
- HyperLogLog 有约 0.81% 的标准误差，且不能取出元素
- Stream 底层是基数树加 listpack，支持消费组与消息回溯',
'https://redis.io/docs/latest/commands/object-encoding/'),
(14, 'RDB、AOF 与混合持久化的取舍',
'## RDB
- 定时快照，单文件紧凑，适合备份与灾备，恢复速度快
- BGSAVE 通过 fork 子进程写临时文件，完成后替换旧文件，利用 copy-on-write
- 缺点：快照间隔内宕机会丢数据；数据量大时 fork 可能造成毫秒到秒级停顿；频繁 fork 开销高

## AOF
- 记录每条写命令，重启时重放；appendfsync 有三档：
  - always：每条都 fsync，最安全也最慢
  - everysec：默认值，最多丢失约 1 秒数据
  - no：交给操作系统，Linux 通常约 30 秒才刷盘，最不安全
- AOF 重写（BGREWRITEAOF）用最小命令集重建数据集；Redis 7 起为 multi-part AOF：base 文件、增量文件加 manifest
- 缺点：文件通常比 RDB 大，重放可能较慢

## 混合与选择
- Redis 4+ 支持 aof-use-rdb-preamble：AOF 重写时前半部分写 RDB 格式，后半部分追加增量命令，兼顾恢复速度与数据安全
- 只做缓存可以关闭持久化；能容忍分钟级丢失可用 RDB；要求更高用 AOF everysec 或 RDB 加 AOF
- 主从加哨兵或集群解决可用性，持久化解决重启后的数据恢复，两者不能互相替代

## 易错点
- fork 的 COW 在写入多时会产生大量页复制，内存可能接近翻倍
- AOF everysec 仍可能丢 1 秒数据，不是绝对不丢
- AOF 文件损坏可用 redis-check-aof 修复
- RDB 快照期间的数据不会丢，但快照点之后、下次快照之前的数据可能丢',
'https://redis.io/docs/latest/operate/oss_and_stack/management/persistence/'),
(16, 'CAP 不是三选二，一致性模型要具体谈',
'## CAP 的准确表述
C 指线性一致性，A 指每个非故障节点都能返回非错误响应，P 指网络分区时系统仍能继续工作。网络分区客观存在，因此真正要在 C 与 A 之间取舍；只有在没有分区的单机语境下谈 CA 才有意义。

## 常见误解
- 不是静态的三选二标签：同一系统在不同操作、不同分区场景下的取舍可能不同
- 多数系统既不是纯 CP 也不是纯 AP，用 CAP 标签描述数据库过于粗糙
- 分区期间选择 C 意味着部分请求等待或失败；选择 A 意味着可能返回旧数据

## 更实用的概念
- ACID：原子性、一致性、隔离性、持久性
- BASE：基本可用、软状态、最终一致，它不是 CAP 的对立面，而是工程取舍
- 一致性模型谱系：线性一致、顺序一致、因果一致、最终一致
- PACELC：分区时在 C 与 A 间取舍，否则在延迟 L 与一致性 C 间取舍

## 共识与复制
- Raft/Paxos 用于多副本达成一致，多数派提交，可容忍少数节点故障
- 主从异步复制可能丢数据；半同步在可用性与一致性之间折中
- 2PC 保证原子提交但有阻塞与协调者单点问题；TCC/Saga 用业务补偿换取可用性

## 面试深挖
- 线性一致不等于严格串行化：前者关注单对象读写的实时性，后者关注多对象事务等价于串行执行
- 网络分区时的可用，指非故障节点对每个请求都返回非错误响应，CAP 并不规定响应时间上限
- 不要把最终一致当成不处理的借口，要定义收敛时间与冲突解决策略',
'https://martin.kleppmann.com/2015/05/11/please-stop-calling-databases-cp-or-ap.html'),
(17, '分布式锁的正确性：租约、fencing token 与 Redlock 争议',
'## 三个基本要求
互斥、不死锁（依靠过期或租约）、可识别持有者。进一步还要考虑自动续期、误删他人锁、时钟漂移与 GC 停顿。

## Redis 实现
- 加锁：SET key value NX PX ttl，value 使用唯一标识（如 UUID 加线程 ID），必须原子
- 解锁：用 Lua 脚本先比较 value 再 DEL，避免删掉别人的锁
- 续期：看门狗定时延长 TTL，例如 Redisson
- 单点 Redis：主从异步复制下主节点宕机可能丢锁，导致两个客户端同时持锁

## Redlock 与争议
Redlock 向 N 个独立 Redis 节点加锁，超过半数成功且总耗时小于 TTL 才算成功。Martin Kleppmann 指出：它依赖时钟与租约，在 GC 或网络延迟下无法保证互斥；没有 fencing token 时，持锁者停滞后仍可能写共享资源。反方认为工程上足够，但争议并未消除。

## 更稳妥的方案
- 用 ZooKeeper/etcd 的临时顺序节点或租约，依赖其共识与会话机制
- 对共享资源写入加 fencing token（单调递增），存储端拒绝旧 token 的写
- 锁只用于提升效率时可接受偶尔失效；用于正确性时必须配 fencing

## 易错点
- 不要用 SETNX 加 EXPIRE 两条命令，不是原子的
- 业务执行时间超过 TTL 会导致锁提前释放
- 主从切换、时钟回拨、长时间 STW 都可能破坏互斥
- 分布式锁不能替代幂等与唯一约束等最终防线',
'https://martin.kleppmann.com/2016/02/08/how-to-do-distributed-locking.html'),
(18, '消息不丢的三个环节与幂等消费',
'## 可靠性链路
生产者、Broker、消费者三个环节都可能丢消息或重复投递，需要逐段设防。

## 生产端
- 发送确认：RabbitMQ 使用 publisher confirm；Kafka 使用 acks=all；RocketMQ 用同步发送并检查发送结果
- 失败重试，配合本地消息表或事务消息，保证业务与消息发送的最终一致
- Kafka 开启 enable.idempotence=true，可避免生产者重试造成的重复

## Broker 端
- 持久化：RabbitMQ 使用 durable 队列与 persistent 消息；Kafka 设置 replication.factor 不小于 3、min.insync.replicas 不小于 2；RocketMQ 按可靠性选择同步刷盘或异步刷盘
- 高可用：Quorum Queue、ISR 机制，避免单点故障
- 死信队列与重试队列承接无法消费的消息

## 消费端
- 手动 ACK：处理成功后再确认；RabbitMQ 用 basic.ack，Kafka 关闭自动提交 offset
- 幂等：业务唯一 ID 加去重表或 Redis SETNX，也可用状态机、乐观锁、数据库唯一索引
- 至少一次投递是常态，不要假设 exactly-once
- 消费失败进入重试，超过次数进入死信队列并告警

## 顺序与积压
- 顺序消息要求同一分区或同一队列内单线程消费
- 积压时优先扩容消费者，但 Kafka 并发数不能超过分区数
- 监控消费延迟、堆积量、重试率与死信量

## 易错点
- 先 ACK 后处理会丢消息；处理成功但 ACK 失败会导致重复
- 自动 ACK 不等于可靠，进程崩溃就会丢消息
- 消息重复不可怕，消费不幂等才可怕',
'https://www.rabbitmq.com/docs/reliability');
