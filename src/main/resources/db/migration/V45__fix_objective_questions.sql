-- 修复题库客观题中已确认的事实错误、答案歧义及评分项错位。
-- 每题同步更新题干、选项、题型、参考答案和逐项评分说明，并失效旧详解。
-- 以下题目仍需业务上下文，本迁移不更新，仅保留复核边界：
-- 1860：主从多线程模型未指定具体实现，请求接收与任务分派职责需结合实际模型确认。
-- 3491：错误码粒度属于团队接口设计约束，不能在缺少规范时判定所有错误均应唯一编码。
-- 3965：网络分区下的一致性、可用性及最终一致策略取决于系统架构，不能脱离 CAP 取舍判定。

UPDATE question
SET type = 'TRUE_FALSE',
    stem = '在 HotSpot JVM 中，所有 Java 对象都必然在堆中实际分配内存。',
    options = '[{"key":"A","text":"正确"},{"key":"B","text":"错误"}]',
    reference_answer = 'B',
    scoring_rubric = '["A：错误。在 HotSpot 的实际执行中，JIT 的逃逸分析和标量替换等优化可能消除某些对象的实际堆分配。","B：正确。Java 对象通常分配在堆中，但题干讨论 HotSpot 的实际内存分配，不能把常见情况理解为所有对象在任何优化下都必然发生堆分配。"]',
    explain_detail = NULL
WHERE id = 1593 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'TRUE_FALSE',
    stem = '在 Python 中，只要对象的引用计数变为 0，该对象就一定会被立即回收。',
    options = '[{"key":"A","text":"正确"},{"key":"B","text":"错误"}]',
    reference_answer = 'B',
    scoring_rubric = '["A：错误。并非所有 Python 实现都采用引用计数；即使在 CPython 中，析构期间对象复活等边界情况也会影响立即释放。","B：正确。CPython 通常在引用计数归零时立即执行回收，但题干的绝对表述忽略了解释器实现差异和析构边界情况。"]',
    explain_detail = NULL
WHERE id = 1603 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '关于同一进程内多个线程的资源，以下哪项正确？',
    options = '[{"key":"A","text":"线程共享进程地址空间，但各自拥有独立的栈和寄存器上下文"},{"key":"B","text":"每个线程都拥有独立的进程地址空间"},{"key":"C","text":"同一进程内所有线程共享同一个栈"},{"key":"D","text":"同一进程内的线程不能共享全局变量"}]',
    reference_answer = 'A',
    scoring_rubric = '["A：正确。同一进程的线程共享地址空间，同时各自保存栈、程序计数器和寄存器等执行上下文。","B：错误。独立进程地址空间是进程间的典型隔离方式，同一进程内的线程共享地址空间。","C：错误。每个线程需要自己的栈来保存局部变量和调用帧。","D：错误。线程共享进程地址空间，因此可以访问同一进程的全局变量，但需处理同步问题。"]',
    explain_detail = NULL
WHERE id = 1670 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '在 Java 类文件结构中，以下哪项属于常量池可保存的内容？',
    options = '[{"key":"A","text":"字段表的完整结构"},{"key":"B","text":"方法表的完整结构"},{"key":"C","text":"字符串字面量以及类、字段和方法的符号引用"},{"key":"D","text":"运行时对象的堆内存地址"}]',
    reference_answer = 'C',
    scoring_rubric = '["A：错误。字段表是类文件中独立于常量池的结构，不过字段名称和描述符可引用常量池。","B：错误。方法表不是常量池项，不过方法名称、描述符及符号引用会使用常量池。","C：正确。常量池保存字面量和符号引用，字符串字面量通过相应常量项及 UTF-8 信息表示。","D：错误。类文件是静态结构，不保存运行时对象的具体堆地址。"]',
    explain_detail = NULL
WHERE id = 1702 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '关于单次 CAS 比较并交换操作，以下哪项正确？',
    options = '[{"key":"A","text":"CAS 能自动保证由多个步骤组成的整个业务操作具有原子性"},{"key":"B","text":"CAS 的比较与交换由硬件或运行时保证为不可分割的原子操作"},{"key":"C","text":"CAS 每次调用都必定成功"},{"key":"D","text":"使用 CAS 后就不需要处理 ABA 问题"}]',
    reference_answer = 'B',
    scoring_rubric = '["A：错误。单次 CAS 只保护一次比较并交换，多步骤业务仍需额外同步或设计。","B：正确。CAS 的核心是原子地比较当前值与预期值，并在相等时写入新值。","C：错误。当前值不等于预期值时 CAS 会失败，调用方通常需要重试或采取其他处理。","D：错误。ABA 是 CAS 的经典问题，必要时需使用版本号或带标记的引用等方案。"]',
    explain_detail = NULL
WHERE id = 1716 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'TRUE_FALSE',
    stem = 'Spring AOP 中，代理对象可以访问并增强目标对象的所有方法。',
    options = '[{"key":"A","text":"正确"},{"key":"B","text":"错误"}]',
    reference_answer = 'B',
    scoring_rubric = '["A：错误。JDK 动态代理受接口方法范围限制，CGLIB 也不能覆写 final 方法；私有方法和自调用等场景还存在额外限制。","B：正确。代理能否公开或增强方法取决于代理方式、方法可见性及是否可覆写，不能覆盖目标对象的所有方法。"]',
    explain_detail = NULL
WHERE id = 1748 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'TRUE_FALSE',
    stem = '归并排序的额外空间复杂度在所有实现中都必然是 O(n)。',
    options = '[{"key":"A","text":"正确"},{"key":"B","text":"错误"}]',
    reference_answer = 'B',
    scoring_rubric = '["A：错误。O(n) 是常见数组归并实现的典型辅助空间开销，但并非所有实现都无法降低该开销。","B：正确。原地、迭代或针对链表的实现可采用不同的空间策略，因此不能把 O(n) 说成所有实现的必然结果。"]',
    explain_detail = NULL
WHERE id = 1806 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '在 Git 中，哪个命令会同时列出本地分支、远程跟踪分支，并显示各分支最新提交等详细信息？',
    options = '[{"key":"A","text":"git branch -avv"},{"key":"B","text":"git branch -v"},{"key":"C","text":"git branch -a"},{"key":"D","text":"git branch -r"}]',
    reference_answer = 'A',
    scoring_rubric = '["A：正确。-a 列出本地和远程跟踪分支，重复的 -v 会显示最新提交、上游及 ahead/behind 等可用信息。","B：错误。-v 显示本地分支的详细信息，但不会列出远程跟踪分支。","C：错误。-a 能列出本地和远程跟踪分支，但单独使用时不显示题目要求的详细提交信息。","D：错误。-r 只列出远程跟踪分支。"]',
    explain_detail = NULL
WHERE id = 1837 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '高并发秒杀中，为避免长期持有数据库行锁，最常用的库存原子扣减方式是什么？',
    options = '[{"key":"A","text":"执行带库存充足条件的 UPDATE，并依据受影响行数判断扣减是否成功"},{"key":"B","text":"先用 SELECT ... FOR UPDATE 锁住库存行，再长时间持有事务完成全部业务"},{"key":"C","text":"只使用应用层分布式锁，不执行数据库库存更新"},{"key":"D","text":"不加任何库存条件，直接并发执行库存减一"}]',
    reference_answer = 'A',
    scoring_rubric = '["A：正确。条件 UPDATE 将库存判断和扣减放在同一条原子语句中，可避免超卖并缩短锁持有时间。","B：错误。悲观行锁可以串行化扣减，但长时间持有事务会放大阻塞，不符合题干约束。","C：错误。分布式锁不是数据库原子扣减方式，且不更新库存无法完成题目要求。","D：错误。缺少库存条件会产生负库存和超卖风险。"]',
    explain_detail = NULL
WHERE id = 1889 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'TRUE_FALSE',
    stem = '在 ClickHouse 中，所有数据类型都可以在查询时无损地动态相互转换。',
    options = '[{"key":"A","text":"正确"},{"key":"B","text":"错误"}]',
    reference_answer = 'B',
    scoring_rubric = '["A：错误。ClickHouse 提供 CAST 和多种类型转换函数，但并非任意类型之间都能转换，更不保证转换无损。","B：正确。查询时可以显式转换许多类型，但不兼容的值或类型可能报错，精度和范围也可能影响结果。"]',
    explain_detail = NULL
WHERE id = 1936 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'TRUE_FALSE',
    stem = 'Spring IoC 容器启动时，所有配置的 Bean 都会立即被实例化。',
    options = '[{"key":"A","text":"正确"},{"key":"B","text":"错误"}]',
    reference_answer = 'B',
    scoring_rubric = '["A：错误。默认的非懒加载单例通常在容器启动时预先实例化，但 @Lazy Bean、原型 Bean 等并不遵循同一时机。","B：正确。Bean 的实例化时机取决于作用域和懒加载配置，不能认为所有 Bean 都在启动时创建。"]',
    explain_detail = NULL
WHERE id = 1992 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'TRUE_FALSE',
    stem = '使用 Mock 对象就可以完整、无差别地模拟任何外部依赖的真实行为。',
    options = '[{"key":"A","text":"正确"},{"key":"B","text":"错误"}]',
    reference_answer = 'B',
    scoring_rubric = '["A：错误。Mock 按预设返回行为，难以完整复现网络、事务、并发、故障及第三方系统内部状态。","B：正确。Mock 适合隔离依赖和控制测试条件，但仍需集成测试或契约测试验证真实交互。"]',
    explain_detail = NULL
WHERE id = 2048 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '在支持词频与位置信息的倒排索引中，某个词项的倒排列表通常包含什么？',
    options = '[{"key":"A","text":"包含该词项的文档 ID，以及可选的词频和位置等 posting 信息"},{"key":"B","text":"仅包含所有文档的完整正文"},{"key":"C","text":"仅包含文档创建时间"},{"key":"D","text":"每个文档到其全部词项的正向列表"}]',
    reference_answer = 'A',
    scoring_rubric = '["A：正确。倒排列表以词项为入口记录命中文档，posting 至少含文档 ID，还可包含词频、位置等信息。","B：错误。完整正文不是倒排列表的必要内容。","C：错误。创建时间与倒排列表的核心结构无关。","D：错误。文档到词项的映射描述的是正向索引方向，而不是词项到文档的倒排索引。"]',
    explain_detail = NULL
WHERE id = 2061 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '为减少线程在 CPU 核心间迁移造成的缓存失效，以下哪项措施最直接？',
    options = '[{"key":"A","text":"设置 CPU 亲和性，将线程绑定到指定核心或核心集合"},{"key":"B","text":"让线程在所有核心之间频繁迁移"},{"key":"C","text":"只增加进程地址空间"},{"key":"D","text":"禁用 CPU 缓存"}]',
    reference_answer = 'A',
    scoring_rubric = '["A：正确。CPU 亲和性限制可运行核心，能够减少迁移并提高缓存局部性，但也需避免负载不均。","B：错误。频繁迁移会增加缓存失效和调度开销，与目标相反。","C：错误。增加地址空间不能控制线程在哪个 CPU 核心运行。","D：错误。禁用缓存通常会显著降低性能，也不是设置亲和性的替代方案。"]',
    explain_detail = NULL
WHERE id = 2081 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '在 Flink 等流处理系统中，Checkpoint 的核心机制是什么？',
    options = '[{"key":"A","text":"定期对分布式状态生成一致快照并持久化，故障后从成功快照恢复"},{"key":"B","text":"记录进程中每个变量在每一时刻的值"},{"key":"C","text":"仅用于减少内存占用"},{"key":"D","text":"仅用于实现线程互斥"}]',
    reference_answer = 'A',
    scoring_rubric = '["A：正确。Checkpoint 通过一致的分布式状态快照支持故障恢复，并结合数据源位点恢复处理进度。","B：错误。Checkpoint 不是逐变量、逐时刻的记录机制。","C：错误。持久化快照可能增加存储和 I/O 开销，其核心目标是容错而非减少内存。","D：错误。Checkpoint 与线程互斥属于不同机制。"]',
    explain_detail = NULL
WHERE id = 2109 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '在 Spring Boot 3.x 中，自动配置类默认在哪个文件中按全限定类名列出？',
    options = '[{"key":"A","text":"META-INF/spring.factories"},{"key":"B","text":"application.properties"},{"key":"C","text":"application.yml"},{"key":"D","text":"META-INF/spring/org.springframework.boot.autoconfigure.AutoConfiguration.imports"}]',
    reference_answer = 'D',
    scoring_rubric = '["A：错误。spring.factories 是旧版 Spring Boot 注册自动配置的方式，不是 Boot 3.x 自动配置类的默认清单文件。","B：错误。application.properties 用于外部化配置，不是自动配置类清单。","C：错误。application.yml 用于外部化配置，不是自动配置类清单。","D：正确。Spring Boot 3.x 使用 AutoConfiguration.imports 文件逐行列出自动配置类。"]',
    explain_detail = NULL
WHERE id = 2302 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'TRUE_FALSE',
    stem = '死锁一定发生在多线程环境中。',
    options = '[{"key":"A","text":"正确"},{"key":"B","text":"错误"}]',
    reference_answer = 'B',
    scoring_rubric = '["A：错误。单线程重复获取不可重入锁可能形成自死锁，多进程或分布式参与者之间也可能循环等待。","B：正确。多线程是常见死锁场景，但死锁的本质是等待条件与资源依赖，并不以多线程为必要条件。"]',
    explain_detail = NULL
WHERE id = 2480 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '在限流算法中，哪种算法通过预先积累令牌，可按桶容量自然支持短时突发流量？',
    options = '[{"key":"A","text":"固定窗口算法"},{"key":"B","text":"滑动窗口算法"},{"key":"C","text":"漏桶算法"},{"key":"D","text":"令牌桶算法"}]',
    reference_answer = 'D',
    scoring_rubric = '["A：错误。固定窗口按周期计数，窗口边界可能放大流量，但不具备令牌积累机制。","B：错误。滑动窗口改善窗口边界问题，其核心仍是统计请求数量而非积累可消费令牌。","C：错误。漏桶通常以固定速率处理请求，主要作用是平滑输出。","D：正确。令牌桶在低负载时可积累令牌，突发请求可在桶容量范围内快速消费令牌。"]',
    explain_detail = NULL
WHERE id = 2557 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '在多级反馈队列调度中，以下哪项是通过老化机制提升等待进程优先级的直接做法？',
    options = '[{"key":"A","text":"等待超过阈值后，将进程从低优先级队列移到高优先级队列"},{"key":"B","text":"将进程从高优先级队列移到低优先级队列"},{"key":"C","text":"进程用完时间片后立即降低其优先级"},{"key":"D","text":"进程每次获得 CPU 后都直接降到最低优先级"}]',
    reference_answer = 'A',
    scoring_rubric = '["A：正确。老化通过提升长期等待进程的优先级避免饥饿，移动到低编号或高优先级队列是常见实现。","B：错误。从高优先级移到低优先级是降级。","C：错误。用完时间片后降级是多级反馈队列的常见规则，但不是老化提升。","D：错误。该做法会降低优先级，并可能加剧饥饿。"]',
    explain_detail = NULL
WHERE id = 2598 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'TRUE_FALSE',
    stem = '哈希表发生哈希冲突时，无论采用何种冲突解决策略，所有冲突元素都会存储在同一个桶中。',
    options = '[{"key":"A","text":"正确"},{"key":"B","text":"错误"}]',
    reference_answer = 'B',
    scoring_rubric = '["A：错误。该描述只符合链地址法的典型表现；开放寻址法会按探测序列寻找其他槽位。","B：正确。冲突元素的实际存储位置取决于冲突解决策略，不能推广为所有实现都同桶存储。"]',
    explain_detail = NULL
WHERE id = 2797 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '在不依赖中心化服务逐次分配、要求应用实例本地生成趋势递增且全局唯一 ID 的场景中，哪种方案最直接？',
    options = '[{"key":"A","text":"号段模式"},{"key":"B","text":"集中式数据库自增"},{"key":"C","text":"雪花算法"},{"key":"D","text":"以上都不符合"}]',
    reference_answer = 'C',
    scoring_rubric = '["A：错误。号段模式减少中心节点访问次数，但仍需从中心服务批量领取号段。","B：错误。集中式自增每次或每批分配都依赖中心数据库，不符合本地独立生成的要求。","C：正确。雪花算法按时间戳、机器标识和序列号在本地组合 ID，适合该场景，但仍需管理机器标识和时钟回拨。","D：错误。雪花算法符合题意。"]',
    explain_detail = NULL
WHERE id = 2812 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '读写分离架构中，以下哪项属于检测或等待从库追平主库的措施，而不是消除主从延迟产生的根因？',
    options = '[{"key":"A","text":"把所有读请求都路由到主库"},{"key":"B","text":"使用半同步复制"},{"key":"C","text":"在会话内强制读主库"},{"key":"D","text":"根据 GTID、复制位点或版本号判断从库是否追平，并在必要时等待"}]',
    reference_answer = 'D',
    scoring_rubric = '["A：错误。全部读主是绕开从库延迟的读写路由策略，不是检测从库是否追平。","B：错误。半同步复制通过确认机制影响提交与复制时序，不属于位点追平检测。","C：错误。会话内读主是保障读一致性的规避策略。","D：正确。GTID、位点或版本号可用于判断和等待从库追平，但它们本身不会消除复制延迟的来源。"]',
    explain_detail = NULL
WHERE id = 3012 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'TRUE_FALSE',
    stem = '在秒杀系统中，只要使用原子扣减，就可以保证在任何情况下都不会超卖。',
    options = '[{"key":"A","text":"正确"},{"key":"B","text":"错误"}]',
    reference_answer = 'B',
    scoring_rubric = '["A：错误。原子性只保证单步操作不可分割；若缺少库存大于零条件、约束、幂等和一致的数据视图，仍可能超卖。","B：正确。常见方案需在数据库原子 UPDATE 中同时检查库存，并结合唯一约束、重试与幂等等机制形成完整保障。"]',
    explain_detail = NULL
WHERE id = 3041 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'MULTIPLE_CHOICE',
    stem = '在 CQRS 架构中，以下哪些措施有助于读模型最终追平并保持一致？（多选）',
    options = '[{"key":"A","text":"用单个数据库事务强一致更新命令端和全部读模型，任一失败即整体回滚"},{"key":"B","text":"通过事件重放重建或修复读模型"},{"key":"C","text":"让投影处理器记录版本或位点，并支持失败重试与幂等处理，直至读模型追平"},{"key":"D","text":"要求所有读模型始终同步更新，不采用异步投影"}]',
    reference_answer = 'BC',
    scoring_rubric = '["A：错误。该方案追求事务内强一致，不是异步读模型最终一致的常见处理机制。","B：正确。事件重放能够按事件历史重建投影，使读模型重新收敛。","C：正确。位点、版本、重试和幂等能保证异步投影在暂时失败后继续推进并追平。","D：错误。禁止异步投影与题目所问的最终一致处理方向不符。"]',
    explain_detail = NULL
WHERE id = 3053 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '以下哪个是 Spring Cloud Alibaba 提供的服务注册与发现组件？',
    options = '[{"key":"A","text":"Nacos"},{"key":"B","text":"Eureka"},{"key":"C","text":"Consul"},{"key":"D","text":"Zookeeper"}]',
    reference_answer = 'A',
    scoring_rubric = '["A：正确。Nacos Discovery 是 Spring Cloud Alibaba 提供的服务注册与发现集成。","B：错误。Eureka 属于 Netflix 及 Spring Cloud Netflix 体系。","C：错误。Consul 由 HashiCorp 提供，Spring Cloud Consul 是独立集成。","D：错误。Zookeeper 是 Apache 项目，Spring Cloud Zookeeper 是独立集成。"]',
    explain_detail = NULL
WHERE id = 3230 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '以下哪种变化通常只触发重绘，而不会触发布局回流？',
    options = '[{"key":"A","text":"改变元素的边框宽度"},{"key":"B","text":"改变元素的字体大小"},{"key":"C","text":"改变元素的 padding"},{"key":"D","text":"改变元素的父元素宽度"},{"key":"E","text":"改变元素的背景颜色"}]',
    reference_answer = 'E',
    scoring_rubric = '["A：错误。边框宽度会改变元素盒模型尺寸，通常触发布局。","B：错误。字体大小会影响文本和元素尺寸，通常触发布局。","C：错误。padding 会影响盒模型和内容区域，通常触发布局。","D：错误。父元素宽度变化可能影响自身及后代布局。","E：正确。背景颜色不改变几何尺寸或位置，通常只需重绘受影响像素。"]',
    explain_detail = NULL
WHERE id = 3473 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '关于 Token 数与字符数的关系，以下哪项正确？',
    options = '[{"key":"A","text":"Token 数恒等于字符数"},{"key":"B","text":"Token 数始终大于字符数"},{"key":"C","text":"两者没有固定比例，Token 数可能大于、等于或小于字符数，取决于分词器和文本"},{"key":"D","text":"Token 数只由字符编码决定，与分词器无关"}]',
    reference_answer = 'C',
    scoring_rubric = '["A：错误。一个 Token 可对应多个字符，某些文本也可能被拆成更多 Token。","B：错误。常见词或词片段可包含多个字符，因此 Token 数并非始终更大。","C：正确。分词算法、词表、语言、空白和特殊字符处理都会改变 Token 与字符的数量关系。","D：错误。字符编码会影响文本表示，但 Token 化结果直接依赖具体分词器。"]',
    explain_detail = NULL
WHERE id = 3495 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '在契约测试中，以下哪项不是契约测试能够保证的优点？',
    options = '[{"key":"A","text":"可以提前发现接口请求或响应结构的不兼容变更"},{"key":"B","text":"部分契约测试可通过模拟交互减少对完整运行环境的依赖"},{"key":"C","text":"可以检测提供方所有业务逻辑、性能和 UI 错误"},{"key":"D","text":"可以验证契约约定的响应字段与类型"}]',
    reference_answer = 'C',
    scoring_rubric = '["A：属于契约测试的价值，可在集成前发现双方对接口理解的偏差。","B：属于契约测试的常见优点，模拟交互可降低环境准备成本。","C：正确。契约测试只覆盖约定的交互，不可能保证发现所有业务、性能和 UI 问题。","D：属于契约测试的直接校验范围，响应字段和类型可按契约验证。"]',
    explain_detail = NULL
WHERE id = 3546 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'TRUE_FALSE',
    stem = '倒排索引中的词典必定包含所有原始文档中出现的全部单词。',
    options = '[{"key":"A","text":"正确"},{"key":"B","text":"错误"}]',
    reference_answer = 'B',
    scoring_rubric = '["A：错误。分词、停用词过滤、字段选择及索引策略都会使部分原始单词不进入词典。","B：正确。词典包含实际被索引的词项，而不保证覆盖原始文档中的所有单词。"]',
    explain_detail = NULL
WHERE id = 3601 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'TRUE_FALSE',
    stem = '在 Elasticsearch 中，空查询等价于 match_all，因此默认搜索响应会一次性返回索引中的全部文档。',
    options = '[{"key":"A","text":"正确"},{"key":"B","text":"错误"}]',
    reference_answer = 'B',
    scoring_rubric = '["A：错误。空查询或 match_all 描述的是匹配范围，默认搜索响应的 size 为 10，并不一次返回全部命中。","B：正确。全部文档均可匹配与默认返回多少条命中是两个概念，更多结果需通过分页、scroll 或 Point in Time 等机制获取。"]',
    explain_detail = NULL
WHERE id = 3614 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '在存在并发读写且读多写少的场景中，以下哪种情况最能体现 Go 的 sync.RWMutex 相比 sync.Mutex 的优势？',
    options = '[{"key":"A","text":"任意时刻只有一个 goroutine 访问共享资源"},{"key":"B","text":"多个 goroutine 可同时持有读锁读取共享资源"},{"key":"C","text":"所有访问都是写操作"},{"key":"D","text":"每个读操作都必须先获取写锁"}]',
    reference_answer = 'B',
    scoring_rubric = '["A：错误。没有并发访问时，读写锁的并行读优势无法体现。","B：正确。RWMutex 允许多个读锁并行，在读多写少且有实际读竞争时可提高吞吐。","C：错误。写锁仍为独占，全写场景通常无法从读写分离中获益。","D：错误。读操作使用 RLock 才能并发，若全部获取写锁就退化为互斥访问。"]',
    explain_detail = NULL
WHERE id = 3717 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = 'Java Web 应用使用 ThreadPoolExecutor，工作队列近似无界，线程数长期停留在 corePoolSize，请求持续排队且 CPU 已饱和。以下哪项最直接解释线程数为何不继续增长？',
    options = '[{"key":"A","text":"无界队列使任务优先入队，线程数达到 corePoolSize 后通常不会继续扩到 maximumPoolSize"},{"key":"B","text":"maximumPoolSize 越小，无界队列越会立即创建额外线程"},{"key":"C","text":"无界队列会强制每个新任务都创建一个线程"},{"key":"D","text":"内存泄漏是线程池不扩容的必要条件"}]',
    reference_answer = 'A',
    scoring_rubric = '["A：正确。ThreadPoolExecutor 在核心线程满后优先入队；队列近似无界时难以触发超出 corePoolSize 的扩容。","B：错误。maximumPoolSize 不会逆转先尝试入队的执行顺序。","C：错误。无界队列会接收排队任务，不会要求每个任务新建线程。","D：错误。线程池是否扩容由其执行策略和队列决定，与内存泄漏无必然关系。"]',
    explain_detail = NULL
WHERE id = 3935 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '在 Kafka 中，以下哪种情况最可能因生产者重试而造成消息重复？',
    options = '[{"key":"A","text":"未启用幂等生产者，发送结果未知后生产者重试同一消息"},{"key":"B","text":"已启用幂等生产者，并在同一生产者会话内正常重试"},{"key":"C","text":"消费者启用了自动提交位点，因此生产者必然重复发送"},{"key":"D","text":"同一生产者会话短暂断网后重连，且幂等机制仍正常工作"}]',
    reference_answer = 'A',
    scoring_rubric = '["A：正确。没有幂等去重时，首次请求可能已在服务端成功，但确认丢失后的重试会再写入一条消息。","B：错误。幂等生产者通过 PID 和序列号处理同会话重试，正常情况下可避免这类重复。","C：错误。消费者位点提交策略主要影响消费重复或遗漏，不会直接决定生产者是否发送重复消息。","D：错误。单纯连接断开重连不等于生产者进程重启；同一会话内幂等机制正常时仍可去重。"]',
    explain_detail = NULL
WHERE id = 3996 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '在高并发 Web 服务器中，以下哪种设计最可能因请求无法并行处理而导致响应变慢？',
    options = '[{"key":"A","text":"使用固定大小线程池并行处理相互独立的请求"},{"key":"B","text":"所有请求都在同一个线程中串行执行阻塞式处理"},{"key":"C","text":"根据 CPU 核数设置合理并行度"},{"key":"D","text":"使用异步 I/O 避免每个连接独占线程"}]',
    reference_answer = 'B',
    scoring_rubric = '["A：错误。合理的固定线程池能控制资源并提供并行处理能力。","B：正确。单线程串行执行阻塞式处理会让后续请求排队，也无法利用多核并行。","C：错误。合理并行度通常是改善吞吐和响应时间的措施。","D：错误。异步 I/O 的目标是减少阻塞和线程占用，不会造成题目所述的串行瓶颈。"]',
    explain_detail = NULL
WHERE id = 4017 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '通过反射动态加载配置中的类时，以下哪种做法最容易在热点路径引入不必要的反射开销？',
    options = '[{"key":"A","text":"频繁调用 Class.forName()，且从不缓存 Class 对象"},{"key":"B","text":"启动时获取并缓存 Method 对象，后续复用"},{"key":"C","text":"在确有需要时一次配置访问权限，并复用反射对象"},{"key":"D","text":"缓存构造器或实例工厂，避免重复查找"}]',
    reference_answer = 'A',
    scoring_rubric = '["A：正确。热点路径反复执行类加载器查找会增加开销，首次加载还可能涉及初始化与锁竞争，应按场景缓存 Class 或工厂。","B：错误。缓存并复用 Method 是减少重复反射查找的常见优化。","C：错误。一次配置并复用比每次重复查找和设置更合理，访问权限仍需遵守模块与安全约束。","D：错误。缓存构造器或工厂能够减少重复查找，不是题目所问的不良做法。"]',
    explain_detail = NULL
WHERE id = 4049 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '关于 ReentrantLock 的持有与释放，以下哪项正确？',
    options = '[{"key":"A","text":"持有线程结束任务后，锁总会由 JVM 自动释放"},{"key":"B","text":"它是独占锁，同一时刻最多一个线程持有，持有线程必须按重入次数显式解锁"},{"key":"C","text":"多个线程可以同时以独占方式持有同一把 ReentrantLock"},{"key":"D","text":"未持有锁的线程调用 unlock() 也能成功释放锁"}]',
    reference_answer = 'B',
    scoring_rubric = '["A：错误。ReentrantLock 不会替代持有者自动完成 unlock，通常应在 finally 中释放。","B：正确。锁由持有线程独占，重入几次就需要对应解锁几次，并应由同一线程释放。","C：错误。多个线程同时独占持有违背 ReentrantLock 的互斥语义。","D：错误。非持有线程调用 unlock 会抛出 IllegalMonitorStateException。"]',
    explain_detail = NULL
WHERE id = 4066 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '在线程池中使用 ThreadLocal 时，以下哪种做法最能避免任务结束后残留 value 导致内存泄漏？',
    options = '[{"key":"A","text":"在任务结束的 finally 块中调用 ThreadLocal.remove()"},{"key":"B","text":"只依赖 Entry 键的弱引用，从不清理 value"},{"key":"C","text":"要求每个线程池线程只能复用一次"},{"key":"D","text":"只禁止子线程继承父线程值，不清理当前线程已有 value"}]',
    reference_answer = 'A',
    scoring_rubric = '["A：正确。任务结束时 remove 可清除当前线程中的整个 Entry，finally 能覆盖正常和异常路径。","B：错误。键被回收后，长期存活线程中的 value 仍可能被强引用保留，需主动清理。","C：错误。限制线程只复用一次违背线程池复用目的，也不是可靠的清理手段。","D：错误。普通 ThreadLocal 本来就不提供父子继承，禁止继承也不能删除当前线程已有 value。"]',
    explain_detail = NULL
WHERE id = 4071 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '要从 error.log 中找出精确包含大写字符串 ERROR 的所有行，且不使用多余的 cat 管道，以下哪个命令正确？',
    options = '[{"key":"A","text":"cat error.log | grep ERROR"},{"key":"B","text":"grep ERROR error.log"},{"key":"C","text":"grep -i error error.log"},{"key":"D","text":"grep -v ERROR error.log"}]',
    reference_answer = 'B',
    scoring_rubric = '["A：错误。该命令能匹配相同内容，但使用了题目明确排除的多余 cat 管道。","B：正确。grep 直接读取文件，默认区分大小写并输出包含 ERROR 的行。","C：错误。-i 忽略大小写，会额外匹配 error、Error 等内容。","D：错误。-v 反向选择，输出的是不包含 ERROR 的行。"]',
    explain_detail = NULL
WHERE id = 4212 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '执行普通 git merge 时产生冲突，工作区文件已出现冲突标记。以下哪种处理流程正确？',
    options = '[{"key":"A","text":"编辑冲突文件并确认结果，执行 git add 标记已解决，再用 git commit 完成合并"},{"key":"B","text":"保留冲突标记，直接执行 git commit"},{"key":"C","text":"未解决冲突就删除整个 .git 目录"},{"key":"D","text":"解决文件内容后不暂存，直接切换分支并覆盖工作区"}]',
    reference_answer = 'A',
    scoring_rubric = '["A：正确。普通 merge 冲突需编辑文件、暂存解决结果并提交合并；暂存用于把冲突路径标记为已解决。","B：错误。存在未解决冲突时 Git 不会允许按正常流程完成合并，冲突标记也不能留作最终结果。","C：错误。删除 .git 会破坏仓库元数据，不是冲突解决步骤。","D：错误。未暂存的解决结果尚未标记冲突已解决，强行切换或覆盖还可能丢失修改。"]',
    explain_detail = NULL
WHERE id = 4293 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'MULTIPLE_CHOICE',
    stem = '使用 java.time 处理跨时区日期时间时，以下哪些做法合理？（多选）',
    options = '[{"key":"A","text":"明确存储和计算采用的时区基准，并在系统边界显式转换"},{"key":"B","text":"需要保留时区规则时使用 ZonedDateTime，避免依赖隐式默认时区"},{"key":"C","text":"跨系统存储或传输时间戳时统一使用 UTC 或带偏移的标准格式，展示时按目标时区转换"},{"key":"D","text":"复用线程安全的 DateTimeFormatter 实例，而不是为每次格式化重复创建"}]',
    reference_answer = 'ABCD',
    scoring_rubric = '["A：正确。明确的时区基准和显式边界转换可减少本地时间被误解释的风险。","B：正确。ZonedDateTime 保存时区规则，适合需要按地区规则计算的场景。","C：正确。UTC 或带偏移标准格式能消除跨系统传输歧义，展示层再按用户时区转换。","D：正确。java.time 的 DateTimeFormatter 不可变且线程安全，可安全复用；这与旧 SimpleDateFormat 不同。"]',
    explain_detail = NULL
WHERE id = 4300 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'MULTIPLE_CHOICE',
    stem = '关于使用 OAuth 2.0 与 OpenID Connect 实现单点登录，以下哪些说法正确？（多选）',
    options = '[{"key":"A","text":"企业内部多个应用需要统一登录时，可采用支持 OpenID Connect 的身份提供方"},{"key":"B","text":"OpenID Connect 在 OAuth 2.0 之上提供 ID Token 等标准身份层，适合表达登录身份"},{"key":"C","text":"仅凭任意 OAuth 2.0 访问令牌就必然获得标准化的用户身份认证结果"},{"key":"D","text":"应用之间完全不需要共享身份，是强制采用单点登录的典型条件"}]',
    reference_answer = 'AB',
    scoring_rubric = '["A：正确。OIDC 身份提供方可为多个应用提供统一认证和登录会话。","B：正确。OAuth 2.0 主要处理授权，OIDC 补充标准身份层和 ID Token。","C：错误。OAuth 2.0 本身不规定统一的用户认证结果语义，访问令牌也不等于标准身份令牌。","D：错误。完全隔离的身份需求不是采用 SSO 的驱动条件，SSO 用于统一登录体验与身份信任。"]',
    explain_detail = NULL
WHERE id = 4321 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '论坛服务器将用户评论作为纯文本插入 HTML 页面正文时，以下哪种做法最能防止存储型 XSS？',
    options = '[{"key":"A","text":"在输出到 HTML 正文时按上下文进行 HTML 实体编码"},{"key":"B","text":"只对管理员输入进行编码，普通用户输入直接输出"},{"key":"C","text":"不做输出编码，只依赖服务器过滤部分脚本关键字"},{"key":"D","text":"只有检测到 script 关键字时才编码"}]',
    reference_answer = 'A',
    scoring_rubric = '["A：正确。将用户可控文本在 HTML 输出上下文中编码，可阻止标记被浏览器解析为可执行内容；其他输出位置需采用对应编码。","B：错误。所有用户输入都不可信，按角色选择性编码会留下注入路径。","C：错误。黑名单关键字过滤容易遗漏变体，不能替代正确的输出编码。","D：错误。XSS 不只有 script 关键字一种形式，基于关键字的条件编码不可靠。"]',
    explain_detail = NULL
WHERE id = 4324 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'MULTIPLE_CHOICE',
    stem = '以下哪些是优化 Netty ByteBuf 内存使用的有效策略？（多选）',
    options = '[{"key":"A","text":"无论访问和 I/O 场景如何，都认定堆内缓冲区分配和整体性能一定最好"},{"key":"B","text":"依据业务报文合理配置初始容量和最大容量，减少频繁扩容"},{"key":"C","text":"使用池化分配器复用内存，降低分配与回收开销"},{"key":"D","text":"在仍持有缓冲区所有权且未转交释放责任时，按引用计数规则在异常或 finally 路径释放"}]',
    reference_answer = 'BCD',
    scoring_rubric = '["A：错误。堆内和堆外缓冲区各有适用场景，直接缓冲区可减少部分 I/O 拷贝，不能绝对判断堆内总是最好。","B：正确。合理容量预估可减少扩容、拷贝和内存浪费。","C：正确。池化分配器通过复用降低频繁分配回收成本，但仍须正确管理引用计数。","D：正确。所有权未转交时，持有方应在所有退出路径按 release 规则释放，异常路径也不能遗漏。"]',
    explain_detail = NULL
WHERE id = 4339 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'MULTIPLE_CHOICE',
    stem = '进行全链路压测时，以下哪些做法正确？（多选）',
    options = '[{"key":"A","text":"使用流量标识区分压测请求，并配合影子表或隔离策略避免污染真实数据"},{"key":"B","text":"不加隔离地直接复用全部生产真实数据"},{"key":"C","text":"关闭所有非必要但被测链路依赖的服务，使压测环境失去生产等价性"},{"key":"D","text":"实时监控系统资源和业务指标，及时发现瓶颈与异常"}]',
    reference_answer = 'AD',
    scoring_rubric = '["A：正确。压测标识配合数据隔离和路由规则是全链路压测的重要安全措施。","B：错误。真实数据需脱敏并配合隔离策略，直接无隔离使用会污染业务并带来安全风险。","C：错误。随意关闭依赖服务会改变链路行为，使结果失真；应保留必要的生产等价依赖。","D：正确。资源与业务指标监控用于定位瓶颈，也能在异常时支持限流或停止压测。"]',
    explain_detail = NULL
WHERE id = 4362 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '关于 DDD 聚合根的设计，以下哪项不正确？',
    options = '[{"key":"A","text":"聚合根可作为维护聚合不变量的入口，并按需持有内部实体或值对象"},{"key":"B","text":"聚合根绝不能持有聚合内任何实体或值对象的引用"},{"key":"C","text":"聚合根拥有全局标识，内部实体可在聚合内用局部标识区分"},{"key":"D","text":"外部修改聚合状态应通过聚合根公开行为，以维护聚合约束"}]',
    reference_answer = 'B',
    scoring_rubric = '["A：描述正确。聚合根需要组织内部对象并维护不变量，不要求机械引用所有对象，但可以按需持有。","B：正确。该说法错误，聚合根可以持有内部实体和值对象引用，禁止一切引用与聚合建模职责不符。","C：描述正确。聚合根通常具有全局身份，内部实体的标识可只在聚合边界内保证唯一。","D：描述正确。通过聚合根行为修改状态有助于集中校验并维护聚合约束。"]',
    explain_detail = NULL
WHERE id = 4379 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = 'Spring Cloud Gateway 要求：仅当请求头 X-Track 存在时，在响应中添加 X-Tracked: true。过滤器应执行什么操作？',
    options = '[{"key":"A","text":"检测到请求头后忽略要求，不修改响应"},{"key":"B","text":"无论业务是否合法都返回自定义错误"},{"key":"C","text":"将所有请求重定向到另一个服务"},{"key":"D","text":"检测该请求头，并在响应处理阶段添加指定的自定义响应头"}]',
    reference_answer = 'D',
    scoring_rubric = '["A：错误。忽略要求无法实现指定响应头。","B：错误。题干没有要求拒绝请求，统一返回错误不符合条件逻辑。","C：错误。重定向与添加响应头是不同操作。","D：正确。过滤器可在前置阶段判断请求头，并在响应写回前按条件设置 X-Tracked。"]',
    explain_detail = NULL
WHERE id = 4471 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'TRUE_FALSE',
    stem = 'Nginx 热更新时，旧 worker 会立即强制断开所有已有连接，再由新 worker 接管。',
    options = '[{"key":"A","text":"正确"},{"key":"B","text":"错误"}]',
    reference_answer = 'B',
    scoring_rubric = '["A：错误。热更新的目标是平滑切换，旧 worker 通常进入优雅退出流程，而不是强制断开已有连接。","B：正确。旧 worker 会继续处理已接受的连接直至完成并退出，新 worker 承担后续连接，避免更新过程直接中断在途请求。"]',
    explain_detail = NULL
WHERE id = 4507 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = 'Raft 集群的领导者崩溃后，以下哪种情况会导致集群无法选出新领导者并继续服务？',
    options = '[{"key":"A","text":"剩余存活且可互相通信的节点不足集群多数派"},{"key":"B","text":"仅一个跟随者停止，剩余节点仍构成多数派"},{"key":"C","text":"多数节点正常，选举超时后发起新选举"},{"key":"D","text":"多数派已选出新领导者并能继续复制日志"}]',
    reference_answer = 'A',
    scoring_rubric = '["A：正确。候选人必须获得集群多数派选票，无法形成多数派时不能安全选出新领导者。","B：错误。只要剩余节点仍能形成多数派，集群通常可以继续选举和服务。","C：错误。这是领导者故障后的正常恢复过程，不是无法继续服务的原因。","D：错误。新领导者已产生且日志复制可继续时，集群已经恢复工作能力。"]',
    explain_detail = NULL
WHERE id = 4543 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '启动日志显示某个 Spring Boot 自动配置类已加载，但因 @ConditionalOnMissingBean 条件未满足而跳过。最可能的原因是什么？',
    options = '[{"key":"A","text":"用户配置已经定义了该条件所检查类型的 Bean"},{"key":"B","text":"依赖中完全不存在该自动配置类，且启动日志没有加载记录"},{"key":"C","text":"应用完全没有启用自动配置"},{"key":"D","text":"应用类路径完全为空"}]',
    reference_answer = 'A',
    scoring_rubric = '["A：正确。@ConditionalOnMissingBean 在容器已有匹配 Bean 时会让自动配置退让，给用户自定义 Bean 优先权。","B：错误。该情形与题目给出的自动配置类已加载记录矛盾。","C：错误。完全未启用自动配置不会产生题目所述的条件评估过程。","D：错误。类路径为空无法启动该 Spring Boot 应用，也不解释特定条件未满足。"]',
    explain_detail = NULL
WHERE id = 4564 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'MULTIPLE_CHOICE',
    stem = '在分层测试中，以下哪些做法有助于提高反馈效率和测试质量？（多选）',
    options = '[{"key":"A","text":"不考虑风险和成本，要求所有项目单元测试行覆盖率必须达到 100%"},{"key":"B","text":"减少集成测试不必要的外部依赖，降低环境不稳定和准备成本"},{"key":"C","text":"将快速稳定的单元测试作为高频反馈，并保留少量关键端到端测试"},{"key":"D","text":"刻意增加单元测试的复杂性，使其包含更多真实环境依赖"}]',
    reference_answer = 'BC',
    scoring_rubric = '["A：错误。覆盖率是参考指标，机械追求 100% 可能产生高成本低价值测试，不能保证质量。","B：正确。减少不必要依赖可提高集成测试稳定性、执行速度和可维护性。","C：正确。测试金字塔强调快速底层反馈与少量关键高层验证相结合。","D：错误。增加复杂性和真实依赖通常会降低单元测试的速度、稳定性与故障定位能力。"]',
    explain_detail = NULL
WHERE id = 4641 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'MULTIPLE_CHOICE',
    stem = '在不改变外部功能行为的前提下，以下哪些属于重构的典型动机？（多选）',
    options = '[{"key":"A","text":"修复一个需要改变预期业务结果的已确认逻辑错误"},{"key":"B","text":"代码可读性差、重复或耦合严重，增加理解和维护成本"},{"key":"C","text":"通过调整内部结构消除性能瓶颈，同时保持外部功能行为不变"},{"key":"D","text":"需求变化前现有结构难以安全扩展，先进行准备性重构"},{"key":"E","text":"直接增加新功能并改变公开接口行为"}]',
    reference_answer = 'BCD',
    scoring_rubric = '["A：错误。需要改变预期业务结果的缺陷修复不属于保持外部行为不变的重构。","B：正确。改善命名、去重和降低耦合是典型重构动机。","C：正确。保持功能行为不变而调整内部实现以改善性能，可属于性能导向的重构。","D：正确。准备性重构先改善结构，使后续需求变更更容易且风险更低。","E：错误。增加新功能并改变接口行为是功能开发，不是纯重构。"]',
    explain_detail = NULL
WHERE id = 4674 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'MULTIPLE_CHOICE',
    stem = '以下哪些措施能够在合理前提下优化 Elasticsearch 集群性能？（多选）',
    options = '[{"key":"A","text":"不考虑数据规模和查询模式，盲目增加索引主分片数量"},{"key":"B","text":"在资源允许且分片可合理分配时增加节点，提高容量和并行处理能力"},{"key":"C","text":"为节省资源把副本降为零，同时完全不考虑可用性和读吞吐"},{"key":"D","text":"优化查询，减少不必要的分片扫描和深分页等开销"}]',
    reference_answer = 'BD',
    scoring_rubric = '["A：错误。分片过多会增加集群状态、调度和聚合开销，主分片数还应结合数据量与查询设计。","B：正确。合理扩容并均衡分配分片可增加资源与并行度，但并非脱离分片设计的无限扩展。","C：错误。零副本降低容错能力，也可能降低读扩展能力，不能视为普遍优化。","D：正确。减少无关分片、深分页和高成本查询能直接降低协调与执行开销。"]',
    explain_detail = NULL
WHERE id = 4695 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = 'Go Web 服务已使用多个 goroutine 并行接收请求，以下哪种情况最可能因处理过程串行化而导致响应变慢？',
    options = '[{"key":"A","text":"为不同连接使用独立 goroutine"},{"key":"B","text":"多个 goroutine 并行处理互不依赖的请求"},{"key":"C","text":"所有 goroutine 处理每个请求时都长时间持有同一把全局 Mutex"},{"key":"D","text":"读多写少时使用 RWMutex 允许多个读操作并行"}]',
    reference_answer = 'C',
    scoring_rubric = '["A：错误。独立 goroutine 是 Go 服务并发处理连接的常见方式。","B：错误。互不依赖的请求可并行处理，不存在题目所述的全局串行点。","C：正确。长时间持有全局互斥锁会把所有请求处理串行化，并放大锁等待延迟。","D：错误。读锁并行有助于减少读路径互斥，通常不是串行化原因。"]',
    explain_detail = NULL
WHERE id = 4740 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '关于 Go 语言 Context 的使用，以下哪项描述错误？',
    options = '[{"key":"A","text":"WithValue 返回的新 Context 需沿调用链传给下游，下游才能通过它读取对应值"},{"key":"B","text":"WithTimeout 到期会强制终止所有相关 goroutine，因此 goroutine 无需检查 Done 或处理取消"},{"key":"C","text":"WithCancel 返回的取消函数会取消该 Context 及其派生 Context"},{"key":"D","text":"父 Context 被取消后，其派生子 Context 也会收到取消信号"}]',
    reference_answer = 'B',
    scoring_rubric = '["A：描述正确。Context 值不会自动出现在任意 goroutine 中，必须显式传递对应 Context。","B：正确。该说法错误。到期会关闭 Done 并传播取消信号，但不会强制杀死 goroutine，操作必须协作响应取消。","C：描述正确。取消会沿派生关系传播，同时仍应按要求调用 CancelFunc 释放资源。","D：描述正确。派生 Context 会监听父 Context 的取消状态并传播信号。"]',
    explain_detail = NULL
WHERE id = 4748 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'MULTIPLE_CHOICE',
    stem = '在技术方案评审中，以下哪些做法有助于确保专业性和客观性？（多选）',
    options = '[{"key":"A","text":"邀请具备相关能力且来自不同组织或视角的专家参与评审"},{"key":"B","text":"只允许项目团队成员评审，排除所有外部意见"},{"key":"C","text":"确保评审者能够接触完整且相关的技术文档和背景信息"},{"key":"D","text":"要求评审者主动披露利益冲突，并在必要时回避"}]',
    reference_answer = 'ACD',
    scoring_rubric = '["A：正确。多样化且专业的评审视角有助于发现团队盲区并提升独立性。","B：错误。排除外部意见可能强化确认偏差和团队利益影响。","C：正确。充分的信息是形成专业、可验证意见的基础。","D：正确。披露利益冲突并必要时回避是保障评审客观性的常见治理措施。"]',
    explain_detail = NULL
WHERE id = 4825 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '在推荐系统中，以下哪种情况最可能因模型表达力不足而导致召回率偏低？',
    options = '[{"key":"A","text":"模型复杂度提高就必然使召回率降低"},{"key":"B","text":"训练数据充足且覆盖多种用户行为"},{"key":"C","text":"模型结构过于简单，无法刻画用户隐藏兴趣，导致相关物品漏召回"},{"key":"D","text":"行为日志经过严格清洗且噪声显著降低"}]',
    reference_answer = 'C',
    scoring_rubric = '["A：错误。复杂度与召回率没有这种必然单调关系，关键在模型是否与数据和任务匹配。","B：错误。充足且多样的数据通常有助于学习，不是模型表达力不足导致低召回的原因。","C：正确。模型表达力不足可能无法表示用户兴趣和相关物品特征，从而漏掉应召回物品。","D：错误。降低噪声通常有助于训练，不是表达力不足的原因。"]',
    explain_detail = NULL
WHERE id = 4830 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'TRUE_FALSE',
    stem = 'Kafka 分区的主副本（Leader）在所有版本和消费者配置下都负责处理该分区的全部读写请求。',
    options = '[{"key":"A","text":"正确"},{"key":"B","text":"错误"}]',
    reference_answer = 'B',
    scoring_rubric = '["A：错误。写入由 Leader 处理，但支持 follower fetching 的版本和配置允许消费者从满足条件的 Follower 读取。","B：正确。Leader 处理全部读取只是传统默认行为的概括，不能推广到所有 Kafka 版本与消费者配置。"]',
    explain_detail = NULL
WHERE id = 4915 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '在 RabbitMQ 中，以下哪种需求更适合使用 Direct 交换机而不是 Topic 交换机？',
    options = '[{"key":"A","text":"队列绑定按完整路由键精确匹配，不需要 * 或 # 通配符"},{"key":"B","text":"需要按 * 或 # 通配符匹配路由键模式"},{"key":"C","text":"需要按消息头键值对而不是路由键进行匹配"},{"key":"D","text":"需要忽略路由键并广播到所有绑定队列"}]',
    reference_answer = 'A',
    scoring_rubric = '["A：正确。Direct 交换机按绑定键与路由键完全相等投递；多个队列仍可绑定同一个键，并非只能一个队列。","B：错误。通配符模式匹配是 Topic 交换机的典型用途。","C：错误。按消息头匹配应使用 Headers 交换机。","D：错误。忽略路由键并广播是 Fanout 交换机的典型用途。"]',
    explain_detail = NULL
WHERE id = 4920 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '关于公平锁与非公平锁，以下哪项正确？',
    options = '[{"key":"A","text":"公平锁通常按等待顺序分配锁，可减少饥饿，但不能单独避免循环等待造成的死锁"},{"key":"B","text":"高优先级线程能够获得锁，就永远不会发生死锁"},{"key":"C","text":"随机获取多把锁可以消除死锁"},{"key":"D","text":"线程持有多把锁且获取顺序不固定时，公平锁会自动消除死锁"}]',
    reference_answer = 'A',
    scoring_rubric = '["A：正确。公平性改善锁分配顺序和饥饿问题，但死锁仍需通过一致加锁顺序、超时或死锁检测等方式处理。","B：错误。线程优先级不能打破相互持有并循环等待资源的条件。","C：错误。随机顺序不能从制度上消除循环等待，通常还增加分析难度。","D：错误。公平锁只约束单把锁的等待分配，不会自动协调多把锁的全局获取顺序。"]',
    explain_detail = NULL
WHERE id = 4979 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '在两阶段提交中，所有参与者均已返回 YES 并等待最终全局决定，此时协调者长期故障且没有超时或恢复协作机制。参与者通常会处于什么状态？',
    options = '[{"key":"A","text":"处于不确定状态并持有相关资源，阻塞等待 commit 或 rollback 决定"},{"key":"B","text":"无需全局决定，全部自动提交"},{"key":"C","text":"仅凭本地 YES 就能安全推断其他参与者也都同意提交"},{"key":"D","text":"无需全局决定，全部自动回滚且不会破坏一致性"}]',
    reference_answer = 'A',
    scoring_rubric = '["A：正确。已准备参与者不能单方面得知全局决定，经典 2PC 会持锁等待协调者恢复，体现阻塞问题。","B：错误。协调者可能已决定回滚，参与者自动提交会破坏原子性。","C：错误。本地 YES 只表示本节点准备就绪，不能证明全局投票结果。","D：错误。协调者可能已决定提交，参与者擅自回滚同样会破坏原子性。"]',
    explain_detail = NULL
WHERE id = 5000 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = 'RocketMQ 的 ConsumeQueue 主要保存什么？',
    options = '[{"key":"A","text":"消息本体的完整内容"},{"key":"B","text":"按队列排列的 CommitLog 物理偏移、消息大小和 Tag 哈希等索引信息"},{"key":"C","text":"只保存消费者组消费位点，不包含任何 CommitLog 索引"},{"key":"D","text":"Broker 与 NameServer 的集群注册信息"}]',
    reference_answer = 'B',
    scoring_rubric = '["A：错误。消息本体存储在 CommitLog 中。","B：正确。ConsumeQueue 是面向消费队列的定长索引，消费者据此定位 CommitLog 中的消息。","C：错误。消费位点由单独的消费进度机制维护，ConsumeQueue 的核心是消息索引。","D：错误。Broker 注册和路由信息由 NameServer 相关机制维护。"]',
    explain_detail = NULL
WHERE id = 5016 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'TRUE_FALSE',
    stem = 'Java 8 Stream 的无参 sorted() 对任何元素类型都能成功排序，即使元素未实现 Comparable。',
    options = '[{"key":"A","text":"正确"},{"key":"B","text":"错误"}]',
    reference_answer = 'B',
    scoring_rubric = '["A：错误。无参 sorted() 要求元素可自然比较；实际排序在终端操作触发时执行，需要实际比较且元素不具备自然顺序时可能抛出 ClassCastException。","B：正确。无参排序依赖 Comparable，若元素不具备自然顺序，应使用接受 Comparator 的 sorted(Comparator) 重载。"]',
    explain_detail = NULL
WHERE id = 5048 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '快速排序采用 Lomuto 划分，且始终选择当前区间最后一个元素作为基准。以下哪种输入最可能导致 O(n²) 的最坏时间复杂度？',
    options = '[{"key":"A","text":"数组已经按升序排列"},{"key":"B","text":"数组元素随机分布"},{"key":"C","text":"每次划分都能把区间近似等分"},{"key":"D","text":"数组长度为奇数"}]',
    reference_answer = 'A',
    scoring_rubric = '["A：正确。升序输入时末尾基准总是当前最大值，划分极度不平衡，递归区间每次主要只缩短一个元素。","B：错误。随机分布通常带来较均衡划分，期望复杂度为 O(n log n)。","C：错误。近似等分对应 O(n log n)，不是最坏情况。","D：错误。数组长度的奇偶性本身不决定快速排序是否退化。"]',
    explain_detail = NULL
WHERE id = 5089 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '在 Git Flow 分支模型中，develop 分支和 release 分支的作用分别是什么？',
    options = '[{"key":"A","text":"develop 维护所有已发布版本，release 用于日常功能开发"},{"key":"B","text":"develop 集成日常开发成果，release 用于发布准备、版本收尾和发布缺陷修复"},{"key":"C","text":"develop 和 release 都只用于彼此隔离的新功能开发"},{"key":"D","text":"develop 和 release 都专门维护所有历史已发布版本"}]',
    reference_answer = 'B',
    scoring_rubric = '["A：错误。该选项颠倒了两类分支的职责，已发布版本通常由 main 等发布分支记录。","B：正确。release 从 develop 拉出用于发布准备，完成后合入发布主线并回合同步到 develop。","C：错误。release 的职责是发布收尾，而不是普通功能开发分支。","D：错误。develop 不是历史发布版本专用分支，release 也只对应一次发布准备周期。"]',
    explain_detail = NULL
WHERE id = 5130 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '在经典 Spring AOP 中，未显式设置 proxyTargetClass=true 时，以下哪种情况必须使用 CGLIB 代理？',
    options = '[{"key":"A","text":"目标类实现了接口，因此只能使用 CGLIB"},{"key":"B","text":"目标类没有实现任何接口，无法使用基于接口的 JDK 动态代理"},{"key":"C","text":"目标类没有接口，但 JDK 动态代理可以直接代理其具体类"},{"key":"D","text":"目标类实现接口时，JDK 动态代理完全不可用"}]',
    reference_answer = 'B',
    scoring_rubric = '["A：错误。实现接口并不排除 JDK 动态代理，也不是只能使用 CGLIB 的理由。","B：正确。无接口时无法生成基于业务接口的 JDK 代理，经典选择逻辑会使用 CGLIB 创建子类代理。","C：错误。JDK 动态代理基于接口生成代理，不能直接创建任意具体类的子类代理。","D：错误。目标类实现接口正是 JDK 动态代理可用的典型条件；显式 proxyTargetClass=true 则是另一种强制 CGLIB 的情况。"]',
    explain_detail = NULL
WHERE id = 5324 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '关于 Flink Checkpoint 与故障恢复，以下哪项正确？',
    options = '[{"key":"A","text":"可以从任意物理时刻恢复，即使该时刻没有成功的状态快照"},{"key":"B","text":"故障后通常从最近一次成功完成且被保留的一致状态快照恢复"},{"key":"C","text":"只要开启 Checkpoint，就能在不考虑数据源重放和 Sink 语义时保证端到端绝对不丢数据"},{"key":"D","text":"Checkpoint 只是本地调试日志，与容错恢复无关"}]',
    reference_answer = 'B',
    scoring_rubric = '["A：错误。恢复必须依赖可用的一致性快照及相应输入位点，不能选择没有快照的任意时刻。","B：正确。Flink 使用成功完成且保留的 Checkpoint 恢复算子状态和处理进度，常见选择是最近成功快照。","C：错误。端到端精确一次或不丢数据还依赖可重放数据源、状态一致性以及 Sink 的事务或幂等语义。","D：错误。Checkpoint 是 Flink 容错机制的核心，不是普通调试日志。"]',
    explain_detail = NULL
WHERE id = 5469 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '协同过滤中，哪种相似度通过中心化各用户评分，衡量评分偏离各自均值的方向一致性及线性相关程度？',
    options = '[{"key":"A","text":"曼哈顿距离"},{"key":"B","text":"余弦相似度"},{"key":"C","text":"皮尔逊相关系数"},{"key":"D","text":"杰卡德相似系数"}]',
    reference_answer = 'C',
    scoring_rubric = '["A：错误。曼哈顿距离累加各维差值绝对值，保留的是差值幅度而非原评分偏差的方向。","B：错误。余弦相似度衡量向量夹角，但不会先按每个用户的平均评分进行中心化。","C：正确。皮尔逊相关系数减去各自均值后计算协方差与标准差之比，同时反映偏差方向和线性相关程度。","D：错误。杰卡德相似系数主要用于集合交并比，不描述评分偏差的线性关系。"]',
    explain_detail = NULL
WHERE id = 5523 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '在字段级数据血缘解析中，以下哪种情况最需要运行期埋点补充实际执行信息？',
    options = '[{"key":"A","text":"字段映射完全明确且可静态解析的固定 SQL"},{"key":"B","text":"SQL 在运行期动态拼接，静态分析无法确定完整字段读写关系"},{"key":"C","text":"简单查询只返回常量 SELECT 1"},{"key":"D","text":"字段来源清晰且没有动态逻辑的固定视图"}]',
    reference_answer = 'B',
    scoring_rubric = '["A：错误。固定且明确的 SQL 通常可直接通过静态解析获得字段血缘。","B：正确。动态拼接使最终 SQL 和字段映射只有结合运行参数才能确定，运行期埋点可采集真实语句和读写关系。","C：错误。常量查询没有复杂字段来源，通常不需要运行期补充。","D：错误。固定且无动态逻辑的视图可通过其定义进行静态血缘分析。"]',
    explain_detail = NULL
WHERE id = 5540 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'SINGLE_CHOICE',
    stem = '数据质量监控处于冷启动期、尚无足够历史分布时，以下哪种方法可直接用于初始阈值设置？',
    options = '[{"key":"A","text":"仅按小时或按天调度监控任务"},{"key":"B","text":"在历史数据不足时直接计算可靠的历史分位数 P99"},{"key":"C","text":"依据业务约束设置固定阈值兜底，积累数据后再按历史分布调整"},{"key":"D","text":"以上方法都可直接作为冷启动阈值"}]',
    reference_answer = 'C',
    scoring_rubric = '["A：错误。调度周期决定何时运行检查，本身不提供质量阈值。","B：错误。冷启动期历史样本不足，无法直接得到稳定可靠的 P99。","C：正确。可先用业务规则或固定阈值兜底，后续再引入分位数等数据驱动阈值。","D：错误。调度和缺少历史的 P99 都不能直接解决冷启动阈值问题。"]',
    explain_detail = NULL
WHERE id = 5560 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'MULTIPLE_CHOICE',
    stem = '关于 Spring Boot 3.x 迁移，以下说法正确的是？（多选）',
    options = '[{"key":"A","text":"javax.servlet 包名在 Spring Boot 3 对应的 Jakarta EE 基线中变为 jakarta.servlet"},{"key":"B","text":"Spring Security 6 中 WebSecurityConfigurerAdapter 可以继续使用且不影响功能"},{"key":"C","text":"从 Spring Boot 2.4 开始只能依赖 bootstrap 导入 Spring Cloud 远程配置，spring.config.import 不能用于此类场景"},{"key":"D","text":"Spring Boot 3.5 自动配置的 TaskExecutor 只保留 applicationTaskExecutor，移除 taskExecutor 别名"}]',
    reference_answer = 'AD',
    scoring_rubric = '["A：正确。Spring Boot 3 基于 Jakarta EE 9 及之后基线，Servlet API 使用 jakarta.servlet 包名。","B：错误。WebSecurityConfigurerAdapter 已在 Spring Security 6 移除，应迁移到基于组件的安全配置方式。","C：错误。Spring Cloud 2020.0 起 bootstrap 上下文默认关闭，Spring Boot 2.4 提供 spring.config.import，可配合相应 Spring Cloud 配置客户端导入远程配置，并非只能使用 bootstrap。","D：正确。Spring Boot 3.5 移除了自动配置 TaskExecutor 的 taskExecutor 别名，保留 applicationTaskExecutor 名称。"]',
    explain_detail = NULL
WHERE id = 5922 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'MULTIPLE_CHOICE',
    stem = '关于 Spring Boot 3.4 与 3.5 的变化，以下说法正确的是？（多选）',
    options = '[{"key":"A","text":"结构化日志自 Spring Boot 3.4 起内置支持，可输出 ECS、GELF、Logstash 等格式"},{"key":"B","text":"Spring Boot 3.5 中自动配置的 TaskExecutor 不再使用 taskExecutor 别名，只注册 applicationTaskExecutor"},{"key":"C","text":"Spring Boot 3.4 内置 Spring AI Starter，无需额外依赖即可调用大模型"},{"key":"D","text":"Spring Boot 3.4 起 Spring Cloud 的 bootstrap 上下文默认开启"}]',
    reference_answer = 'AB',
    scoring_rubric = '["A：正确。Spring Boot 3.4 内置结构化日志支持，并提供 ECS、GELF、Logstash 等格式。","B：正确。Spring Boot 3.5 移除 taskExecutor 别名，自动配置的执行器保留 applicationTaskExecutor 名称。","C：错误。Spring AI 是独立项目，需要引入相应 Starter 并配置模型客户端，不是 Boot 内置的大模型能力。","D：错误。Spring Cloud 2020.0 起 bootstrap 上下文默认关闭，而不是 Spring Boot 2.4 或 3.4 才默认开启；需要时应按所用 Spring Cloud 版本显式启用或采用 config import。"]',
    explain_detail = NULL
WHERE id = 5929 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');

UPDATE question
SET type = 'MULTIPLE_CHOICE',
    stem = '关于 Spring Boot 3.4+ 的结构化日志与 SLF4J 2.x Fluent Logging API，以下说法正确的是？（多选）',
    options = '[{"key":"A","text":"结构化日志可输出 JSON 格式，字段带有 key，便于机器解析和检索"},{"key":"B","text":"结构化日志的磁盘占用可能高于精简文本格式，需要评估存储成本"},{"key":"C","text":"SLF4J 2.x Fluent API 可使用 log.atInfo().addKeyValue(key, value).log() 形式记录键值"},{"key":"D","text":"配置结构化日志后，MDC 中的字段（如 traceId）可包含在 JSON 日志中"}]',
    reference_answer = 'ABCD',
    scoring_rubric = '["A：正确。JSON 结构化输出保留字段语义，便于日志系统进行解析、索引和查询。","B：正确。字段名和结构化表示可能增加日志体积，应结合采集与存储成本评估。","C：正确。atInfo 和 addKeyValue 属于 SLF4J 2.x 提供的 Fluent Logging API，可用于构建带键值字段的日志事件。","D：正确。MDC 内容可映射到结构化日志输出，具体字段呈现取决于所用格式和日志配置。"]',
    explain_detail = NULL
WHERE id = 5930 AND type IN ('SINGLE_CHOICE', 'MULTIPLE_CHOICE', 'TRUE_FALSE');
