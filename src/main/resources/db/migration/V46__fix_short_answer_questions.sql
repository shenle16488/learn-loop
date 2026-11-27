-- 修复简答题的事实性错误、版本边界和评分标准；同时使旧详解缓存失效。
START TRANSACTION;

-- JVM、Java 并发与性能分析
UPDATE question
SET reference_answer = 'G1 将堆划分为等大的 Region。老年代占用达到自适应 IHOP 的触发条件后会启动并发标记周期，通常包括初始标记、并发标记、最终标记和清理；IHOP 的初始阈值由 InitiatingHeapOccupancyPercent 控制，常见默认值为 45%，但运行时可自适应调整。标记完成后，Mixed GC 的收集集合包含全部年轻代 Region 和按收益及停顿目标选出的部分老年代 Region，依据 MaxGCPauseMillis 等目标分多轮回收；当待回收老年代 Region 的收益低于 G1HeapWastePercent 等条件时停止。Full GC 则回收整个堆并伴随较长 STW，是 G1 无法正常完成并发回收或分配时的兜底路径，不是 Mixed GC 的简单放大。版本上，JDK 9 及以前的 G1 Full GC 为串行实现，JDK 10 起改为并行实现，但仍为全堆 STW。',
    scoring_rubric = JSON_ARRAY(
      '说明 Region 布局及 Mixed GC 在并发标记后执行',
      '说明 Mixed GC 回收全部年轻代和经收益、停顿目标筛选的部分老年代',
      '说明 IHOP 可自适应且停顿目标影响收集集合',
      '区分 Mixed GC 与全堆 STW 的 Full GC',
      '注明 G1 Full GC 在 JDK 10 起由串行改为并行'
    ),
    explain_detail = NULL
WHERE id = 1 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '按双亲委派模型，子类加载器调用 loadClass 时通常先委托父类加载器。只有各级父类加载器都无法完成加载，控制权回到发起加载的子类加载器后，子类才通过自身的 findClass 实现，从它负责的目录、JAR、模块或其他资源位置查找并定义类，而不是再次向上委托。若自身也找不到，通常抛出 ClassNotFoundException；自定义加载器可以改写委派策略，因此双亲委派是常见实现而非不可破坏的 JVM 铁律。',
    scoring_rubric = JSON_ARRAY(
      '准确描述先向上委托、父类失败后回到子类的过程',
      '指出子类通过 findClass 从自身负责的资源位置加载',
      '说明最终失败通常抛出 ClassNotFoundException，且自定义加载器可改变委派策略'
    ),
    explain_detail = NULL
WHERE id = 18 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'JVM 垃圾回收的核心是从一组 GC Roots 出发做可达性分析，回收不可达对象占用的堆内存；仅存在循环引用并不代表对象不可达，因此可达性分析不同于简单引用计数。标记-清除先标记存活对象再清除未标记空间，实现直接但可能产生碎片；标记-整理在清除后移动存活对象使空间连续，减少碎片但需要移动和更新引用；复制算法把存活对象复制到另一块区域并整体释放原区域，分配快且少碎片，但需要额外空间。现代收集器通常结合分代假设、Region、并发标记和写屏障等技术，在具体收集器和 JDK 版本中采用不同组合。',
    scoring_rubric = JSON_ARRAY(
      '说明以 GC Roots 做可达性分析而非仅依赖引用计数',
      '准确说明标记-清除及其碎片问题',
      '准确说明标记-整理的移动和空间连续特点',
      '准确说明复制算法及空间换时间的取舍'
    ),
    explain_detail = NULL
WHERE id = 20 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'Java 内存泄漏通常指对象已不再使用，却仍被 GC Roots 通过引用链持有，因而无法回收。定位时应先观察老年代增长、GC 后基线和 OutOfMemoryError，再在安全的时间点获取堆转储，用 MAT、VisualVM 等查看 retained heap、Dominator Tree 和到 GC Roots 的引用路径，而不是只凭对象数量下结论。常见原因包括静态 Map 或无界缓存不断放入对象、监听器和回调未注销、线程池中的 ThreadLocal 未 remove、以及应用重复部署时旧 ClassLoader 被引用。处理方式是缩小对象作用域，为缓存设置容量和淘汰策略，注销监听器，在任务边界清理 ThreadLocal，并切断不必要的长期引用；文件、Socket 等外部资源还需 close，但这与堆对象不可达是两个层面。普通循环引用本身不会造成基于可达性分析的 GC 无法回收。',
    scoring_rubric = JSON_ARRAY(
      '正确定义为无用对象仍被 GC Roots 可达引用持有',
      '给出堆转储、retained heap 和引用链的定位方法',
      '列举静态集合、未注销回调或线程池 ThreadLocal 等真实场景',
      '给出切断引用、淘汰、注销和 remove 等对应治理措施',
      '指出普通循环引用不会单独阻止可达性 GC 回收'
    ),
    explain_detail = NULL
WHERE id = 22 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'ConcurrentHashMap 的实现必须按版本区分。JDK 7 及以前采用 Segment 数组，每个 Segment 类似一个带独立 ReentrantLock 的小哈希表，不同 Segment 的写入可并行。JDK 8 起取消 Segment，改为 Node 数组：空桶插入通常使用 CAS，桶内发生竞争时对桶头节点使用 synchronized，并在合适条件下将链表树化为红黑树；扩容还支持多线程协助迁移。Hashtable 则主要通过对方法加同一把监视器锁保护整张表，并发读写竞争更集中。两者都不允许 null 键或值；不能把所有 JDK 版本的 ConcurrentHashMap 都概括成分段锁。',
    scoring_rubric = JSON_ARRAY(
      '说明 JDK 7 及以前的 Segment 分段锁实现',
      '说明 JDK 8 起 Node 数组、CAS 与桶级 synchronized 的实现',
      '提到 JDK 8 的树化或协作扩容等变化',
      '准确比较 Hashtable 的整表监视器锁竞争及版本差异'
    ),
    explain_detail = NULL
WHERE id = 28 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '每个 Thread 可持有一个 ThreadLocalMap，ThreadLocal.set/get 实际操作当前线程的这张表，因此不同线程保存不同值。ThreadLocalMap 是 ThreadLocal 专用的开放寻址哈希表，Entry 的 key 是对 ThreadLocal 的弱引用，value 仍是强引用；它没有通用 HashMap 式的 put/get 公共 API。弱 key 允许 ThreadLocal 实例在无强引用时被回收，但 key 变为 null 后 value 不会立即自动释放，只在部分 set/get/remove 过程中探测并清理过期 Entry。尤其在线程池里线程长期存活，未清理的 value 会长期保留，所以应在任务结束的 finally 中调用 ThreadLocal.remove，而不是把弱引用当作完整防泄漏方案。',
    scoring_rubric = JSON_ARRAY(
      '说明每个 Thread 持有 ThreadLocalMap 及线程隔离原理',
      '说明 Entry 的 key 为弱引用、value 为强引用且采用开放寻址',
      '指出弱 key 不会立即清理 value，过期 Entry 只是机会性清理',
      '指出线程池场景必须在 finally 中 remove'
    ),
    explain_detail = NULL
WHERE id = 140 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'AQS 适合先实现互斥同步器，再配合有界队列和两个 Condition 构造生产者-消费者模型，不能用无参 acquire/release 颠倒生产与消费语义。核心写法是：Sync 继承 AbstractQueuedSynchronizer，重写 tryAcquire(int) 用 compareAndSetState(0, 1) 获取互斥权并 setExclusiveOwnerThread，重写 tryRelease(int) 校验持有者后清除 owner 并 setState(0)；自定义 lock() 调用 acquire(1)，unlock() 调用 release(1)，newCondition() 返回 new ConditionObject()。生产者 lock 后在 while (queue.size() == capacity) 中 notFull.await()，入队后 notEmpty.signal()，最后 finally unlock；消费者同样在 while (queue.isEmpty()) 中 notEmpty.await()，出队后 notFull.signal()。等待必须放在循环中以处理虚假唤醒和条件重新不成立，队列访问必须处于同一互斥同步器保护下。',
    scoring_rubric = JSON_ARRAY(
      '使用真实的 tryAcquire(int)、tryRelease(int)、acquire(1)、release(1) API',
      '用有界队列和 notFull、notEmpty 两个 Condition 描述模型',
      '生产和消费均在 finally 解锁并用 while 检查条件',
      '明确 AQS 在此承担互斥与等待通知协调，而非直接提供业务队列'
    ),
    explain_detail = NULL
WHERE id = 144 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'CompletableFuture 把任务结果和后续 CompletionStage 组织成依赖关系，前序阶段完成后触发依赖阶段。supplyAsync、runAsync 等 Async 方法默认使用 CompletableFuture 的异步执行器：通常是 ForkJoinPool.commonPool()；当 commonPool 的并行度不大于 1 时，实现会使用备用执行机制，这一选择不是根据瞬时负载动态切换，也不能笼统说所有任务都拆成 ForkJoinTask 并行执行。各 Async 方法也有接收 Executor 的重载，IO 任务通常应使用有界、可监控的自定义线程池，避免阻塞公共池。thenApply、thenAccept 等非 Async 回调可能由当前线程或完成前序 Future 的线程执行；对应 Async 版本才再提交到执行器。结果、异常和完成状态由 Future 内部状态传播，不意味着任务会自动拆分成更小的子任务。',
    scoring_rubric = JSON_ARRAY(
      '说明阶段依赖和完成后触发后续阶段的机制',
      '说明 Async 默认通常使用 commonPool 及低并行度备用机制',
      '说明可用 Executor 重载隔离 IO 任务',
      '区分 Async 与非 Async 回调的执行线程，否定自动 ForkJoinTask 拆分'
    ),
    explain_detail = NULL
WHERE id = 152 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '可令线程 T1 先 lock(A)，再请求 lock(B)；线程 T2 先 lock(B)，再请求 lock(A)。当 T1 持有 A、T2 持有 B 后，两者分别等待对方的锁，形成循环等待。该场景同时满足互斥、持有且等待、不可剥夺和循环等待四个死锁必要条件。修复不是简单把两个线程的顺序各自反转，而是让所有线程采用一致的全局加锁顺序，例如都先 A 后 B；也可使用带超时的 tryLock，在失败时释放已持有锁并退避重试，从设计上消除循环等待。',
    scoring_rubric = JSON_ARRAY(
      '给出 T1 持 A 等 B、T2 持 B 等 A 的可复现场景',
      '用互斥、持有且等待、不可剥夺、循环等待解释原因',
      '指出统一加锁顺序或可回退的超时获取等正确修复方式'
    ),
    explain_detail = NULL
WHERE id = 156 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'G1 的并发标记与清理不是按应用空闲时间随意调度。并发标记在 mutator 运行时遍历对象图，并通过 SATB 和写屏障记录并发修改；初始标记和最终标记仍需 STW，最终标记处理剩余 SATB 记录并完成存活信息。清理阶段利用标记结果统计各 Region 的存活数据、识别完全为空的 Region，并确定适合后续 Mixed GC 的老年代候选 Region；部分空 Region 回收可在后续并发清理中完成。主要问题包括并发期间产生浮动垃圾、标记赶不上分配导致并发周期失败或 Full GC、Remark 停顿以及巨型对象造成空间压力。治理应结合 JDK 版本调整堆大小和自适应 IHOP、并发标记线程及 G1ReservePercent，控制巨型对象和分配速率，并用 GC 日志验证，而不是简单增加所谓清理资源。',
    scoring_rubric = JSON_ARRAY(
      '说明并发标记通过 SATB 和写屏障与 mutator 协调',
      '说明清理使用存活信息识别空 Region 和 Mixed GC 候选',
      '指出初始标记、最终标记等 STW 边界',
      '分析浮动垃圾、并发周期失败或巨型对象问题并给出对应治理'
    ),
    explain_detail = NULL
WHERE id = 815 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'happens-before 是 JMM 对可见性和有序性的保证：若 A happens-before B，则 A 的结果对 B 可见，且 A 在 JMM 规则下排在 B 之前；它不只是实际时间上的先后，并可通过传递性组合。常见规则包括：①同一线程内前面的操作 happens-before 后面的操作；②对同一监视器的 unlock happens-before 后续对该监视器的 lock；③对 volatile 变量的写 happens-before 后续对该变量的读；④线程 A 调用 thread.start 前的操作 happens-before 新线程中的操作；⑤线程中的操作 happens-before 其他线程从该线程 join 成功返回后的操作。例如线程 A 先写普通变量 x=1，再写 volatile ready=true；线程 B 读到 ready=true 后读取 x，依据 volatile 规则和传递性可保证看到 x=1。',
    scoring_rubric = JSON_ARRAY(
      '准确说明 happens-before 的可见性、有序性及传递性',
      '给出程序顺序、监视器锁和 volatile 规则',
      '给出 Thread.start 或 Thread.join 规则',
      '用 volatile 写读与普通变量的例子说明可见性传递'
    ),
    explain_detail = NULL
WHERE id = 830 AND type = 'SHORT_ANSWER';

UPDATE question
SET stem = '请简述 JDK 7 及以前 ConcurrentHashMap 的分段锁原理，并说明 JDK 8 起的主要变化。',
    reference_answer = 'JDK 7 及以前的 ConcurrentHashMap 由 Segment 数组组成，每个 Segment 继承 ReentrantLock，并维护一个 HashEntry 表。写入时先定位 Segment，再只锁该 Segment，不同 Segment 的写入可并行；并发度与 Segment 数量相关，但读取通常可借助 volatile 语义避免加锁。JDK 8 起移除了 Segment 结构，改用 Node 数组、空桶 CAS、竞争桶头节点的 synchronized，并在链表长度和表容量满足条件时树化，扩容时可由多线程协作迁移。因此分段锁是旧版本实现，不是 JDK 8 之后 ConcurrentHashMap 的原理。',
    scoring_rubric = JSON_ARRAY(
      '准确描述旧版 Segment 数组及 Segment 内哈希表结构',
      '说明写操作只锁目标 Segment 从而提高不同段间并发度',
      '说明定位 Segment 和并发度与 Segment 数量的关系',
      '说明 JDK 8 起 CAS、桶级 synchronized、树化或协作扩容的变化'
    ),
    explain_detail = NULL
WHERE id = 837 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'ConcurrentHashMap 适合多线程频繁读取和更新同一份键值数据的场景，例如共享计数、按 key 更新的本地缓存或注册表；JDK 8 起通过 CAS 和桶级 synchronized 等机制控制竞争，不能再描述为分段锁。CopyOnWriteArrayList 适合遍历和读取极多、写入很少且希望遍历稳定快照的场景，例如监听器列表：读操作通常无需加锁，迭代器基于创建时的数组快照。它每次修改都复制整个底层数组，写成本为 O(n) 并带来瞬时额外内存，且迭代器不反映之后的修改。因此高并发 Map 不应换成 CopyOnWriteArrayList，频繁写入的大列表也不适合使用它。',
    scoring_rubric = JSON_ARRAY(
      '说明 ConcurrentHashMap 适合共享键值数据的并发读写及现代实现',
      '说明 CopyOnWriteArrayList 适合读多写少和稳定快照遍历',
      '分析写时复制的 O(n) 成本、额外内存及快照语义',
      '给出共享缓存或监听器列表等匹配场景'
    ),
    explain_detail = NULL
WHERE id = 839 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '场景一：线程池或 Web 容器工作线程长期存活，任务把用户、缓存或大对象放入 ThreadLocal，却在正常返回或异常路径中未调用 remove。线程一直持有 ThreadLocalMap，value 又是强引用，于是对象跨任务保留，还可能造成数据串用。场景二：动态创建并丢弃 ThreadLocal 实例后，弱 key 可能被回收，但长期存活线程中的 value 仍留在 key=null 的 Entry 中；过期 Entry 只会在部分后续操作中被机会性清理。重复部署应用时，如果 value 或相关引用还指向旧应用的类，就可能进一步钉住旧 ClassLoader。两类场景的共同修复都是在线程边界用 try-finally remove，并避免无界缓存和跨任务持有上下文。',
    scoring_rubric = JSON_ARRAY(
      '说明长期存活线程中未 remove 导致 value 强引用保留',
      '说明弱 key 回收后 value 仍可残留且清理是机会性的',
      '结合线程池、异常路径或重复部署说明实际泄漏机制',
      '给出任务边界 try-finally remove 的修复'
    ),
    explain_detail = NULL
WHERE id = 942 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '核心机制是把 ThreadLocal 上下文的生命周期严格绑定到一次任务，而不是绑定到线程池线程。可使用统一静态 ThreadLocal 保存上下文，在最外层任务入口设置值，并以 try-finally 保证成功、异常和取消路径都执行 remove；所有提交入口最好通过统一的 Runnable/Callable 装饰器清理，避免个别业务代码遗漏。异步传递上下文时，装饰器应在子任务开始前保存旧值、安装所需上下文，结束后恢复旧值或 remove，不能把父线程引用长期放进任务。弱引用 key 不会自动释放 value，给 value 再包 WeakReference 或修改 initialValue 也不能替代 remove；监控线程池内存和定期清理只能作为兜底，不能成为主要正确性机制。',
    scoring_rubric = JSON_ARRAY(
      '设计任务入口设置、finally remove 的完整生命周期',
      '用统一任务装饰器覆盖正常、异常及线程池提交路径',
      '说明异步上下文传播需要保存并恢复或清理子任务上下文',
      '明确弱引用和 initialValue 不能替代显式清理'
    ),
    explain_detail = NULL
WHERE id = 943 AND type = 'SHORT_ANSWER';

UPDATE question
SET stem = '请解释 AQS 中独占模式（Exclusive）和共享模式（Shared）的概念，并说明 ReentrantLock 使用哪种模式。',
    reference_answer = 'AQS 独占模式表示同一时刻只有一个线程能成功获取同步状态，子类通过 tryAcquire(int) 和 tryRelease(int) 实现获取与释放，ReentrantLock 正是基于独占模式实现的可重入互斥锁。共享模式允许多个线程按同步状态同时获取，子类实现 tryAcquireShared(int) 和 tryReleaseShared(int)，返回值还决定获取结果及是否继续向后传播唤醒；Semaphore、CountDownLatch 的等待机制使用了共享模式。ReentrantReadWriteLock 的读锁是共享模式，写锁是独占模式。ReentrantLock 没有 tryLock(int numThreads)、lock(int numThreads) 这类共享锁 API，其 lock、tryLock 的语义仍是互斥获取。',
    scoring_rubric = JSON_ARRAY(
      '说明独占模式的互斥语义及 tryAcquire、tryRelease',
      '说明共享模式的并发获取语义及 tryAcquireShared、tryReleaseShared',
      '明确 ReentrantLock 属于独占可重入锁',
      '用读锁、写锁或 Semaphore 举例并否定不存在的 ReentrantLock 共享锁 API'
    ),
    explain_detail = NULL
WHERE id = 944 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'CAS 的语义是：仅当同一内存位置的当前值等于期望值时，才原子地写入新值，否则不写入并返回失败。Java 可通过 AtomicInteger、AtomicReference 等原子类使用它，例如 atomicReference.compareAndSet(expected, update) 只有 expected 和 update 两个参数；返回值表示本次更新是否成功。原子类底层依 JDK 版本通过 VarHandle、Unsafe 等访问机制落到处理器的原子比较交换指令，并配合相应的 volatile 内存语义。CAS 失败可由调用方重试，但自旋会消耗 CPU；单个引用从 A 变为 B 又变回 A 还可能产生 ABA 问题，需要版本戳或 AtomicStampedReference 等方案处理。',
    scoring_rubric = JSON_ARRAY(
      '准确说明比较并更新是同一内存位置上的原子操作',
      '正确使用 AtomicReference.compareAndSet(expected, update) 两参数 API',
      '说明返回值及底层 VarHandle、Unsafe 到硬件原子指令的关系',
      '指出自旋成本或 ABA 及版本戳处理'
    ),
    explain_detail = NULL
WHERE id = 970 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'G1 在 JVM 启动时把堆划分为一组等大的 Region，Region 大小由堆大小和 G1HeapRegionSize 等设置确定，运行中不会改变 Region 的物理大小。每个 Region 可承担 Eden、Survivor、Old 等角色，巨型对象可占用一个或多个连续 Humongous Region。回收时 G1 根据并发标记得到的存活数据、回收收益和停顿预测选择收集集合，把仍需保留的对象复制到空闲 Region，再整体释放原 Region，因而不必每次回收整个老年代。这样可以提高空间利用和停顿可预测性，但不能保证完全避免碎片，巨型对象的连续空间需求仍可能导致布局压力。',
    scoring_rubric = JSON_ARRAY(
      '说明等大 Region 及启动时确定、运行中不改变大小',
      '说明 Region 可承担不同分代角色及 Humongous Region',
      '说明按存活收益和停顿目标选择收集集合并复制回收',
      '说明减少整堆回收但不保证完全消除碎片'
    ),
    explain_detail = NULL
WHERE id = 2203 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '应设计统一的任务边界清理机制：设置 ThreadLocal 后在最外层 try-finally 中调用 remove，确保业务异常时同样清理。在线程池场景，可通过自定义 Runnable/Callable 包装器或任务装饰器在任务执行后统一 remove，避免依赖每个开发者手工记忆；异步上下文传播还要在子任务结束时恢复原上下文。initialValue 只负责首次访问时初始化，不存在 setInitialValue 清理机制，也不能缩短已设置 value 的生命周期。缩短线程寿命、监控内存可作为辅助，但不能替代 remove，弱引用 key 同样不会自动释放强引用 value。',
    scoring_rubric = JSON_ARRAY(
      '给出 try-finally remove 的核心清理机制',
      '设计线程池任务包装器统一处理异常和清理',
      '说明异步传播的恢复或清理要求',
      '明确 initialValue、弱 key 和线程监控不能替代 remove'
    ),
    explain_detail = NULL
WHERE id = 2464 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '监控指标应包括 getActiveCount、getPoolSize、getLargestPoolSize、getQueue().size、getCompletedTaskCount、任务执行耗时分布，以及在 RejectedExecutionHandler 中统计的拒绝次数；已完成数等累计值应计算速率，并同时观察队列增长趋势。可用定时采集和 Micrometer Gauge、Timer、Counter 接入 Prometheus，在活跃线程长期接近上限且队列持续增长、拒绝率上升或 P99 超时告警。ThreadPoolExecutor 可通过 setCorePoolSize、setMaximumPoolSize、setKeepAliveTime 动态调整，配置中心回调必须校验 core≤max 并注意顺序：同时增大时先提高 maximum 再提高 core，同时减小时先降低 core 再降低 maximum。标准工作队列容量通常不能原地动态修改，重建执行器时要停止接收新任务、平滑等待旧任务完成并迁移新提交，不能简单丢弃队列任务。',
    scoring_rubric = JSON_ARRAY(
      '列出线程数、队列、完成量、拒绝率和耗时等核心指标及真实 API',
      '说明 Micrometer、Prometheus 采集和基于趋势的告警',
      '说明动态 setter 的参数约束及增大、减小时的不同调用顺序',
      '指出标准队列容量不可直接调整并给出平滑重建思路'
    ),
    explain_detail = NULL
WHERE id = 2803 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '优化 ConcurrentHashMap 应先保证 key 的 equals/hashCode 正确且分布均匀，并按预期规模合理预设容量，减少频繁扩容；loadFactor 和旧式 concurrencyLevel 不应凭经验随意调大。JDK 8 起没有 Segment，空桶 CAS 和竞争桶的 synchronized 才是主要并发机制，读取通常无需阻塞。批量派生值可根据语义使用 compute、computeIfAbsent 或 merge 保证单 key 计算的原子性，但计算函数应短小且避免递归修改同一 Map。避免 null 键值是 API 约束，不是性能优化手段。若系统是真正的缓存，还需额外设计 TTL、容量上限和淘汰策略，因为 ConcurrentHashMap 本身不提供完整缓存过期与 eviction。',
    scoring_rubric = JSON_ARRAY(
      '说明 hash 分布和合理预分配容量以减少竞争与扩容',
      '使用 JDK 8 起的 CAS 和桶级 synchronized，而非分段锁',
      '合理使用 compute、merge 等单 key 原子操作并限制计算开销',
      '区分 Map 与完整缓存，补充 TTL 或淘汰设计'
    ),
    explain_detail = NULL
WHERE id = 3945 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '类文件本身不保存线上方法调用次数或执行时间，因此不能只反编译 class 就定位性能热点。应先用 JFR、async-profiler、JProfiler 等采集 CPU、墙钟、锁竞争和分配 profile，定位热点方法及调用栈；再用 javap -c -p -v 或 ASM 检查对应 class 的字节码、常量池、行号表、泛型签名和实际生成的装箱、同步、字符串拼接等指令。需要精确关联时，将 profiler 中的方法、字节码位置或行号与 class 文件及源码版本对应，确认线上加载的确实是该构建产物。内存泄漏则应结合堆转储和引用链分析，字段表只能说明字段结构，不能证明对象是否泄漏；最后通过基准和再次 profiling 验证优化。',
    scoring_rubric = JSON_ARRAY(
      '明确 class 文件不包含运行时调用次数和耗时',
      '先用 JFR 或 profiler 定位运行时热点和调用栈',
      '用 javap 或 ASM 分析字节码并与行号、构建版本关联',
      '说明堆转储用于泄漏分析并通过基准或再次 profiling 验证'
    ),
    explain_detail = NULL
WHERE id = 4055 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '常见的 G1 并发标记周期可概括为四步：①初始标记（Initial Mark，STW）：标记 GC Roots 直接可达对象，通常借助一次年轻代 GC 完成；②并发标记（Concurrent Mark）：与应用线程并发遍历对象图，SATB 和写屏障记录并发期间的变化，部分实现还单独列出并发根区域扫描；③最终标记（Remark，STW）：处理剩余 SATB 记录并完成标记，确保存活信息一致；④清理（Cleanup）：根据标记结果统计 Region 存活情况、识别空 Region，并为后续 Mixed GC 选择老年代候选，清理并非全部并发。所谓“炮弹标记”不是 G1 阶段。并发标记周期只负责识别和准备，真正的 Mixed GC 回收通常在其后执行。',
    scoring_rubric = JSON_ARRAY(
      '准确说明初始标记的作用和 STW 特点',
      '准确说明并发遍历及 SATB、写屏障的作用',
      '准确说明最终标记处理并发期间变化且需要 STW',
      '准确说明清理统计 Region 并为 Mixed GC 做准备，且不存在炮弹标记'
    ),
    explain_detail = NULL
WHERE id = 4864 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'SynchronousQueue 是容量为零的直接交接队列，put 必须等待对应 take，offer 只有存在匹配的消费者时才成功，它不缓存任务。用于 ThreadPoolExecutor 时，如果当前线程数不足 core 会先创建核心线程；达到 core 后，offer 无法交接就会继续创建线程直到 maximum，达到 maximum 后仍无法交接则执行拒绝策略，而不是把任务排队。优势是省去队列存储和排队等待，能把任务直接交给可用线程，适合配合有界 maximum 做直接交接；代价是突发流量会推动更多线程创建或更快触发拒绝，上下文切换反而可能增加。ArrayBlockingQueue 或 LinkedBlockingQueue 能缓冲任务、削峰，但会引入排队延迟，且无界队列还可能造成内存压力。它并不保证每个任务都由单独线程执行。',
    scoring_rubric = JSON_ARRAY(
      '说明零容量及生产者与消费者直接交接语义',
      '准确说明其在 core、maximum 和拒绝策略中的线程池行为',
      '分析免排队和少存储的优势及突发下扩线程或拒绝的代价',
      '与有界或无界缓冲队列比较并否定每任务必独立线程'
    ),
    explain_detail = NULL
WHERE id = 4875 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '两种模式都基于 AQS 的 int state 和等待队列，区别在获取语义和需要子类实现的模板方法。独占模式一次只允许一个线程获取，子类实现 tryAcquire(int)、tryRelease(int)，ReentrantLock 会在 state 中记录重入次数并配合独占持有者。共享模式允许多个线程根据剩余许可或状态同时获取，子类实现 tryAcquireShared(int)、tryReleaseShared(int)，获取结果的返回值还用于决定是否向后续共享节点传播唤醒；Semaphore 和 CountDownLatch 的共享等待是典型例子。共享模式不需要由 AQS 自动维护“所有持锁线程集合”，Semaphore 可用 state 表示许可数，CountDownLatch 可表示计数。ReentrantReadWriteLock 则把读锁实现为共享、写锁实现为独占。',
    scoring_rubric = JSON_ARRAY(
      '说明两种模式均使用 AQS state 和等待队列但获取语义不同',
      '对应独占模式的 tryAcquire、tryRelease 与 ReentrantLock',
      '对应共享模式的 tryAcquireShared、tryReleaseShared 及传播唤醒',
      '给出 Semaphore、CountDownLatch 或读写锁例子并否定自动线程集合'
    ),
    explain_detail = NULL
WHERE id = 4965 AND type = 'SHORT_ANSWER';

UPDATE question
SET stem = '为什么单次 CAS 能保证一个变量的比较并更新原子性，却仍可能无法保证一段业务操作的整体原子性？请举例说明。',
    reference_answer = 'CAS 保证的是单个内存位置“比较期望值并写入新值”这一过程不可被拆成两次普通读写，并不保证由多条语句组成的业务操作整体原子。例如先 compareAndSet 更新余额，再更新订单状态，两次 CAS 之间另一线程可以运行，第二次也可能失败，因而余额与订单状态的一致性需要额外协调；检查两个变量再分别更新，也无法保证多变量不变量。即使只更新一个变量，compareAndSet 返回 false 也是竞争下的正常结果，调用方必须重试或处理失败。ABA 则是另一个逻辑问题：值从 A 到 B 再回到 A 后 CAS 仍可能成功，但中间历史已改变。复合操作应使用互斥锁、把相关状态封装为不可变对象后用单个 AtomicReference 整体替换，或采用数据库事务等机制；需要识别历史时可加版本号或使用 AtomicStampedReference。',
    scoring_rubric = JSON_ARRAY(
      '明确 CAS 只保证单内存位置比较并更新的原子性',
      '用多步更新或多变量不变量说明整体业务不具原子性',
      '区分 CAS 竞争失败与原子性失效，并说明 ABA 是逻辑问题',
      '给出锁、不可变状态单引用替换、事务或版本戳等方案'
    ),
    explain_detail = NULL
WHERE id = 4971 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '线程池线程会被反复复用，不能依靠任务或请求结束自动清空 ThreadLocal。应在每次任务的最外层设置上下文后用 try-finally 调用 remove，确保正常返回、异常和取消路径都清理；最好在统一提交入口用 Runnable/Callable 装饰器完成清理，防止遗漏和跨任务数据污染。initialValue 仅用于首次 get 时创建初始值，不会在新任务到来时自动重置，也不能防止泄漏。若需要异步传递上下文，应在子任务开始时安装，结束时恢复旧值或 remove；线程终止和内存监控只能作为辅助措施。',
    scoring_rubric = JSON_ARRAY(
      '指出线程复用使 ThreadLocal 值不会随任务自动清理',
      '给出任务最外层 try-finally remove 及统一装饰器',
      '明确 initialValue 不负责重置或清理',
      '说明异步传播后的恢复或 remove 要求'
    ),
    explain_detail = NULL
WHERE id = 4978 AND type = 'SHORT_ANSWER';

-- MySQL、Redis 与数据库工程
UPDATE question
SET reference_answer = '哈希冲突与扩容是两个问题：Redis 字典用链地址法处理同桶冲突，是否扩容主要由负载因子和内部条件决定，而不是每发生一次冲突就扩容。扩容时分配更大的 ht[1]，进入渐进式 rehash，旧表 ht[0] 与新表 ht[1] 会暂时并存；rehashidx 记录迁移进度，每次增删改查等字典操作可顺带迁移少量桶，服务器也可在周期任务中主动推进，避免一次性搬迁造成长停顿。迁移期间查找可能需要检查两张表，新插入进入新表；全部桶迁移完后释放旧表并恢复单表状态。桶位置会按新容量重新计算索引，这不叫“双散列扩容”。',
    scoring_rubric = JSON_ARRAY(
      '区分链地址法解决冲突与负载因子触发扩容',
      '说明 ht[0]、ht[1] 双表及 rehashidx 渐进迁移',
      '说明操作顺带迁移和周期任务推进可避免长停顿',
      '说明迁移期间双表查找、新表写入及完成后的切换'
    ),
    explain_detail = NULL
WHERE id = 32 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'MySQL 的锁行为取决于存储引擎。InnoDB 行锁实际上锁在索引记录上，并可配合间隙锁、Next-Key Lock 锁定范围；它只影响冲突操作，适合高并发、短事务的小范围读写。若更新没有有效索引，扫描和加锁范围可能显著扩大，不能简单理解成始终只锁业务上的一行。表锁以整张表为粒度，开销小但并发冲突范围大，适用于全表批量维护或仍使用表锁的引擎等场景；InnoDB 还使用意向表锁协调表级与行级锁，DDL 的元数据锁又是另一概念。插入操作并不天然适合表锁，普通 InnoDB 插入主要使用行级及相关锁。',
    scoring_rubric = JSON_ARRAY(
      '说明 InnoDB 行锁作用于索引记录及并发适用场景',
      '说明无有效索引时加锁范围可能扩大',
      '说明表锁粒度、开销和批量维护等适用场景',
      '区分意向表锁或元数据锁并否定插入天然使用表锁'
    ),
    explain_detail = NULL
WHERE id = 34 AND type = 'SHORT_ANSWER';

UPDATE question
SET stem = '什么是 MVCC？MySQL InnoDB 中是如何实现 MVCC 的？',
    reference_answer = 'MVCC（多版本并发控制）让一致性读取根据事务快照访问合适的历史版本，从而减少读写互相阻塞。MySQL 这里应限定为 InnoDB：聚簇索引记录包含 DB_TRX_ID 和 DB_ROLL_PTR 等隐藏字段，前者标识最近修改事务，后者指向用于构造旧版本的 undo log；修改产生的 undo 记录把各历史版本串成版本链。Read View 根据创建时的事务 ID、活跃事务集合等判断版本可见性，不可见时沿版本链回溯。READ COMMITTED 通常每条一致性读语句新建 Read View，REPEATABLE READ 通常在事务第一次一致性读时建立并复用。当前读和写操作读取当前最新版本而非 Read View 历史快照，其中也包括本事务已经做出的未提交修改，并按语义进行必要的锁处理，不能把所有 SELECT 都理解为快照读。',
    scoring_rubric = JSON_ARRAY(
      '说明 MVCC 的快照读和减少读写阻塞作用',
      '准确说明 InnoDB 的 DB_TRX_ID、DB_ROLL_PTR 与 undo 版本链',
      '说明 Read View 可见性判断和不可见时回溯旧版本',
      '区分 RC、RR 的 Read View 创建时机及快照读与当前读'
    ),
    explain_detail = NULL
WHERE id = 40 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'Redis 的过期删除主要是惰性删除与主动定期清理的组合，并不存在为每个 key 默认创建一个定时器的通用策略。惰性删除是在访问 key 时检查其过期时间，已过期则按版本和场景执行删除或逻辑过期处理；它不为长期无人访问的 key 消耗访问路径上的检查成本，实现简单，但不能保证过期内存立即释放。主动定期清理会在受限的时间和 CPU 预算内分批抽样带有过期时间的 key 并删除过期项，以弥补惰性删除的不足。因此选择组合策略是在 CPU 开销、过期删除及时性和内存占用之间折中，而不是为了“从数据库重新加载缓存”。',
    scoring_rubric = JSON_ARRAY(
      '准确说明惰性删除在访问时检查并处理过期 key',
      '准确说明主动定期清理的分批、限量抽样机制',
      '分析组合策略在 CPU、及时性和内存之间的折中',
      '否定每 key 默认定时器及访问过期即从数据库重载的说法'
    ),
    explain_detail = NULL
WHERE id = 44 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'MySQL binlog 有 STATEMENT、ROW、MIXED 三种格式。STATEMENT 记录产生数据变化的 SQL 语句，日志通常较小，但非确定性函数、依赖上下文的语句等可能在重放时产生不一致风险。ROW 记录行级变更事件及相关行镜像，能精确表达实际数据变化，适合可靠复制和变更数据捕获，但批量更新可能产生更大日志。MIXED 通常按语句记录，在 MySQL 判断语句格式不安全或不适合时改用行格式。ROW 并不意味着复制永远没有延迟或冲突，格式选择仍需结合一致性要求、日志容量、网络和下游消费能力评估。',
    scoring_rubric = JSON_ARRAY(
      '完整列出 STATEMENT、ROW、MIXED 三种格式',
      '说明 STATEMENT 的日志优势和非确定性风险',
      '说明 ROW 的行镜像、精确性和日志体积取舍',
      '说明 MIXED 的切换逻辑且不把 ROW 等同于绝对一致'
    ),
    explain_detail = NULL
WHERE id = 158 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '分库分表是把数据拆到多个数据库、schema 或表中，以突破单机容量、写入吞吐和运维边界。垂直拆分按业务域拆库，或按字段访问特征把一张宽表拆成多张表；水平拆分则保持相同逻辑表结构，按用户 ID、租户 ID 等分片键把不同行分布到不同库表，常配合取模、范围或一致性路由。应用包括超大数据量订单、消息和多租户系统。代价是分片键选择直接影响热点与扩展性，跨分片 JOIN、聚合、分页、全局 ID、分布式事务和在线扩缩容都更复杂，因此应先评估索引、归档、读写分离等更简单的方案。',
    scoring_rubric = JSON_ARRAY(
      '说明分库分表解决容量和吞吐瓶颈的目标',
      '准确区分按业务或字段的垂直拆分',
      '准确说明按行和分片键的水平拆分及路由',
      '分析跨分片查询、事务、全局 ID 和扩缩容代价'
    ),
    explain_detail = NULL
WHERE id = 160 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '主从复制和读写分离只能缩小不一致窗口，不能把异步复制变成强一致。应持续监控复制线程状态、GTID 或位点进度、网络和实际应用延迟，通过提升网络与磁盘能力、并行复制和减少大事务降低滞后。对“写后立刻读”等请求可路由主库，或等待指定 GTID 在目标副本应用后再读；半同步复制只要求副本确认收到相关日志，通常不代表已应用，因此仍有可见性窗口。延迟复制用于误操作恢复等目的，不能用来减少复制延迟。故障切换应选择数据最新的健康副本并处理未复制事务，必要时限制写入；PXC 是另一种同步多节点数据库方案，不是通用的 MHA 式故障转移工具。',
    scoring_rubric = JSON_ARRAY(
      '给出复制状态、位点或 GTID 和应用延迟监控',
      '通过网络、并行复制和拆分大事务降低延迟',
      '用主库读或等待 GTID 解决写后读一致性',
      '准确说明半同步只确认接收且延迟复制不是降延迟方案',
      '说明故障切换的数据最新性和未复制事务处理'
    ),
    explain_detail = NULL
WHERE id = 165 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'Redis 事务由 MULTI、EXEC 等命令组成，客户端也可先用 WATCH 监视 key。MULTI 后命令进入队列，EXEC 时按顺序执行，执行期间不会交错执行其他客户端命令；WATCH 发现被监视 key 在 EXEC 前发生变化时可放弃本次事务。Redis 事务不提供关系数据库式的完整 ACID：命令入队时若出现未知命令、参数个数等错误，EXEC 会拒绝整组命令；但 EXEC 后某条命令发生运行时错误，已执行命令不会回滚，后续命令通常仍继续。持久性取决于 RDB、AOF 及其刷盘配置，不能由事务本身保证。',
    scoring_rubric = JSON_ARRAY(
      '说明 MULTI 排队、EXEC 顺序执行及不交错特性',
      '说明 WATCH 的乐观检查和放弃事务机制',
      '区分子命令入队错误与 EXEC 后运行时错误且无回滚',
      '否定完整 ACID 并说明持久性依赖持久化配置'
    ),
    explain_detail = NULL
WHERE id = 166 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'Redis 大 Key 没有统一的 1MB 判定线，通常指 String 的字节数很大，或 Hash、List、Set、Sorted Set 的元素数量或总编码体积很大；阈值应根据实例内存、网络带宽、命令复杂度和延迟目标设定。它会造成命令执行和网络传输耗时升高、主线程阻塞、内存碎片和扩容压力，并在过期、淘汰、主从同步或 Cluster 槽迁移时放大停顿与带宽消耗。可用 redis-cli --bigkeys、MEMORY USAGE 和渐进扫描辅助发现，再结合业务拆分 key、压缩或降低单个集合规模；删除优先评估 UNLINK 或分批处理，避免在高峰对超大对象直接 DEL。',
    scoring_rubric = JSON_ARRAY(
      '按 String 字节数或集合规模定义大 Key 且不设统一 1MB 阈值',
      '说明 CPU、网络、主线程延迟及内存影响',
      '说明过期淘汰、复制或槽迁移时的放大影响',
      '给出发现、拆分及 UNLINK 或分批删除的治理方式'
    ),
    explain_detail = NULL
WHERE id = 175 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'B+ 树非叶子层保存路由键，叶子层按键有序并相连，具有较高扇出，既适合等值查找，也适合范围扫描和有序访问。设计索引时应让等值条件、范围条件和 ORDER BY/GROUP BY 尽量符合联合索引的最左前缀与排序顺序，例如 user_id 等值、created_at 范围通常可评估 (user_id, created_at)。覆盖索引可减少回表，但应控制索引宽度和写入成本；对索引列做函数计算、隐式类型转换或不匹配的前缀条件可能破坏有效使用。范围查询是 B+ 树的优势，不应笼统避免。还需通过 EXPLAIN 或 EXPLAIN ANALYZE 检查实际访问路径、扫描行数和排序，维护统计信息，而不是把定期重建索引当作通用提效手段。',
    scoring_rubric = JSON_ARRAY(
      '说明 B+ 树高扇出、叶子有序及等值和范围查询优势',
      '用联合索引最左前缀、范围和排序规则设计索引',
      '说明覆盖索引减少回表及宽度、写放大取舍',
      '用 EXPLAIN 验证并纠正避免范围查询和盲目重建索引'
    ),
    explain_detail = NULL
WHERE id = 836 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'RDB 提供时间点快照，适合备份和较快恢复，但两次快照之间的数据可能丢失，生成快照还涉及 fork、写时复制和磁盘 IO。AOF 记录写命令，appendfsync always 的持久性更强但同步写开销大，everysec 通常是性能与丢失窗口的折中，正常故障场景下最多可能丢失约一秒数据，no 则把刷盘时机更多交给操作系统。aof-rewrite-percentage 和 aof-rewrite-min-size 控制 AOF 重写触发与文件增长，不等于 appendfsync 刷盘频率。可根据目标选择 RDB、AOF everysec 或两者结合，并监控 fork 延迟、刷盘、重写和磁盘水位；持久化不能代替异地备份，复制也不能代替备份。',
    scoring_rubric = JSON_ARRAY(
      '说明 RDB 快照、恢复优势及丢失窗口和 fork 成本',
      '比较 AOF always、everysec、no 的持久性与性能',
      '区分 AOF 重写参数和 appendfsync 刷盘策略',
      '给出监控、组合持久化和独立备份的工程措施'
    ),
    explain_detail = NULL
WHERE id = 845 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'InnoDB 聚簇索引记录使用 DB_TRX_ID 标识最近修改它的事务，DB_ROLL_PTR 指向 undo 信息；更新时保留可用于重建旧值的 undo log，读取可沿 DB_ROLL_PTR 形成的版本链逐级回溯，而不是依靠简单的创建、删除时间戳。Read View 在创建时记录事务 ID 边界和活跃事务集合，当前记录不可见时，事务根据可见性规则寻找版本链中第一个可见版本。REPEATABLE READ 通常复用第一次一致性读建立的 Read View，READ COMMITTED 每条语句重新建立，因此同一事务内的快照结果不同。修改和 SELECT ... FOR UPDATE 等当前读针对最新记录并进行必要的锁处理，并非任意修改某个历史版本；undo 同时服务于回滚和 MVCC。',
    scoring_rubric = JSON_ARRAY(
      '准确说明 DB_TRX_ID、DB_ROLL_PTR 和 undo 版本链',
      '说明 Read View 判断及沿链寻找首个可见版本',
      '比较 RR 与 RC 的 Read View 复用和重建时机',
      '区分快照读、当前读和修改，并说明 undo 同时支持回滚'
    ),
    explain_detail = NULL
WHERE id = 847 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '必须区分错误发生阶段。MULTI 后命令入队时，如果命令不存在、参数个数错误等导致入队失败，事务会被标记为错误，EXEC 通常以 EXECABORT 失败，整组命令都不会执行。如果已经成功进入 EXEC，某条命令因对错误类型执行 INCR 等发生运行时错误，则只有该命令报错，之前已执行的命令不会回滚，后面的命令通常仍继续执行。若使用 WATCH 且被监视 key 在 EXEC 前变化，EXEC 会放弃事务。因此 Redis 事务的顺序、不交错执行不等于运行时错误自动回滚。',
    scoring_rubric = JSON_ARRAY(
      '说明入队阶段错误会使 EXEC 放弃整组命令',
      '说明 EXEC 后运行时错误不影响其他命令继续且无回滚',
      '补充 WATCH 冲突时放弃事务并区分原子性与回滚'
    ),
    explain_detail = NULL
WHERE id = 964 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '若题意是 SET key1 value1 在 EXEC 之后发生真正的运行时错误，Redis 只让这条 SET 失败，不会回滚它之前的效果，也不会因此中断整组事务；SET key2 value2 和 INCR key3 通常仍按顺序继续执行，其中 INCR 还可能因 key3 不是整数而单独报错。如果 SET 的错误发生在 MULTI 后的命令入队阶段，例如未知命令或参数个数错误，则 EXEC 会拒绝整个事务，三条命令都不执行。因此不能只凭“发生错误”断言后续命令停止，必须先判断是入队错误还是 EXEC 后运行时错误。',
    scoring_rubric = JSON_ARRAY(
      '按 EXEC 后运行时错误回答仅当前命令失败',
      '说明 SET key2 和 INCR key3 通常继续且不会回滚',
      '补充入队错误时 EXEC 整组放弃的不同行为'
    ),
    explain_detail = NULL
WHERE id = 965 AND type = 'SHORT_ANSWER';

UPDATE question
SET stem = '在同一 Redis 实例中，如何利用 Lua 脚本保证两个更新之间不插入其他客户端命令？脚本运行错误是否会自动回滚？请给出场景和实现。',
    reference_answer = '例如要同时更新库存 key 和订单状态 key，可在同一 Redis 实例执行 EVAL：先用 redis.call 校验库存和状态，再依次 SET 或 DECRBY 两个 key。脚本执行期间 Redis 不会交错执行其他客户端命令，因此两个更新之间不会插入其他客户端操作，无需再用 MULTI/EXEC 包裹 EVAL。示例逻辑为：local stock=tonumber(redis.call("GET", KEYS[1])); if not stock or stock<1 then return 0 end; redis.call("DECRBY",KEYS[1],1); redis.call("SET",KEYS[2],ARGV[1]); return 1。这里的原子性是执行隔离，不是关系数据库式回滚；若第二条命令发生运行时错误，第一条 DECRBY 的效果不会自动撤销。应先校验类型和条件以尽量减少运行错误，真正要求跨资源全成全败时需要事务、补偿或对账。Redis Cluster 中脚本涉及的 key 必须位于同一 slot，可用相同 hash tag 路由。',
    scoring_rubric = JSON_ARRAY(
      '给出同一实例中 EVAL 校验并更新两个 key 的具体场景',
      '说明脚本期间不交错执行其他客户端命令且无需 MULTI',
      '明确运行错误不会回滚已执行写操作',
      '给出前置校验、补偿边界及 Cluster 同 slot 前提'
    ),
    explain_detail = NULL
WHERE id = 966 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'Redis Cluster 把键空间固定划分为 16384 个哈希槽。普通 key 使用 CRC16(key) mod 16384 得到槽号；若包含有效 hash tag，例如 order:{42}:detail，则只对花括号中的 42 计算，以便把相关 key 放到同一槽。集群把槽的子集（通常按区间管理）分配给不同主节点，具体区间由集群拓扑和 resharding 决定，不是每个节点固定负责 8192 个槽；只有两主节点且均分时才可能各负责约 8192 个。节点通过集群总线维护槽映射，客户端可按 MOVED、ASK 等重定向更新路由，扩缩容时以槽为单位迁移数据。',
    scoring_rubric = JSON_ARRAY(
      '说明固定 16384 个槽及 CRC16 取模计算',
      '说明 hash tag 只计算花括号内容',
      '说明槽区间按拓扑分配而非每节点固定 8192',
      '说明以槽迁移扩缩容及客户端路由更新'
    ),
    explain_detail = NULL
WHERE id = 976 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '在 InnoDB 的 REPEATABLE READ 下，带锁的范围当前读通常使用 Next-Key Lock，即索引记录锁加其前方间隙锁；纯间隙锁只锁索引记录之间的间隙。被锁范围内，其他事务插入新索引记录会被阻塞，从而避免同一事务后续当前读出现新行。精确等值查询命中唯一索引时通常可退化为记录锁，非唯一等值或范围扫描才更涉及间隙和 Next-Key Lock。普通一致性快照读通过 Read View 看到固定快照，不需要为每次快照读加间隙锁；READ COMMITTED 下间隙锁通常大幅减少，不能把所有隔离级别、所有 SELECT 都描述为默认加间隙锁。',
    scoring_rubric = JSON_ARRAY(
      '区分间隙锁、记录锁和 Next-Key Lock',
      '说明 RR 范围当前读通过阻止间隙插入避免幻读',
      '说明唯一索引精确等值查询的锁退化',
      '区分 MVCC 快照读与当前读及隔离级别差异'
    ),
    explain_detail = NULL
WHERE id = 2235 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '以 InnoDB 为例，READ COMMITTED 在每条一致性读语句开始时生成新的 Read View，因此可看到其他事务在语句之间提交的新版本；REPEATABLE READ 通常在事务第一次一致性读时生成 Read View，并在该事务后续快照读中复用，所以同一事务反复读取同一快照，避免不可重复读。两者都不会读取未提交版本。REPEATABLE READ 的快照读通过同一 Read View 防止快照内幻行，带锁当前读则通过 Next-Key Lock 等限制范围插入；READ COMMITTED 通常没有同样的间隙锁保障。性能差异来自快照和加锁行为及工作负载，不能简单归因于“RR 建快照所以更慢”。',
    scoring_rubric = JSON_ARRAY(
      '说明 RC 每条一致性读语句创建新 Read View',
      '说明 RR 首次一致性读创建并复用 Read View',
      '比较已提交变化、不可重复读及快照可见性',
      '说明 RR 当前读的 Next-Key Lock 与 RC 间隙锁差异，避免笼统性能结论'
    ),
    explain_detail = NULL
WHERE id = 2236 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'Using temporary 表示 MySQL 为处理中间结果使用内部临时表，常见于某些 GROUP BY、DISTINCT、UNION 或子查询；它不必然表示排序，也不必然落盘，内部临时表可能先在内存中，超过限制或使用不适合内存的内容时才按版本和引擎规则转到磁盘。Using filesort 表示优化器需要额外的排序阶段来产生所需顺序，filesort 是排序算法名称，不表示一定把结果写入磁盘文件；小结果可在内存排序，索引已经提供顺序时可避免。两者都可能增加 CPU、内存和 IO，但不一定就是错误。应结合 EXPLAIN ANALYZE 的实际耗时和行数，通过满足最左前缀及排序顺序的联合索引、减少返回列或重写查询优化。',
    scoring_rubric = JSON_ARRAY(
      '说明 Using temporary 是内部临时表及常见触发操作',
      '说明临时表不必然排序或落盘',
      '说明 Using filesort 是额外排序而非必然磁盘文件',
      '给出用执行计划和联合索引评估优化的方式'
    ),
    explain_detail = NULL
WHERE id = 2490 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'Redo Log 是 InnoDB 的预写日志，记录数据页修改所需的恢复信息。事务先产生并保护 redo，数据页可在之后异步刷盘；在 innodb_flush_log_at_trx_commit=1 等严格配置下，提交时 redo 刷盘保证已提交修改可在崩溃后重放，从而提供持久性。Undo Log 保存构造旧版本所需的信息，用于事务失败或主动回滚时撤销修改，也为 MVCC 提供历史版本；undo 所在页的修改同样由 redo 保护。崩溃恢复会结合 redo、事务状态及与 binlog 的提交协调重做应保留的修改，并利用 undo 处理未提交事务，而不是“先写 redo、执行事务、最后才把 undo 落盘”的固定三步。',
    scoring_rubric = JSON_ARRAY(
      '说明 redo 的预写日志作用及数据页延迟刷盘',
      '说明严格刷盘配置下 redo 提供提交持久性和崩溃重放',
      '说明 undo 支持回滚与 MVCC 且自身也受 redo 保护',
      '说明恢复结合事务状态处理未提交修改，否定错误固定顺序'
    ),
    explain_detail = NULL
WHERE id = 2495 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '首先应监控复制延迟和位点或 GTID 差距，避免大事务并利用并行复制、稳定网络和足够磁盘吞吐降低新不一致。binlog_format=ROW 可减少部分非确定性 SQL 在语句重放时的偏差，但不能防止延迟或人工直接写副本。半同步复制通常只保证至少一个副本确认收到日志，不等于已经应用，写后强一致读取仍需读主库或等待目标副本应用指定 GTID。定期用 pt-table-checksum 等工具做数据校验，并在受控流程中修复差异；只比较 binlog 偏移量不能证明数据一致。故障切换时选择数据最新且健康的副本，避免把缺失事务的节点直接提升为主。',
    scoring_rubric = JSON_ARRAY(
      '说明 ROW 的作用边界及复制延迟治理',
      '准确说明半同步确认接收而非应用',
      '用主库读或等待 GTID 处理写后读一致性',
      '使用真实数据校验和受控修复，并选择最新副本切换'
    ),
    explain_detail = NULL
WHERE id = 2509 AND type = 'SHORT_ANSWER';

UPDATE question
SET stem = '举例说明如何在同一 Redis 实例中使用 Lua 脚本保证两个更新之间不插入其他命令，以及脚本运行错误时会发生什么。',
    reference_answer = '以账户 A 向账户 B 转账为例，可在同一实例执行一个 Lua 脚本：local amount=tonumber(ARGV[1]); local balance=tonumber(redis.call("GET",KEYS[1])); if not amount or amount<=0 or not balance or balance<amount then return 0 end; redis.call("DECRBY",KEYS[1],amount); redis.call("INCRBY",KEYS[2],amount); return 1。EVAL 执行期间其他客户端命令不会插入这两个更新之间，所以检查与两次更新构成一个隔离的执行单元，不需要额外 MULTI/EXEC。若 INCRBY 在 DECRBY 成功后发生运行时错误，脚本会报错退出，但 DECRBY 不会自动回滚，因此不能宣称任何错误下都同时成功或同时失败。应先检查两个 key 的类型和余额，必要时配合补偿；Cluster 模式还必须让两个 key 通过相同 hash tag 落在同一 slot。',
    scoring_rubric = JSON_ARRAY(
      '给出 Lua 校验金额为正、余额及账户值合法并执行两个真实 Redis 命令的例子',
      '说明 EVAL 的执行隔离且不需要 MULTI/EXEC',
      '明确运行错误后已执行写操作不回滚',
      '说明前置校验、补偿和 Cluster 同 slot 前提'
    ),
    explain_detail = NULL
WHERE id = 2530 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '如果查询条件是 user_id 等值、order_date 范围，通常优先评估联合索引 (user_id, order_date)，让等值列先定位用户，再沿有序叶子扫描日期范围；若两列都是等值，顺序可更多结合选择性和其他查询。只选必要列，并评估把频繁返回列纳入覆盖索引以减少回表，但不能为过宽索引牺牲全部写入性能。使用 EXPLAIN ANALYZE 对比扫描行数、实际耗时、缓冲命中和排序，更新统计信息，并用键集分页等方式替代深分页。分区只有在查询能按 order_date 等键有效裁剪时才可能获益，EXPLAIN PARTITIONS 用于查看分区访问而不是自动优化分片。缓冲池等参数应依据实例内存、工作集和监控调整，不能替代索引与 SQL 优化。',
    scoring_rubric = JSON_ARRAY(
      '根据 user_id 等值和 order_date 范围选择正确联合索引顺序',
      '评估覆盖索引、减少回表和写入成本',
      '用 EXPLAIN ANALYZE、统计信息和实际行数验证方案',
      '说明分区裁剪和参数调整的前提，不把 EXPLAIN PARTITIONS 当优化器'
    ),
    explain_detail = NULL
WHERE id = 4089 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '优先通过 binlog_expire_logs_seconds 设置满足恢复目标和副本延迟的保留时间，让 MySQL 自动清理已过期且不再需要的 binlog；max_binlog_size 控制单个文件滚动，binlog_cache_size 与保留时间无关。手工清理前应先备份或归档必要日志，确认所有副本、CDC 消费端和最近恢复点都不再需要，再用 PURGE BINARY LOGS TO 或 PURGE BINARY LOGS BEFORE，让 MySQL 同步维护 binlog index，不能直接删除操作系统文件。mysqlbinlog 是读取和解码日志的工具，不是清理工具。清理应避开业务与备份高峰，分批观察磁盘 IO、复制延迟和空间回收，保留足够应对最慢副本及恢复演练的安全余量。',
    scoring_rubric = JSON_ARRAY(
      '用 binlog_expire_logs_seconds 配置符合恢复与复制需求的保留期',
      '在备份归档并确认副本、CDC 不再需要后使用 PURGE 命令',
      '明确 mysqlbinlog 不用于清理且不能直接删除文件',
      '避开高峰并监控 IO、复制和磁盘，区分滚动与缓存参数'
    ),
    explain_detail = NULL
WHERE id = 4093 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'Set 编码需结合 Redis 版本说明。较早版本中，全部元素可表示为整数且数量满足阈值时可使用 intset；含非整数元素或超出阈值时通常转为 hashtable。Redis 7.2 起，小型 Set 还可能使用 listpack 以节省内存，具体选择受版本及 set-max-listpack-entries、set-max-listpack-value 等配置影响，不能再把“含非整数”简单等同于只能 hashtable。intset/listpack 以紧凑编码降低小集合内存，但查找、修改可能涉及顺序扫描或内容移动；hashtable 用额外指针和表结构换取任意字符串元素及平均 O(1) 的增删查。小集合编码在大集合或元素条件不满足时会转换，是否可逆不能一概而论，应以对应版本实现为准。',
    scoring_rubric = JSON_ARRAY(
      '说明旧版 intset 与 hashtable 的整数和规模条件',
      '补充 Redis 7.2 起小 Set 的 listpack 编码及配置边界',
      '比较紧凑编码的内存优势与扫描、移动成本',
      '说明 hashtable 支持任意字符串及平均 O(1)、高内存开销'
    ),
    explain_detail = NULL
WHERE id = 4886 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'InnoDB 聚簇索引记录通过 DB_TRX_ID 标识最近修改事务，通过 DB_ROLL_PTR 指向 undo 版本链。Read View 创建时记录创建者、当前活跃读写事务集合 m_ids、最小活跃事务 ID up_limit_id 和下一事务 ID low_limit_id。读取某版本时，创建者自己的修改可见；DB_TRX_ID 小于 up_limit_id 的版本通常可见，大于等于 low_limit_id 的版本不可见；落在区间内时，若仍在 m_ids 中则不可见，否则说明创建 Read View 时已提交而可见。不可见就沿 DB_ROLL_PTR 回溯，直到找到可见版本。RC 每条一致性读语句重建 Read View，RR 通常复用第一次一致性读的 Read View；当前读读取最新记录并加锁，RR 的幻读防护还涉及 Next-Key Lock，不能只归功于版本链。',
    scoring_rubric = JSON_ARRAY(
      '说明 DB_TRX_ID、DB_ROLL_PTR 和 undo 回溯',
      '准确描述 Read View 的 m_ids、up_limit_id、low_limit_id',
      '按创建者、ID 边界和活跃集合说明可见性判断',
      '区分 RC、RR 快照以及当前读和 Next-Key Lock 的作用'
    ),
    explain_detail = NULL
WHERE id = 4891 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '在 Redis 4.0 及以上且满足使用条件时，单个巨大 key 首先可评估 UNLINK：key 会立即从键空间删除，大对象的内存回收通常可交给后台处理，避免主线程同步释放整个对象；小对象仍可能同步释放。若必须渐进缩减集合，Hash 可用 HSCAN 后分批 HDEL，Set 用 SSCAN 后分批 SREM，Sorted Set 用 ZSCAN 后分批 ZREM，List 可按范围分批修剪；每批控制元素量并在批次间暂停，依据延迟和内存监控调速。pipeline 只能降低网络往返，Lua 长循环会阻塞 Redis，都不能让一次超大删除天然变成后台任务。不存在通用的 maxmemory-background-reclaim 参数；是否需要 lazyfree-lazy-user-del 等配置取决于版本和 DEL 行为。Cluster 中命令应路由到该 key 所在主节点，避免跨节点批处理。',
    scoring_rubric = JSON_ARRAY(
      '优先评估 Redis 4.0+ UNLINK 的逻辑删除与大对象异步回收边界',
      '按集合类型给出 SCAN 加分批删除或修剪方案',
      '说明批次限速和延迟监控，并指出 pipeline、长 Lua 的边界',
      '否定虚构参数并说明 lazyfree 配置和 Cluster 路由前提'
    ),
    explain_detail = NULL
WHERE id = 4996 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'Redis 执行 Lua 脚本时，会在脚本完成或报错返回前保持这一执行单元，不在脚本各条 Redis 命令之间调度其他客户端命令，因此其他客户端看不到脚本中途插入执行自己的命令。这种“原子性”主要是命令执行隔离，而不是事务回滚保证：如果第二条命令运行时失败，第一条已经成功的写入会保留，不会整体撤销。开发者可在脚本开头校验 key、类型和前置条件，用 redis.pcall 按业务需要处理错误，但不能把错误处理变成自动回滚。脚本运行过长还会阻塞其他命令，应控制工作量并配置合适的执行超时和告警。',
    scoring_rubric = JSON_ARRAY(
      '说明脚本执行期间不交错处理其他客户端命令',
      '明确原子性是执行隔离而非全成全败回滚',
      '说明运行错误保留已执行写入及前置校验的必要性',
      '指出长脚本会阻塞并需控制执行时间'
    ),
    explain_detail = NULL
WHERE id = 4999 AND type = 'SHORT_ANSWER';

-- Spring、微服务与系统设计
UPDATE question
SET reference_answer = '常见失效原因及处理包括：①同类内部 this 调用绕过事务代理，应拆到另一个 Spring Bean 或通过明确设计重新进入代理；②使用 final 等导致目标无法按所选代理方式拦截，或方法可见性不符合代理支持范围，应调整类和方法并检查实际代理类型；③在事务内捕获异常后直接吞掉，代理看不到回滚信号，应向外抛出或显式标记回滚；④默认只对 RuntimeException 和 Error 回滚，受检异常需按业务配置 rollbackFor；⑤存在多个 TransactionManager、手动获取另一连接或跨到 @Async 新线程，导致注解管理不到真正连接，应统一事务管理器、连接资源和线程边界。还应确认方法确实由 Spring 调用，而不是直接 new 对象，并用事务日志验证。',
    scoring_rubric = JSON_ARRAY(
      '说明自调用绕过代理及拆 Bean 等修复',
      '说明 final、方法可见性或非 Spring 实例导致代理不生效',
      '说明异常吞掉和受检异常 rollbackFor 配置',
      '说明事务管理器、连接资源和异步线程边界不一致的处理'
    ),
    explain_detail = NULL
WHERE id = 63 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'Spring MVC 控制器可直接返回 Callable<T>、DeferredResult<T> 或 WebAsyncTask<T>，在支持的响应式返回类型场景中也可返回 Mono、Flux。Callable 示例：@GetMapping("/order") public Callable<Order> order(){ return () -> orderService.load(); }。MVC 会启动 Servlet 异步处理，释放容器请求线程等待结果，再由配置的 AsyncTaskExecutor 执行 Callable 或处理异步完成，最后重新分派并写响应。DeferredResult 适合由消息、事件等外部线程稍后 setResult。可通过 WebMvcConfigurer.configureAsyncSupport 配置执行器和超时，并处理超时、异常和客户端断开。@Async 可用于服务层异步方法，但 AsyncHandlerInterceptor 不是实现 MVC 异步请求的核心接口，也不应在普通控制器线程外随意直接操作未开启异步的 ServletResponse。',
    scoring_rubric = JSON_ARRAY(
      '给出 Callable、DeferredResult 或 WebAsyncTask 的真实控制器返回方式',
      '说明 Servlet 异步、释放容器线程和完成后重新分派',
      '说明 AsyncTaskExecutor、超时及异常配置',
      '区分 @Async、响应式类型和 AsyncHandlerInterceptor 的职责'
    ),
    explain_detail = NULL
WHERE id = 81 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '一次分布式请求对应一个 trace，trace ID 标识整条调用链；每个服务内的一段操作对应一个 span，span ID 标识该操作，并通过 parent span ID 形成父子关系，不能把 trace ID 与 span ID 混为一谈。探针或 Micrometer Tracing、Brave 等 instrumentation 创建 span，记录开始结束时间、服务名、标签和错误，并通过 B3 或 W3C Trace Context 等协议在 HTTP、消息头中传递上下文。reporter 将采样后的 span 异步上报 Zipkin Collector，写入存储，查询 API 和 UI 再按 trace 聚合展示。Zipkin 可用于还原跨服务路径、分析依赖与耗时、定位错误和性能瓶颈；采样率、上报延迟及上下文遗漏都会影响链路完整性。',
    scoring_rubric = JSON_ARRAY(
      '区分 trace ID、span ID 和 parent span ID',
      '说明探针记录 span 及 B3 或 W3C 上下文传播',
      '说明 reporter、Collector、存储、查询和 UI 流程',
      '说明链路、依赖和耗时分析作用及采样影响'
    ),
    explain_detail = NULL
WHERE id = 257 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'Redis 单实例锁的基本写法是 SET key uniqueOwnerValue NX PX ttl，把“不存在才设置”和过期时间放在一次原子命令中，不能先 SETNX 再单独 EXPIRE。value 必须是持有者唯一标识，释放时用 Lua 先比较 value 再 DEL，防止误删其他持有者的锁。业务还需较短临界区、有限等待、退避重试、容量评估和监控；自动续期只能降低正常长任务误过期概率，不能消除进程暂停后旧持有者复活的风险，涉及外部资源写入时应使用 fencing token 等防止旧持有者覆盖新结果。高可用取决于 Redis 主从故障切换及数据丢失边界，Redlock 也有模型争议，不能当作绝对正确保证。需要会话、临时节点和明确一致性协调时可评估 etcd 或 ZooKeeper，同样要设计租约与 fencing。',
    scoring_rubric = JSON_ARRAY(
      '使用 SET NX PX 一次原子加锁并设置唯一持有值',
      '用 Lua 比较持有值后解锁并说明 TTL 和退避',
      '说明续期不能消除旧持有者风险及 fencing token',
      '分析故障切换、Redlock 或 etcd、ZooKeeper 的可用性边界'
    ),
    explain_detail = NULL
WHERE id = 317 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '可直接使用 Spring 的 @Profile，它既能放在 @Configuration 上，也能放在单个 @Bean 上。例如：@Configuration class ClientConfig { @Bean @Profile("dev") Client devClient(){ return new Client("dev"); } @Bean @Profile("prod") Client prodClient(){ return new Client("prod"); } }。通过 spring.profiles.active=dev 激活 dev 环境后，只有匹配的 Bean 注册；也可用 spring.profiles.include 组合 profile。Spring Boot 没有通用的 @ConditionalOnProfile 注解，不应编造或与 @Profile 重复叠加。若差异只是配置值，优先用 application-dev.yml 和 spring.config.activate.on-profile 等配置机制，而不是创建两套 Bean。',
    scoring_rubric = JSON_ARRAY(
      '正确使用 @Profile 标注配置类或 @Bean',
      '给出 dev、prod Bean 和 spring.profiles.active 示例',
      '明确不存在通用 @ConditionalOnProfile 并区分纯配置差异场景'
    ),
    explain_detail = NULL
WHERE id = 873 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '通常建立 autoconfigure 模块和 starter 模块：前者写自动配置及条件判断，后者主要聚合 autoconfigure 与必要依赖，让业务只引入一个 starter。Boot 2.7+/3.x 可使用 @AutoConfiguration，配合 @ConditionalOnClass、@ConditionalOnProperty、@ConditionalOnMissingBean，并用 @EnableConfigurationProperties 绑定属性；例如 SomeAutoConfiguration 中定义 @Bean @ConditionalOnMissingBean SomeBean someBean()。Boot 3.x 在 META-INF/spring/org.springframework.boot.autoconfigure.AutoConfiguration.imports 中写自动配置类全名；Boot 2.6 及以前通常在 META-INF/spring.factories 中以 org.springframework.boot.autoconfigure.EnableAutoConfiguration 为 key 注册，Boot 2.7 可用于新旧格式过渡。spring.factories 的 key 不是 SpringBootApplication。最后为 starter 和 autoconfigure 配置 Maven 依赖，测试存在与缺少类、属性开关及用户自定义 Bean 覆盖等条件。',
    scoring_rubric = JSON_ARRAY(
      '划分 autoconfigure 实现与 starter 依赖聚合模块',
      '使用真实 @AutoConfiguration、条件和属性绑定 API',
      '给出 Boot 3.x AutoConfiguration.imports 注册方式',
      '给出旧版 spring.factories 的 EnableAutoConfiguration key 及版本边界',
      '说明 ConditionalOnMissingBean 保留用户覆盖能力并测试条件'
    ),
    explain_detail = NULL
WHERE id = 874 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '令牌桶以速率 r 补充令牌，容量 b 限制最多可保存的令牌数。实现中通常不必由后台线程逐个生成令牌，而是在请求到来时按经过时间计算 tokens=min(b, tokens+r×elapsed)，再检查本次请求需要的 n 个令牌；足够则扣减并放行，不足则拒绝、降级或进入有界等待。r 控制长期平均速率，b 控制可接受的瞬时突发，突发后仍受补充速率约束。优点是逻辑简单、平均速率可控且允许有限突发，适合 API 网关和服务保护；缺点是参数需结合流量校准，等待会增加延迟，分布式共享限额还需要原子扣减、时钟和存储一致性设计，单机内存桶不能自动形成全局限流。',
    scoring_rubric = JSON_ARRAY(
      '准确说明按时间补桶、容量上限和按成本扣减',
      '区分平均速率 r 与突发容量 b',
      '说明允许有限突发、控制平均速率的优点',
      '分析参数、等待延迟及分布式原子与一致性问题'
    ),
    explain_detail = NULL
WHERE id = 1103 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'Sorted Set 的 member 唯一、每个 member 关联 double score。上线榜单时以用户 ID 为 member、分数为 score，用 ZADD 新增或覆盖分数，用 ZINCRBY 累加分数，用 ZREVRANGE key start stop WITHSCORES 查询高分榜，用 ZREVRANK 查询用户名次；同分时默认按 member 字典序处理，若业务要求按时间优先需额外设计。优点是单实例增改和排名查询高效，范围查询直接，适合实时榜单。缺点是内存成本随成员数增长，超级大 key 会阻塞迁移和删除，单热点榜单写竞争明显，复杂多维筛选和关系查询不适合由它承担；可通过分榜、冷热分层、持久化和异步归档扩展。',
    scoring_rubric = JSON_ARRAY(
      '说明 member 唯一及 score 排序模型',
      '正确使用 ZADD、ZINCRBY、ZREVRANGE、ZREVRANK',
      '说明实时更新和范围排名查询优势及同分规则',
      '分析内存、大 key、热点和复杂查询限制及扩展方式'
    ),
    explain_detail = NULL
WHERE id = 1105 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'Spring 基础作用域包括 singleton 和 prototype；Web 环境还常见 request、session、application，特定 WebSocket 集成另有 websocket 作用域。singleton 是每个 Spring ApplicationContext 中一个共享实例，不是整个 JVM 或集群绝对唯一；prototype 每次注入点解析或 getBean 请求都创建新实例。单例由容器管理完整生命周期，容器关闭时执行其销毁回调；prototype 的实例化和初始化回调由容器完成，但交付后容器不持续跟踪，通常不会自动调用其销毁方法，资源需由使用方管理。有状态 Bean 不应随意放入共享单例，prototype 注入单例时若每次都要新实例，还需 ObjectProvider、方法注入等延迟获取方式。',
    scoring_rubric = JSON_ARRAY(
      '列出 singleton、prototype 及常见 Web 作用域',
      '说明 singleton 按容器唯一与 prototype 每次获取新建',
      '准确比较初始化及 prototype 销毁回调不由容器管理',
      '说明有状态并发风险或 prototype 注入单例的获取语义'
    ),
    explain_detail = NULL
WHERE id = 2287 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '先用真实 DAU、峰值在线、每人操作频率和榜单规模估算写入 QPS、查询 QPS、成员内存及网络流量，再按压测留容量，而不是直接套用固定百万参数。榜单以用户 ID 为 member，ZINCRBY 累加分数，ZREVRANGE WITHSCORES 查 Top N，ZREVRANK 查名次；ZADD 主要用于新增或覆盖分数，不是累加命令。高可用可选择 Redis Cluster 的副本和自动故障转移，或单分片体系配 Sentinel，二者不能简单当作同一套必选组合。热点 key 在 Cluster 中仍落单槽，必要时分日榜、分服榜或分片后归并 Top N。监控 P99、慢查询、CPU、内存、复制延迟和故障切换，评估持久化丢失窗口；读副本可能有旧数据，强实时排名应明确读写一致性要求。',
    scoring_rubric = JSON_ARRAY(
      '以业务量估算 QPS、内存、网络并通过压测留容量',
      '正确使用 ZINCRBY、ZREVRANGE、ZREVRANK 设计实时榜单',
      '区分 Cluster 原生高可用与 Sentinel 方案并分析单槽热点',
      '给出延迟、慢查询、复制和故障监控及一致性取舍'
    ),
    explain_detail = NULL
WHERE id = 4262 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '传统 Spring 单例 setter/字段注入循环依赖依赖“先实例化、提前暴露、再填充属性”。singletonObjects 保存完全创建好的单例；singletonFactories 保存可生成早期引用的工厂；earlySingletonObjects 保存从工厂得到、尚未完成创建的早期 Bean，需要 AOP 时工厂可提前生成代理，最终需保证暴露对象一致。该机制不能通用解决所有循环：构造器循环通常在实例化前就无法满足参数，prototype 也不走单例三级缓存；应优先重构职责、改 setter 注入或使用 @Lazy 延迟代理。Spring Boot 2.6 起默认禁止循环依赖，allow-circular-references 只能作为受控兼容开关。提前暴露发生在对象已实例化之后、属性填充之前，不是实例化之前。',
    scoring_rubric = JSON_ARRAY(
      '按顺序说明三级缓存及早期引用工厂的作用',
      '说明提前暴露在实例化后且 AOP 需保证代理一致',
      '指出构造器循环和 prototype 不能靠该机制通用解决',
      '给出重构、setter、@Lazy 及 Boot 2.6 默认禁止的版本边界'
    ),
    explain_detail = NULL
WHERE id = 4906 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '注册中心负责服务实例注册、按服务名发现实例、健康状态维护和变更通知，消费者再结合客户端缓存与负载均衡选择实例。参数必须绑定具体产品和版本，不存在通用的“租约为心跳 3～5 倍、超时为 1.5～2 倍”规则。以 Netflix Eureka 常见默认值为例：客户端 registry-fetch-interval-seconds 通常为 30 秒，实例 lease-renewal-interval-in-seconds 通常为 30 秒，lease-expiration-duration-in-seconds 通常为 90 秒；这些是起始基线而非所有系统的推荐值。调低可加快发现但增加心跳、注册表拉取和服务端压力，还要考虑 Eureka 服务端缓存、客户端缓存、自我保护和剔除周期，实际摘除时间可能明显长于租约。Nacos、Consul、ZooKeeper 应分别依据各自会话、健康检查和推送机制压测确定。',
    scoring_rubric = JSON_ARRAY(
      '说明注册、发现、健康维护和变更通知职责',
      '强调参数取决于具体注册中心与版本',
      '正确给出 Eureka 30 秒拉取、30 秒续租、90 秒过期的默认示例',
      '分析缓存、自我保护、剔除周期和调参开销，否定通用倍数公式'
    ),
    explain_detail = NULL
WHERE id = 5059 AND type = 'SHORT_ANSWER';

-- TCP、Netty、Spring Cloud 与专项题
UPDATE question
SET reference_answer = 'TCP 向应用提供的是无消息边界的字节流，不保留发送方每次 write 的逻辑报文边界。所谓粘包是应用一次 read 取得多个逻辑消息的全部或部分内容，拆包是一个逻辑消息需要多次 read 才能收全；它们是应用层 framing 问题，不是 TCP 把数据包弄错。发送缓冲合并、Nagle、MSS 分段、网络路径和接收缓冲区大小及读取时机等都会影响每次读到的字节数。应用必须定义消息边界并维护接收累积缓冲，常用固定长度、分隔符或“长度字段+消息体”，解析不完整时保留数据等待下一次读取，Netty 可用 LengthFieldBasedFrameDecoder 等处理器辅助。',
    scoring_rubric = JSON_ARRAY(
      '说明 TCP 字节流没有应用消息边界',
      '准确区分一次读多消息与一次消息多次读',
      '从缓冲、分段和读取时机解释原因且不归为 TCP 错误',
      '给出长度字段、分隔符或固定长度及累积解析方案'
    ),
    explain_detail = NULL
WHERE id = 352 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'ByteBuf 实现 ReferenceCounted，池化或直接内存缓冲区通常以 refCnt=1 开始。retain() 增加引用计数，release() 减少计数，降到 0 时底层内存被释放或归还分配器，之后不能继续访问。slice()、duplicate() 等派生视图通常共享原缓冲的引用计数，但本身不自动 retain；需要独立延长生命周期时可使用 retainedSlice()、retainedDuplicate() 并成对 release。仅“复制或共享对象”不会自动加计数，必须按 Netty 的所有权规则调用 retain。Pipeline 中还要明确由谁释放，例如 SimpleChannelInboundHandler 会按框架规则自动释放消息，转交异步任务前则可能需要 retain；可用 ResourceLeakDetector 排查遗漏和重复释放。',
    scoring_rubric = JSON_ARRAY(
      '说明初始计数及 retain、release、归零释放的语义',
      '区分 slice、duplicate 与 retainedSlice、retainedDuplicate',
      '说明共享不自动 retain 及 Pipeline、异步任务的所有权责任',
      '提到释放后不可访问及 ResourceLeakDetector 泄漏检测'
    ),
    explain_detail = NULL
WHERE id = 374 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '优先按业务选择 PooledByteBufAllocator 复用直接内存或堆内存，减少频繁分配回收，不存在通用 PooledByteBufPool API。根据典型消息大小设置合理初始容量和最大容量，减少扩容复制；slice、duplicate、CompositeByteBuf 可实现共享或聚合视图以减少拷贝，但必须理解共享 refCnt，必要时使用 retained 变体并释放。直接内存在 IO 上常有优势，但分配、生命周期和堆外容量都需监控，不能盲目全部使用。处理完成后由明确的所有者 release，异步持有前正确 retain，并通过 ResourceLeakDetector、usedDirectMemory 和分配器指标观察泄漏与池化效果。优化目标是减少分配、复制和峰值内存，而不是单纯把 slice 称作“可扩展数组”。',
    scoring_rubric = JSON_ARRAY(
      '正确使用 PooledByteBufAllocator 进行池化并区分堆内外',
      '通过合理容量、slice、duplicate 或 CompositeByteBuf 减少扩容复制',
      '说明共享视图引用计数及 retain、release 所有权',
      '使用泄漏检测和内存指标验证，避免盲目池化或直接内存'
    ),
    explain_detail = NULL
WHERE id = 375 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'OpenFeign 的核心职责是把接口声明转成 HTTP 调用，负载均衡由所集成的 Spring Cloud 组件完成。现代 Spring Cloud 通常是 DiscoveryClient 或响应式服务发现提供服务实例列表，再由 Spring Cloud LoadBalancer 选择实例，默认常见策略为 Round Robin，最后把服务名替换为具体 host、port 发起请求。早期 Spring Cloud Netflix 栈常通过 Ribbon 完成这一步，Spring Cloud 2020.0 起旧 Ribbon 模块已退出该主线，不能把 Ribbon 描述为当前 OpenFeign 的固定依赖。是否存在默认轮询也取决于实际集成的 LoadBalancer 实现，应结合依赖和配置确认。',
    scoring_rubric = JSON_ARRAY(
      '区分 OpenFeign 声明式调用与服务发现、负载均衡职责',
      '说明现代 Spring Cloud LoadBalancer 选择实例的流程及常见轮询',
      '给出旧 Ribbon 与 Spring Cloud 2020.0 起现代主线的版本边界'
    ),
    explain_detail = NULL
WHERE id = 488 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'Eureka 面向服务注册发现，采用去中心化的节点间复制和客户端拉取、缓存，网络分区时偏向可用性；续约、剔除、自我保护及多级缓存意味着实例变化可能不是立即可见。ZooKeeper 是通用协调系统，基于 ZAB 由 Leader 协调写请求，强调一致的事务顺序，服务发现常利用临时节点、会话和 Watcher，网络分区下不能形成多数的一侧不能继续提供正常写入。ZooKeeper 并非只把数据放内存，它会用本地事务日志和快照持久化，持久化不依赖“外部存储系统”。选择时应比较一致性、变更可见延迟、客户端生态和运维成本，而不是简单说 Eureka 快或 ZooKeeper 一定适合所有服务发现。',
    scoring_rubric = JSON_ARRAY(
      '说明 Eureka 复制、客户端缓存和 AP 取舍',
      '说明 ZooKeeper 的 ZAB、多数派、临时节点和 Watcher',
      '比较健康变更可见性、一致性和自我保护机制',
      '纠正 ZooKeeper 只靠内存和外部持久化的错误描述'
    ),
    explain_detail = NULL
WHERE id = 496 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '应使用 Gateway 内置的 Query 路由谓词，而不是不存在的 args(x,y)==1 函数。YAML 示例：predicates: - Path=/orders/** - Query=status, paid。Query=status 只要求请求参数 status 存在；Query=status, paid 要求 status 存在且值匹配第二个参数，第二个参数按正则表达式处理，因此需要精确匹配时注意正则边界。Java DSL 对应 route 构造器中的 .query("status", "paid")。请求参数匹配只决定是否进入该 Route，路径、Method 等其他谓词仍需同时满足，匹配后再由过滤器处理转发。',
    scoring_rubric = JSON_ARRAY(
      '正确使用 Query 路由谓词而非虚构 args 函数',
      '给出 Path 与 Query 同时匹配的 YAML 或 Java DSL 示例',
      '说明仅检查存在和值正则匹配两种形式及 Route 匹配语义'
    ),
    explain_detail = NULL
WHERE id = 498 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'Reactor 是基于“就绪事件”的同步非阻塞模型：事件分离器监听连接可读、可写等状态，事件就绪后分派 Handler，由 Handler 自己执行非阻塞 read/write 和业务处理；它不要求 Reactor 必须单线程，可采用单 Reactor 单线程、单 Reactor 多线程或主从 Reactor。Proactor 基于“操作完成事件”：应用先提交异步读写和缓冲区，操作系统或异步设施完成实际操作，再通知完成 Handler，Handler 拿到的是已经完成的读写结果。典型映射上，Linux NIO/epoll 常实现 Reactor 就绪通知，Windows IOCP 常实现 Proactor 完成通知；性能与线程模型仍取决于具体实现，不能用“Proactor 更高级”概括。',
    scoring_rubric = JSON_ARRAY(
      '说明 Reactor 的就绪通知及 Handler 自己非阻塞读写',
      '说明 Proactor 提交异步操作并在完成后通知',
      '指出 Reactor 不必然是单线程并可采用多种线程模型',
      '用 epoll 与 IOCP 举例且不作高级低级判断'
    ),
    explain_detail = NULL
WHERE id = 1162 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '这里的 Reactor 首先是事件驱动模式，不等于 Project Reactor 库。应把 Socket/Channel 设置为非阻塞，将其注册到 Selector、epoll 等事件分离器，由事件循环等待就绪事件并分派 Handler；Handler 在可读可写时执行非阻塞 IO，通过状态机保存半包、写剩余等进度，不在事件循环里做阻塞数据库、文件或长时间计算。需要阻塞处理的任务应交给有界 worker 池，完成后再安全地回到事件循环。Netty Channel.writeAndFlush 返回 ChannelFuture，而不是 Mono 或 Flux；Reactor Netty 的 Mono、Flux 是其上层响应式 API，不能与 Reactor 模式本身混为一谈。',
    scoring_rubric = JSON_ARRAY(
      '说明非阻塞 Channel 注册 Selector 或 epoll 的就绪事件流程',
      '说明事件循环分派、非阻塞读写和协议状态保存',
      '要求阻塞或长计算卸载到有界 worker 池',
      '区分 Netty ChannelFuture 与 Reactor Netty 的 Mono、Flux'
    ),
    explain_detail = NULL
WHERE id = 1163 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '自定义入站处理器通常继承 ChannelInboundHandlerAdapter，出站处理器继承 ChannelOutboundHandlerAdapter，也可直接实现 ChannelHandler；ChannelHandlerContext 是处理器与 Pipeline 的上下文，不是处理器基类。常见入站生命周期和事件回调包括 handlerAdded、channelRegistered、channelActive、channelRead、channelReadComplete、channelInactive、channelUnregistered、handlerRemoved，异常通过 exceptionCaught 传播；出站则处理 bind、connect、write、flush 等事件。应重写关心的方法并按业务调用 ctx.fireChannelRead、ctx.write 等继续传播。init、handleEvent、destroy 不是 ChannelHandler 的统一生命周期，ChannelInitializer.initChannel 是另一个初始化扩展点。若标注 @Sharable，同一实例可被多个 Pipeline 共享，内部状态必须线程安全。',
    scoring_rubric = JSON_ARRAY(
      '使用真实 ChannelInboundHandlerAdapter 或 ChannelOutboundHandlerAdapter',
      '按加入、注册、激活、读写、失活、移除说明生命周期回调',
      '说明事件传播及 exceptionCaught 等机制',
      '否定统一 init、handleEvent、destroy 并说明 @Sharable 状态约束'
    ),
    explain_detail = NULL
WHERE id = 1170 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '现代 Spring Cloud OpenFeign 应通过 Spring Cloud LoadBalancer 扩展。自定义类可实现 ReactorServiceInstanceLoadBalancer，在 choose(Request) 中通过 ServiceInstanceListSupplier 获取实例列表，并返回 Mono<Response<ServiceInstance>>；没有实例时返回 EmptyResponse，选中实例可返回 DefaultResponse。随后在独立配置类中注册该 ReactorLoadBalancer Bean，并用 @LoadBalancerClient(name="order-service", configuration=OrderLoadBalancerConfiguration.class) 绑定 order-service，@FeignClient(name="order-service") 就会使用该客户端配置。旧 Spring Cloud Netflix Ribbon 体系才使用 com.netflix.loadbalancer.IRule 和 @RibbonClient，且 IRule 不是示例中的 select(List<Server>) 自定义接口；新旧两套 API 不能混用。',
    scoring_rubric = JSON_ARRAY(
      '使用现代 ReactorServiceInstanceLoadBalancer 和 choose(Request) API',
      '说明 ServiceInstanceListSupplier 与 Response、EmptyResponse、DefaultResponse',
      '用 @LoadBalancerClient 将配置绑定到指定 Feign 服务',
      '明确旧 IRule、@RibbonClient 仅属于旧 Ribbon 体系'
    ),
    explain_detail = NULL
WHERE id = 1283 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'Gateway 是 WebFlux 应用，推荐使用 CorsWebFilter 或 globalcors 配置，而不是 Servlet Filter。Java 配置可创建 CorsConfiguration，setAllowedOrigins(List.of("https://example.com"))，设置 allowedMethods、allowedHeaders、allowCredentials 和 maxAge，再用 UrlBasedCorsConfigurationSource.registerCorsConfiguration("/**", config) 注册，最后返回 new CorsWebFilter(source)。OPTIONS 预检会由 CORS 设施按配置处理，实际请求仍需继续匹配 Route；若预检未命中路由，可结合版本配置 globalcors.add-to-simple-url-handler-mapping=true。允许凭据时 allowedOrigins 不能用通配符 *，也不能把任意 Origin 原样反射进 Access-Control-Allow-Origin；自定义 GlobalFilter 虽可修改响应头，但容易重复处理预检和覆盖 CORS 规则，不是首选。',
    scoring_rubric = JSON_ARRAY(
      '使用 WebFlux CorsWebFilter、CorsConfiguration 和配置源',
      '限定 https://example.com 并配置方法、头、预检和实际路由',
      '说明凭据与通配 Origin 的约束及未命中路由的处理',
      '指出 Servlet Filter 和不完整手写响应头方案的边界'
    ),
    explain_detail = NULL
WHERE id = 1287 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'Retryer 属于 Feign 自身的 feign.Retryer 接口，不属于 Ribbon。Spring Cloud OpenFeign 默认配置通常使用 Retryer.NEVER_RETRY；需要重试时可声明 Retryer Bean，例如 new Retryer.Default(period, maxPeriod, maxAttempts)，以固定或指数退避控制再次执行。旧 Ribbon 客户端的 MaxAutoRetries、MaxAutoRetriesNextServer 分别偏向同实例和换实例重试，不能与 Feign Retryer 的参数混讲。现代系统也可按所用 Spring Cloud 版本选择 Resilience4j 等外层重试，但必须避免多层重试叠加放大流量。重试只应覆盖连接失败或明确的可重试响应，并配合连接/读取超时、退避和抖动；非幂等写请求需幂等键或服务端去重，否则可能重复下单。',
    scoring_rubric = JSON_ARRAY(
      '明确 feign.Retryer 与 Ribbon 的归属及 Spring Cloud 默认不重试',
      '给出 Retryer.Default 的周期、最大周期和尝试次数配置',
      '区分旧 Ribbon 参数并避免多层重试叠加',
      '说明超时、退避、可重试错误及非幂等请求去重'
    ),
    explain_detail = NULL
WHERE id = 3226 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '现代 Spring Cloud OpenFeign 通过服务发现获得服务实例，再由 Spring Cloud LoadBalancer 在调用前选择目标。例如 @FeignClient(name="order-service") 只声明逻辑服务名，spring-cloud-starter-loadbalancer 与服务发现客户端共同完成实例选择，常见默认策略为轮询；需要定制时用 @LoadBalancerClient(name="order-service", configuration=OrderLoadBalancerConfiguration.class) 为该客户端提供 ReactorLoadBalancer 配置。早期 Spring Cloud Netflix 栈使用 Ribbon，通过 @RibbonClient 和 IRule 配置策略；Spring Cloud 2020.0 起现代主线应采用 LoadBalancer，不能把 @RibbonClient 当作当前 OpenFeign 的通用写法。实际策略和是否支持响应式调用还取决于所用 HTTP 客户端与依赖。',
    scoring_rubric = JSON_ARRAY(
      '说明 @FeignClient 逻辑服务名经服务发现与 LoadBalancer 转为实例调用',
      '给出现代 @LoadBalancerClient 和 ReactorLoadBalancer 定制方式',
      '说明常见轮询策略及旧 Ribbon、@RibbonClient 的版本边界'
    ),
    explain_detail = NULL
WHERE id = 3227 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '自定义解码器通常继承 ByteToMessageDecoder，重写 decode(ChannelHandlerContext ctx, ByteBuf in, List<Object> out)。Netty 会自动累积尚未消费的输入，decode 不必自建 ByteBuffer 拼包。以长度字段协议为例，先检查长度字段是否可读并 markReaderIndex，读出 bodyLength 后校验合法范围；若 in.readableBytes()<bodyLength，则 resetReaderIndex 并直接 return 等待更多字节，否则读取完整消息体、构造业务对象加入 out。decode 可被反复调用，一次输入可解出多条消息。若只是固定长度字段协议，优先使用 LengthFieldBasedFrameDecoder 并配置 lengthFieldOffset、lengthFieldLength、lengthAdjustment、initialBytesToStrip；分隔符协议可用 DelimiterBasedFrameDecoder。还必须限制最大帧长，防止异常长度导致内存耗尽。',
    scoring_rubric = JSON_ARRAY(
      '使用真实 ByteToMessageDecoder.decode 三参数签名',
      '说明 Netty 自动累积和半包时 readerIndex 恢复、等待输入',
      '说明完整帧解析、out 输出及一次输入可解多帧',
      '提到 LengthFieldBasedFrameDecoder 等内置方案和最大帧长限制'
    ),
    explain_detail = NULL
WHERE id = 5165 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = 'Spring Cloud Gateway 通过 RequestRateLimiter GatewayFilterFactory 配置限流，默认常见实现是 RedisRateLimiter，并必须提供 KeyResolver 决定按用户、IP、API key 等哪个维度计数。路由配置示例为 - name: RequestRateLimiter，args 中设置 key-resolver: "#{@ipKeyResolver}"、redis-rate-limiter.replenishRate: 10、redis-rate-limiter.burstCapacity: 20，必要时设置 requestedTokens。RedisRateLimiter 使用 Redis Lua 脚本原子完成按时间补桶和扣减，replenishRate 控制平均补充速率，burstCapacity 控制桶容量，requestedTokens 表示每次请求成本；桶空时默认返回 429。它不是笼统支持“令牌桶或漏桶任选”的 RequestRateLimiterFilter，限流维度要防止空 key，Redis 可用性和 Lua 执行时间也需纳入监控。',
    scoring_rubric = JSON_ARRAY(
      '正确使用 RequestRateLimiter、RedisRateLimiter 和 KeyResolver',
      '给出 replenishRate、burstCapacity、requestedTokens 的真实配置含义',
      '说明 Redis Lua 原子补桶扣减及桶空默认 429',
      '分析限流 key、Redis 可用性和执行监控，否定虚构过滤器名称'
    ),
    explain_detail = NULL
WHERE id = 5259 AND type = 'SHORT_ANSWER';

UPDATE question
SET reference_answer = '不能笼统断言 Nacos 注册发现一定更快。Eureka 以 AP 为主，服务端对等复制、响应缓存和客户端本地缓存能提高读可用性，但也使变更传播依赖续约、拉取、缓存和剔除周期。Nacos 同时支持不同一致性模式：临时实例通常走 AP 模型，持久化数据或特定 CP 模式才涉及 Raft 等一致性协议，不能把全部注册发现都归为强一致。Nacos 也支持集群和持久化，Eureka 同样可集群部署，二者不是有无集群的区别。性能应分别测量注册写入、健康变更可见延迟、发现查询吞吐、连接与推送开销、故障恢复及大规模实例下 CPU/内存；结果受 Nacos 1.x/2.x、客户端缓存、网络和部署规模影响，应基于同场景压测而不是按产品名下结论。',
    scoring_rubric = JSON_ARRAY(
      '说明 Eureka AP、复制与多级缓存对性能和可见延迟的影响',
      '说明 Nacos 按临时实例或 CP 模式区分一致性，不能全归 Raft',
      '指出二者均可集群且不能用有无持久化简单比较',
      '按注册、查询、变更延迟、连接开销和规模做同场景压测'
    ),
    explain_detail = NULL
WHERE id = 5267 AND type = 'SHORT_ANSWER';

UPDATE question
SET stem = '请分别说明 @ConfigurationProperties 构造器绑定的引入版本、Spring Cloud Bootstrap 默认行为发生变化的版本及替代机制，以及 Spring Boot 3.5 对 TaskExecutor Bean 名称的调整。',
    reference_answer = '@ConfigurationProperties 的构造器绑定在 Spring Boot 2.2 已引入，可与 @ConstructorBinding、不可变属性和校验结合使用；Boot 3.x 在只有一个有参构造器时可省略 @ConstructorBinding，因此不能把它描述成 Boot 3.x 才新增。Bootstrap 上下文主要属于 Spring Cloud，Spring Cloud 2020.0 起不再默认启用旧 Bootstrap 配置导入方式，需要 spring-cloud-starter-bootstrap 或 spring.cloud.bootstrap.enabled=true 显式恢复，变化并不是 Spring Boot 3.4 才发生。新配置体系在 Spring Boot 2.4 引入，推荐用 spring.config.import 导入外部配置，例如 configserver 等导入方式，并按 Spring Cloud 版本配置。Spring Boot 3.5 中，自动配置的 TaskExecutor 仍保留 applicationTaskExecutor 名称，但不再注册 taskExecutor 别名；使用 @Qualifier("taskExecutor") 的代码应改为 applicationTaskExecutor 或按类型注入。',
    scoring_rubric = JSON_ARRAY(
      '指出构造器绑定由 Boot 2.2 引入并说明 Boot 3 单构造器规则',
      '指出 Bootstrap 默认关闭属于 Spring Cloud 2020.0 及显式恢复方式',
      '指出 Boot 2.4 的 spring.config.import 新配置导入机制',
      '指出 Boot 3.5 保留 applicationTaskExecutor、移除 taskExecutor 别名'
    ),
    explain_detail = NULL
WHERE id = 5927 AND type = 'SHORT_ANSWER';

COMMIT;
