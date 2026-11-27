-- 修复生产复核发现的选项歧义、旧详解事实错误及评分要点错位。

UPDATE question SET
 stem='在 Java 中，以下哪个写法使用当前对象 this 的内置监视器锁？',
 options='[{"key":"A","text":"synchronized(this)"},{"key":"B","text":"synchronized(Object.class)"},{"key":"C","text":"new Object().lock()"},{"key":"D","text":"new ReentrantLock().lock()"}]',
 reference_answer='A',
 scoring_rubric='["A：正确。synchronized(this) 获取当前实例的内置监视器锁。","B：错误。synchronized(Object.class) 获取的是 Object.class 这个 Class 对象的监视器，不是当前 this 实例。","C：错误。java.lang.Object 没有 lock() 方法，该写法不能通过编译。","D：错误。ReentrantLock 是显式锁而非内置监视器；若每次都新建实例，还不能在多个线程间形成共享互斥。"]',
 explain_detail='【结论】选 A。题目限定的是当前 this 实例的内置监视器锁，而不是任意具有互斥能力的锁对象。\n\n【选项逐个剖析】\n| 选项 | 判断 | 原因 |\n|---|---|---|\n| A | 正确 | synchronized(this) 使用当前实例的 monitor；同一实例上的竞争线程会互斥进入临界区。 |\n| B | 错误 | Object.class 是 Class 对象，锁的是该 Class 对象，与 this 不是同一个监视器。 |\n| C | 错误 | Object 没有 lock() 方法，存在的是 wait、notify 等监视器协作方法，且它们也必须持有对应监视器后调用。 |\n| D | 错误 | ReentrantLock 属于 java.util.concurrent.locks 显式锁，不是内置 monitor；每次新建锁实例还会使不同线程各持一把锁。 |\n\n【内置锁与显式锁对比】\n| 维度 | synchronized(this) | ReentrantLock |\n|---|---|---|\n| 锁对象 | 当前实例的 monitor | 指定的 Lock 实例 |\n| 释放方式 | 退出临界区自动释放 | 通常在 finally 中 unlock |\n| 扩展能力 | 使用简洁 | 支持可中断、超时、公平策略及多个 Condition |\n\n【示例】\n```java\nprivate int count;\npublic void increment() {\n    synchronized (this) {\n        count++;\n    }\n}\n```\n同步实例方法在普通实例方法上也使用 this 的监视器，但同步静态方法使用的是对应 Class 对象。选择锁对象时还要避免暴露可被外部任意获取的锁。'
WHERE id=1608;

UPDATE question SET
 scoring_rubric='["A：不选。B+ 树的不同叶子节点分别保存索引记录集合的一部分，并非所有叶子都保存相同键值。","B：正确。叶子节点共同覆盖索引记录并通常按序链接；非唯一索引中相同键可以出现多次，也可能跨叶子页分布。"]',
 explain_detail='【结论】选 B，即题干说法错误。B+ 树的叶子节点共同保存完整索引记录集合，每个叶子只保存其中一段，而不是每个叶子都保存相同键值。\n\n【选项逐个剖析】\n| 选项 | 判断 | 原因 |\n|---|---|---|\n| A（正确） | 不选 | 若所有叶子都包含相同键值，就会失去按范围组织与定位数据的意义。 |\n| B（错误） | 正确 | 叶子保存索引记录的子集并通常按顺序链接，范围扫描可沿叶子链表继续读取。 |\n\n【需要区分的细节】\n- 典型 InnoDB B+ 树索引的叶子页处于同一层，但不同叶子页的数据区间不同。\n- 非唯一二级索引允许重复键，重复键记录可能跨页，因此不能进一步声称不同叶子之间的键绝不重复。\n- 聚簇索引叶子保存完整行记录，二级索引叶子保存索引键和主键值；非叶子页保存用于路由的键及孩子页指针。'
WHERE id=1611;

UPDATE question SET
 scoring_rubric='["A：正确。在必须容忍网络分区的前提下，分区期间无法同时保证所有读写操作的一致性与可用性，需要在 CP 与 AP 之间取舍。","B：不选。没有发生分区时系统可以同时追求一致性和可用性，但 CAP 的分区场景不能推出三者始终最多只能满足两个。"]',
 explain_detail='【结论】选 A，但要按“发生网络分区且系统必须容忍分区”的前提理解，不能把它背诵成任何分布式系统永远只能三选二。\n\n【选项逐个剖析】\n| 选项 | 判断 | 原因 |\n|---|---|---|\n| A（正确） | 正确 | 分区导致消息无法可靠传递时，若继续响应可能读到旧值而损失一致性；若拒绝或等待响应则损失可用性。 |\n| B（错误） | 不选 | 在题设的分区场景中不能同时完整保证 C、A、P。正常运行且无分区时，C 与 A 并非天然互斥。 |\n\n【概念边界】\n| 属性 | 含义 |\n|---|---|\n| C | 这里指线性一致性，不是数据库 ACID 中的一致性约束。 |\n| A | 每个到达非故障节点的请求都能在有限时间内得到非失败响应，不等于低延迟或永不宕机。 |\n| P | 网络可能丢弃或延迟消息，系统需要在这种故障下继续设计，而不是人为选择是否允许交换机出故障。 |\n\n工程上还可按操作、数据和故障时段做不同取舍；分区恢复后需要处理旧值、冲突和补偿。'
WHERE id=1621;

UPDATE question SET
 type='TRUE_FALSE',
 stem='分布式互斥锁的核心语义是：对同一锁资源，在有效持有期间，只有一个成功持锁者可以进入受保护的临界区。',
 options='[{"key":"A","text":"正确"},{"key":"B","text":"错误"}]',
 reference_answer='A',
 scoring_rubric='["A：正确。核心是对同一锁资源提供跨节点互斥，持锁者可以是进程、线程或逻辑租户，不能限定为进程。","B：不选。互斥还必须结合唯一所有者标识、租约续期与资源侧 fencing，避免过期持锁者继续写入。"]',
 explain_detail='【结论】选 A。关键是“同一锁资源 + 有效持有期间 + 唯一持锁者”，而不是把持锁者限定为某个操作系统进程。\n\n【选项逐个剖析】\n| 选项 | 判断 | 原因 |\n|---|---|---|\n| A（正确） | 正确 | 多个节点竞争同一锁时，互斥机制让有效持锁者独占受保护临界区。 |\n| B（错误） | 不选 | 分布式锁正是用来协调不同节点；但客户端、线程和进程都可能成为逻辑持锁主体，原先把这些概念对立并不准确。 |\n\n【实现时不能忽略的边界】\n- 锁值应包含唯一所有者令牌，释放时通过原子校验并删除，避免误删其他持有者的锁。\n- 带租约的锁可能因长时间 STW 或网络延迟而过期；另一个持锁者随后获得锁时，旧持锁者可能恢复执行。\n- 对真正要求排他写的资源，应配合 fencing token 或资源侧版本校验。仅依赖锁服务并不能阻止过期客户端继续写入。\n- 可重入、公平性、自动续期及等待策略属于具体实现能力，并非所有分布式锁都天然具备。'
WHERE id=1622;

UPDATE question SET
 stem='在使用视图模板渲染且控制器返回逻辑视图名的 Spring MVC 流程中，ViewResolver 负责将该名称解析为 View 对象。',
 scoring_rubric='["A：正确。ViewResolver 将逻辑视图名解析为 View，随后由 View 完成模型渲染。","B：不选。该结论限定于视图渲染流程；@ResponseBody 等响应由 HttpMessageConverter 处理，不经过 ViewResolver。"]',
 explain_detail='【结论】选 A。题设已限定“返回逻辑视图名并使用模板渲染”，此时 ViewResolver 的职责就是逻辑视图名到 View 的解析。\n\n【选项逐个剖析】\n| 选项 | 判断 | 原因 |\n|---|---|---|\n| A（正确） | 正确 | DispatcherServlet 根据 HandlerAdapter 得到的 ModelAndView 调用视图解析器，获得具体 View 后渲染。 |\n| B（错误） | 不选 | 在题设流程中该职责确实属于 ViewResolver；它不是负责查找控制器或转换请求参数。 |\n\n【执行链路】\n```mermaid\nflowchart LR\n  C[控制器返回逻辑视图名] --> R[ViewResolver 解析]\n  R --> V[得到 View]\n  V --> O[结合 Model 渲染响应]\n```\n\n【边界】返回 @ResponseBody 或 ResponseEntity 主体时，通常由 HttpMessageConverter 序列化为 JSON 等格式，不应声称所有 Spring MVC 请求都会经过视图解析。JSP、Thymeleaf 等视图技术也有各自的 resolver 与 view 实现。'
WHERE id=1645;

UPDATE question SET
 stem='在分页虚拟内存机制中，页表的核心作用是什么？',
 options='[{"key":"A","text":"保存虚拟页到物理页框的映射，并包含有效位、访问权限等控制信息"},{"key":"B","text":"仅保存虚拟页的逻辑地址，不参与地址转换"},{"key":"C","text":"保存磁盘文件名到文件内容的映射"},{"key":"D","text":"仅保存进程调度优先级"}]',
 reference_answer='A',
 scoring_rubric='["A：正确。页表项记录虚拟页对应的物理页框号及有效位、权限等体系结构相关控制信息。","B：错误。虚拟页号用于索引或查找页表，页表不是仅保存逻辑地址且不参与转换。","C：错误。文件名与文件内容由文件系统管理，不属于 MMU 页表的核心职责。","D：错误。调度优先级由操作系统调度器管理，不是页表的核心内容。"]',
 explain_detail='【结论】选 A。页表保存的是映射及控制信息，而不是笼统的完整物理地址，也不是只保存访问权限。\n\n【选项逐个剖析】\n| 选项 | 判断 | 原因 |\n|---|---|---|\n| A | 正确 | 页表项通常含物理页框号以及有效、读写执行权限、访问和修改状态等位，具体布局依赖体系结构。 |\n| B | 错误 | CPU 产生的虚拟地址会拆分出虚拟页号和页内偏移，页表参与将虚拟页转换为物理页框。 |\n| C | 错误 | 文件名解析和文件内容定位属于文件系统，不是 MMU 地址转换页表。 |\n| D | 错误 | 调度优先级属于进程或线程调度元数据，与页表地址映射职责不同。 |\n\n【地址转换】\n```mermaid\nflowchart LR\n  V[虚拟地址] --> S[拆分虚拟页号与页内偏移]\n  S --> P[查询 TLB 或页表]\n  P --> F[得到物理页框号]\n  F --> A[页框号与偏移组成物理地址]\n```\n\n物理页框号并不等同于完整物理地址；原虚拟地址的页内偏移通常保持不变。TLB 是映射缓存，页缺失或权限不足时还需要操作系统介入，不能把一次页表查询理解为永远由软件逐页遍历。'
WHERE id=1676;

UPDATE question SET
 stem='在经典 GoF 策略模式的 Java 接口式实现中，各具体策略通常实现同一策略接口，以便上下文以统一类型替换策略。',
 scoring_rubric='["A：正确。题设限定经典 Java 接口式实现，统一策略接口使上下文可以面向抽象调用并替换实现。","B：不选。题干没有宣称所有语言、所有变体都必须使用接口；抽象类、函数对象等也可表达策略思想。"]',
 explain_detail='【结论】选 A，但结论只在题设的经典 Java 接口式实现中成立，不能推广为所有策略模式变体都必须声明接口。\n\n【选项逐个剖析】\n| 选项 | 判断 | 原因 |\n|---|---|---|\n| A（正确） | 正确 | Context 持有 Strategy 类型，不同 ConcreteStrategy 实现同一抽象，因此可以替换算法。 |\n| B（错误） | 不选 | 题设正是接口式实现；它描述的是常见结构，而不是跨语言的绝对限制。 |\n\n【示例】\n```java\ninterface PricingStrategy {\n    long price(long base);\n}\nfinal class VipPricing implements PricingStrategy {\n    public long price(long base) { return base * 8 / 10; }\n}\nfinal class Checkout {\n    private final PricingStrategy strategy;\n    Checkout(PricingStrategy strategy) { this.strategy = strategy; }\n    long price(long base) { return strategy.price(base); }\n}\n```\n\n【边界】Java 也可用抽象类，函数式语言可直接传入函数，Java lambda 也可作为函数接口实例。策略模式的核心是封装可互换算法，不是对接口关键字的形式崇拜；同时仍需处理空策略、线程安全和策略内部状态。'
WHERE id=1687;

UPDATE question SET
 scoring_rubric='["A：不选。内存泄漏可能先表现为占用增长、GC 压力和性能下降，并不保证进程一定崩溃。","B：正确。是否出现 OutOfMemoryError、被系统终止或崩溃取决于泄漏速率、资源上限、运行方式和处置措施。"]',
 explain_detail='【结论】选 B。“内存泄漏一定导致程序崩溃”是绝对化错误。泄漏表示不再需要的对象或资源仍被保留，但是否发展为故障取决于资源和运行环境。\n\n【选项逐个剖析】\n| 选项 | 判断 | 原因 |\n|---|---|---|\n| A（正确） | 不选 | 程序可能在很长时间内仅表现为内存上涨、GC 频繁或延迟增大，也可能在重启前一直可用。 |\n| B（错误） | 正确 | 泄漏不必然崩溃；达到堆上限可能抛 OutOfMemoryError，容器也可能因超限终止进程，但这些都不是无条件的即时结果。 |\n\n【边界】\n- Java 内存泄漏通常指对象逻辑上不再使用却仍被强引用可达，GC 因而不能回收。\n- OutOfMemoryError 不只对应 Java 堆，也可能涉及元空间、直接内存或本地线程资源，排查时要看具体消息。\n- 泄漏与内存溢出不是同义词：泄漏是保留原因，溢出是分配失败结果；无泄漏的瞬时高峰也可能溢出。\n- 修复重点是解除不必要的生命周期引用，并限制缓存、队列和线程资源，而不是仅靠调大堆掩盖问题。'
WHERE id=1709;

UPDATE question SET
 stem='仅设置 Cookie 的 HttpOnly 属性即可防止 CSRF。',
 scoring_rubric='["A：不选。HttpOnly 只阻止脚本通过 document.cookie 等接口读取 Cookie，不阻止浏览器在规则允许时随跨站请求发送 Cookie。","B：正确。CSRF 应结合 SameSite、不可预测 CSRF Token、Origin 或 Referer 校验等措施，HttpOnly 主要缓解 XSS 后的 Cookie 窃取。"]',
 explain_detail='【结论】选 B。HttpOnly 与 CSRF 防护解决的是不同问题，仅设置 HttpOnly 不能证明请求来自用户本意。\n\n【选项逐个剖析】\n| 选项 | 判断 | 原因 |\n|---|---|---|\n| A（正确） | 不选 | HttpOnly 禁止 JavaScript 读取 Cookie，但 CSRF 通常不需要读取 Cookie，而是利用浏览器按规则附带凭证。 |\n| B（错误） | 正确 | 即使脚本无法读取会话 Cookie，恶意页面仍可能诱导浏览器提交跨站请求，所以必须另外验证请求来源或令牌。 |\n\n【属性与措施对比】\n| 措施 | 主要作用 | 与 CSRF 的关系 |\n|---|---|---|\n| HttpOnly | 降低 XSS 后读取 Cookie 的风险 | 不能单独阻止 CSRF |\n| Secure | 仅通过 HTTPS 发送 Cookie | 保护传输，不证明用户意图 |\n| SameSite | 限制跨站场景附带 Cookie | 有助防护，但需按 Lax、Strict 及业务跳转评估 |\n| CSRF Token | 校验攻击者无法预知或读取的令牌 | 经典主动防护手段 |\n| Origin 校验 | 校验请求来源 | 可作纵深防御，需设计缺失或兼容场景 |\n\nSameSite=None 并不提供跨站防护；Lax 也不能被概括为拦截所有跨站请求。实际系统应避免使用 GET 修改状态，并对敏感操作保留服务端校验。'
WHERE id=2122;

UPDATE question SET
 scoring_rubric='["A：不选。直接依赖声明、传递依赖和依赖调解都会影响最终解析版本，不能说声明与结果无关。","B：正确。Maven 通常按最近定义优先，同深度时按声明顺序处理冲突；dependencyManagement 可管理版本但不会自行引入依赖。"]',
 explain_detail='【结论】选 B。依赖声明与最终引入版本直接相关，但最终结果还可能受到传递依赖、依赖管理和调解规则影响。\n\n【选项逐个剖析】\n| 选项 | 判断 | 原因 |\n|---|---|---|\n| A（正确） | 不选 | pom.xml 中的直接版本、排除规则及受管版本都会参与依赖解析，不能说与结果无关。 |\n| B（错误） | 正确 | 实际类路径来自完整依赖图的解析，而不是只看某一行 version。 |\n\n【关键规则】\n- Maven 常用“最近定义优先”处理不同深度上的同一 groupId 与 artifactId 版本冲突；同一深度时选择先声明的依赖。\n- dependencyManagement 集中约束版本和配置，但仅声明它不会把依赖加入当前模块。\n- 当前 POM 的直接依赖声明通常决定该直接依赖版本；父 POM、导入 BOM、依赖范围和可选依赖还会改变依赖图。\n- 排查应使用 mvn dependency:tree，并结合 verbose、Enforcer 及 exclusions，不应仅根据某个模块的声明猜测最终版本。'
WHERE id=2872;

UPDATE question SET
 stem='在 Java 中，哪些机制能够在按相应同步规则读写时，为共享变量提供 happens-before 与可见性保证？（多选）',
 reference_answer='ABC',
 scoring_rubric='["A：正确。释放同一监视器与随后获取该监视器之间形成同步关系，临界区写入对后续持锁线程可见。","B：正确。对同一 volatile 变量的写与后续读遵循 JMM 的 volatile 变量规则，但不能保证复合操作原子性。","C：正确。AtomicReference 的普通 get、set、compareAndSet 等操作具有相应 volatile 语义，并能提供引用更新能力。","D：错误。Thread.sleep 只是让当前线程暂停，不在写线程和读线程之间建立 happens-before。"]',
 explain_detail='【结论】选 A、B、C。题目限定“按相应同步规则读写”，可见性来自 JMM 的 happens-before，而不是物理意义上无条件立刻刷新所有 CPU 缓存。\n\n【选项逐个剖析】\n| 选项 | 判断 | 原因 |\n|---|---|---|\n| A | 正确 | 一个线程释放锁前的操作，对随后获取同一锁的线程可见；若读写不共用同一把锁，就不能套用该结论。 |\n| B | 正确 | volatile 写与后续对同一变量的 volatile 读建立同步关系，还提供有序性；count++ 等复合操作仍不原子。 |\n| C | 正确 | AtomicReference 默认读写具有 volatile 语义，CAS 还可原子比较并更新引用； weaker access 模式需单独按其语义分析。 |\n| D | 错误 | sleep 没有锁、volatile 或并发工具建立的同步关系，暂停后再读不等于看到其他线程的最新写。 |\n\n【概念对比】\n| 机制 | 可见性 | 原子性边界 |\n|---|---|---|\n| synchronized | 同一监视器的解锁与加锁 | 可保护整个临界区 |\n| volatile | 同一变量的写与后续读 | 单次读写，不保证读改写复合操作 |\n| AtomicReference | 默认原子引用访问 | 单引用 CAS 等操作，不自动保护多个变量 |\n| Thread.sleep | 无 | 无 |\n\n“主内存”是 JMM 的抽象描述，不应直接解释为每次写都立即穿过所有硬件缓存。正确证明应使用同步规则与 happens-before，而不是依赖睡眠时间或某次运行恰好看到了新值。'
WHERE id=3922;

UPDATE question SET
 scoring_rubric='["A：不选。401 表示请求缺少有效认证凭证或认证失败，不表示资源不存在。","B：正确。资源不存在通常使用 404；403 用于服务器理解请求但拒绝授权，语义与 401 不同。"]',
 explain_detail='【结论】选 B。401 Unauthorized 的名称容易误导，但在 HTTP 语义中它表示未通过身份认证，而不是资源不存在。\n\n【选项逐个剖析】\n| 选项 | 判断 | 原因 |\n|---|---|---|\n| A（正确） | 不选 | 资源不存在通常对应 404；401 指向认证问题。 |\n| B（错误） | 正确 | 题干混淆了 401 与 404。需要认证时，401 响应通常还应携带 WWW-Authenticate 挑战信息。 |\n\n【状态码对比】\n| 状态码 | 核心语义 | 常见处理 |\n|---|---|---|\n| 401 | 未认证或凭证无效 | 提供或刷新有效凭证 |\n| 403 | 已理解请求但拒绝授权 | 检查权限，不应仅靠重新登录解决 |\n| 404 | 目标资源未找到 | 检查 URI、资源标识或路由 |\n| 405 | 目标资源不支持该方法 | 检查 Allow 与客户端请求方法 |\n\n为避免资源枚举，某些系统会有意对无权限资源返回 404，这是安全策略，不改变 401 与 404 的标准语义。'
WHERE id=4421;

UPDATE question SET
 scoring_rubric='["A：正确。strace 主要观察进程与内核之间的系统调用，ltrace 主要观察用户态动态库函数调用。","B：错误。该选项把两类工具的主要跟踪对象颠倒。","C：错误。两者主要用途不同；ltrace 虽可通过选项额外跟踪系统调用，也不能据此说两者都只是系统调用跟踪器。","D：错误。strace 的主要对象不是动态库函数调用，不能仅理解为较简略的 ltrace。"]',
 explain_detail='【结论】选 A。比较的是主要用途：strace 面向系统调用与信号，ltrace 面向动态库函数调用；二者部分能力可以重叠，但不能互换定义。\n\n【选项逐个剖析】\n| 选项 | 判断 | 原因 |\n|---|---|---|\n| A | 正确 | open、read、write 等内核边界调用可用 strace；malloc、strlen 等动态库调用可用 ltrace。 |\n| B | 错误 | 将系统调用和库函数调用的主要跟踪工具完全写反。 |\n| C | 错误 | strace 并非只是更详细的 ltrace，两者观察的抽象层不同。ltrace 的 -S 可显示系统调用，是能力重叠而非主要定义改变。 |\n| D | 错误 | strace 的主要目标不是用户态库函数，也不存在“ltrace 一定更详细”的一般关系。 |\n\n【使用对比】\n| 工具 | 典型命令 | 主要观察对象 |\n|---|---|---|\n| strace | strace -f -p PID | 系统调用、参数、返回值与信号 |\n| ltrace | ltrace -f command | 动态库函数调用，可配合过滤器 |\n\n两者都可能使用 ptrace 等调试机制并带来明显开销，不能简单声称 ltrace 只靠 LD_PRELOAD。-f 的具体跟随行为应查本机版本手册；生产环境附加进程前还需考虑权限、性能和服务停顿。'
WHERE id=5076;

UPDATE question SET
 reference_answer='Logstash 输出插件应在 output 中按目标系统分别配置，并以所用 Logstash 与插件版本文档为准。以 Elasticsearch 7/8 常见部署为例：output { elasticsearch { hosts => ["http://elasticsearch:9200"] index => "app-%{+YYYY.MM.dd}" } }；Kafka 示例：output { kafka { bootstrap_servers => "kafka1:9092,kafka2:9092" topic_id => "app-events" codec => "json" } }。Elasticsearch 新版本不应照搬早期 document_type 配置，索引生命周期、数据流、认证和 TLS 按集群能力配置；Kafka 的 topic_id 指定主题，bootstrap_servers 只负责初始发现，生产还需 acks、重试、幂等及安全协议。两个输出可以并列，也可按字段或标签用 if 条件路由；敏感字段应在输出前过滤，并用多节点、持久队列、死信或重试策略处理背压与故障。',
 scoring_rubric='["给出与所用 Logstash 输出插件版本匹配的 output 配置","Elasticsearch 示例包含 hosts 与 index，未照搬已淘汰的 mapping type 配置","Kafka 示例使用 bootstrap_servers 与 topic_id，并说明主题、序列化和生产可靠性","说明并列或条件路由，以及认证、TLS、背压和失败处理"]'
WHERE id=1259;

UPDATE question SET
 scoring_rubric='["A：正确。db.collection.createIndex() 是现代 MongoDB Shell 创建索引的标准方法。","B：错误。ensureIndex() 是旧方法，自 MongoDB 3.0 起废弃，现代版本应使用 createIndex()。","C：错误。db.collection.indexes() 不是有效的 Shell 查看接口；查看索引使用 db.collection.getIndexes()。","D：错误。dropIndex() 用于删除指定索引，不用于创建索引。"]',
 explain_detail='【结论】选 A。db.collection.createIndex() 是当前 MongoDB Shell 创建索引的标准接口。\n\n【选项逐个剖析】\n| 选项 | 判断 | 原因 |\n|---|---|---|\n| A | 正确 | 例如 db.users.createIndex({ email: 1 }, { unique: true }) 创建 email 升序唯一索引。 |\n| B | 错误 | ensureIndex() 属于旧接口，自 MongoDB 3.0 起废弃，不应在新代码中继续推荐。 |\n| C | 错误 | indexes() 不是 MongoDB Shell 的有效查看方法；查看应使用 getIndexes()。 |\n| D | 错误 | dropIndex() 删除索引，例如 db.users.dropIndex("email_1")，不是创建操作。 |\n\n【补充】创建索引可指定 unique、sparse、partialFilterExpression、expireAfterSeconds 等选项，具体支持能力以服务器版本为准。唯一索引不会自动修复既有重复数据，大集合构建索引还需评估资源消耗与锁行为。'
WHERE id=1851;

UPDATE question SET
 stem='Kafka 消费者组内，为什么同一分区在同一时刻通常只分配给一个消费者？',
 options='[{"key":"A","text":"为了在组内明确分区所有权、避免组内并发消费同一分区并分摊负载；是否重复处理还取决于提交与失败恢复"},{"key":"B","text":"因为消费者组是唯一的标识符"},{"key":"C","text":"因为分区数必须等于消费者数"},{"key":"D","text":"以上都是"}]',
 reference_answer='A',
 scoring_rubric='["A：正确。组协调把一个分区在同一时刻分配给组内一个消费者，以便分摊分区和避免组内并发；这不等于端到端绝不重复。","B：错误。group.id 标识消费者组，不是单分区分配的唯一原因。","C：错误。消费者数可以少于或多于分区数，多余消费者可能空闲。","D：错误。B、C 均不成立，因此以上都是不成立。"]',
 explain_detail='【结论】选 A。Kafka 在消费者组内做分区分配，同一分区在同一时刻归一个组成员拉取，从而划分并行处理边界。\n\n【选项逐个剖析】\n| 选项 | 判断 | 原因 |\n|---|---|---|\n| A | 正确 | 分区所有权避免组内多个成员同时拉取同一分区，也让不同成员分担不同分区；重复投递仍需提交和恢复策略控制。 |\n| B | 错误 | group.id 用于区分消费者组，不解释单分区为何只分给一个成员。不同组可以各自消费同一分区。 |\n| C | 错误 | 分区数决定组内并行度上限，不要求与消费者数相等；消费者多于分区时会有成员无分区可消费。 |\n| D | 错误 | B、C 已错误，不能选择以上都是。 |\n\n【重复消费边界】自动或手动提交位移都可能因处理完成后未提交、提交后处理失败、再均衡等产生重复处理；事务和幂等生产也不自动让所有下游业务恰好一次。消费者需要幂等键、去重存储或事务性业务写入。'
WHERE id=2320;

-- 历史作答的分数与正误不变，仅替换已修复题目的详解缓存引用。
UPDATE answer_record ar
JOIN question q ON q.id=ar.question_id
SET ar.ai_feedback=JSON_SET(COALESCE(ar.ai_feedback,JSON_OBJECT()),'$.detailedAnswer',q.explain_detail)
WHERE q.id IN (1608,1611,1621,1622,1645,1676,1687,1709,2122,2872,3922,4421,5076,1851,2320)
  AND q.explain_detail IS NOT NULL;
