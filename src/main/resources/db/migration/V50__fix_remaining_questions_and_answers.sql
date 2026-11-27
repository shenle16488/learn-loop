-- 补修首轮缓存审计中确认的客观题错误，并统一判分器实际使用的字母答案格式。

UPDATE question SET type='TRUE_FALSE',
 stem='只要给方法加上 synchronized，无论使用的监视器和共享状态如何，都能保证整个业务绝对线程安全。',
 options='[{"key":"A","text":"正确"},{"key":"B","text":"错误"}]', reference_answer='B',
 scoring_rubric='["A：错误。synchronized 只能对同一监视器保护的临界区提供互斥与相应 happens-before 保证；不同锁、锁外共享状态和多步业务仍需单独分析。","B：正确。是否线程安全取决于共享数据、锁的一致性及复合操作设计，不能由一个注解式关键字自动保证。"]', explain_detail=NULL WHERE id=1605;

UPDATE question SET type='SINGLE_CHOICE',
 stem='B+ 树索引的高扇出和较低树高，对磁盘存储查询最直接的收益是什么？',
 options='[{"key":"A","text":"减少定位目标数据所需的磁盘页访问和 I/O 次数"},{"key":"B","text":"保证任何查询都不访问磁盘"},{"key":"C","text":"保证写入永远不需要分裂节点"},{"key":"D","text":"消除所有内存占用"}]', reference_answer='A',
 scoring_rubric='["A：正确。较高扇出使树高较低，通常可用更少的页访问定位数据，从而减少磁盘 I/O；是否实际发生物理 I/O 还受缓存命中影响。","B：错误。缓冲池可能命中磁盘页，但 B+ 树不能保证任何查询都不访问磁盘。","C：错误。插入可能导致节点分裂，B+ 树不消除这一成本。","D：错误。索引本身也占用内存和存储。"]', explain_detail=NULL WHERE id=1610;

UPDATE question SET type='SINGLE_CHOICE',
 stem='缓存三大问题中，缓存穿透通常指什么？',
 options='[{"key":"A","text":"反复查询数据库中也不存在的数据，缓存无法形成有效命中，请求持续访问数据库"},{"key":"B","text":"一个已存在的热点 key 到期，大量请求同时回源"},{"key":"C","text":"大量 key 在同一时间集中失效"},{"key":"D","text":"缓存命中后返回了最新数据"}]', reference_answer='A',
 scoring_rubric='["A：正确。穿透的关键是目标数据在权威存储中也不存在，普通缓存未命中后请求反复落到数据库；可用短 TTL 空值缓存、输入校验或布隆过滤器等缓解。","B：错误。这更接近热点 key 失效导致的缓存击穿。","C：错误。大量 key 同时失效更接近缓存雪崩。","D：错误。正常命中不是缓存穿透。"]', explain_detail=NULL WHERE id=1612;

UPDATE question SET type='TRUE_FALSE',
 stem='在任何类型的链表中删除任何节点，都必须先找到该节点的前驱节点。',
 options='[{"key":"A","text":"正确"},{"key":"B","text":"错误"}]', reference_answer='B',
 scoring_rubric='["A：错误。删除单向链表的非头节点通常需要前驱，但删除头节点要更新头引用；双向链表节点若可直接取得前驱，也不必从头查找。","B：正确。是否需要以及能否直接获得前驱取决于链表类型、待删位置和已有引用，不能泛化为所有删除操作。"]', explain_detail=NULL WHERE id=1616;

UPDATE question SET type='SINGLE_CHOICE',
 stem='传统 Spring AOP 主要使用哪一组代理实现？',
 options='[{"key":"A","text":"JDK 动态代理与 CGLIB 代理"},{"key":"B","text":"反射代理与适配器代理"},{"key":"C","text":"远程过程调用代理与消息代理"},{"key":"D","text":"Servlet 过滤器与拦截器"}]', reference_answer='A',
 scoring_rubric='["A：正确。传统 Spring AOP 根据接口、配置和目标类型选择 JDK 动态代理或 CGLIB 子类代理。","B：错误。反射是底层技术之一，适配器是另一种设计模式，二者不是 Spring AOP 的两种主要代理实现。","C：错误。RPC 与消息通信不属于这里讨论的本地 AOP 代理选择。","D：错误。过滤器和拦截器可参与请求处理，但不是 Spring AOP 创建对象代理的两种机制。"]', explain_detail=NULL WHERE id=1631;

UPDATE question SET type='TRUE_FALSE',
 stem='只要发生线程或进程上下文切换，CPU 缓存就必然被硬件整体清空并全部失效。',
 options='[{"key":"A","text":"正确"},{"key":"B","text":"错误"}]', reference_answer='B',
 scoring_rubric='["A：错误。上下文切换可能降低缓存与 TLB 的局部性，但并不意味着硬件必然整体刷缓存；同进程线程切换还共享地址空间。","B：正确。性能影响取决于调度核心、地址空间、工作集和微架构，不能把局部性下降等同于强制整体失效。"]', explain_detail=NULL WHERE id=1671;

UPDATE question SET type='SINGLE_CHOICE',
 stem='在简单工厂模式中，以下哪项描述了核心机制？',
 options='[{"key":"A","text":"工厂根据参数或配置集中创建产品，调用方与具体构造过程解耦"},{"key":"B","text":"产品类负责创建多个工厂类"},{"key":"C","text":"每个调用方都必须直接 new 出全部具体产品"},{"key":"D","text":"工厂方法模式与抽象工厂模式都和简单工厂完全相同"}]', reference_answer='A',
 scoring_rubric='["A：正确。简单工厂把产品选择和构造集中起来，调用方依赖工厂而不是自行选择具体构造器。","B：错误。创建方向颠倒，不是简单工厂的职责。","C：错误。要求调用方直接构造具体产品会失去工厂封装的创建逻辑。","D：错误。三种模式在工厂数量、产品族和扩展方式上不同，不能混为一谈。"]', explain_detail=NULL WHERE id=1686;

UPDATE question SET type='TRUE_FALSE',
 stem='只要单例实例在类加载阶段完成创建，无论它之后是否包含共享可变状态，其全部使用方式都天然线程安全。',
 options='[{"key":"A","text":"正确"},{"key":"B","text":"错误"}]', reference_answer='B',
 scoring_rubric='["A：错误。类初始化机制能安全发布并创建单例，但不能自动保证后续对共享可变字段的读写和复合操作线程安全。","B：正确。应分别讨论实例创建安全与实例状态访问安全；不可变状态、同步或其他并发设计仍需按业务确定。"]', explain_detail=NULL WHERE id=1691;

UPDATE question SET type='SINGLE_CHOICE',
 stem='TCP 应用中一次读取可能得到多段应用消息或半段消息，其根本原因是什么？',
 options='[{"key":"A","text":"TCP 是字节流且不保留应用消息边界，应用又未定义长度、分隔符等 framing 规则"},{"key":"B","text":"只要两个发送调用之间没有时间间隔就必然粘包"},{"key":"C","text":"发送数据小于接收缓冲区就必然粘包"},{"key":"D","text":"发送数据大于接收缓冲区就必然只读到半条消息"}]', reference_answer='A',
 scoring_rubric='["A：正确。发送合并、TCP 分段和接收读取共同影响字节流呈现，应用必须用长度字段、分隔符或自描述协议识别边界。","B：错误。发送间隔不是粘包的充分或必要条件。","C：错误。缓冲区大小不能单独决定是否发生粘包。","D：错误。大数据可能被分段和分次读取，但结果仍取决于接收循环和时序，不能绝对化。"]', explain_detail=NULL WHERE id=1869;

UPDATE question SET type='SINGLE_CHOICE',
 stem='使用 Spring 声明式事务时，以下哪种配置和调用方式通常能让事务正常生效？',
 options='[{"key":"A","text":"业务操作使用不受事务管理器协调的非受管数据源"},{"key":"B","text":"方法抛出未配置 rollbackFor 的受检异常，并期望它默认回滚"},{"key":"C","text":"同类内部通过 this 调用带 @Transactional 的方法，期待绕过代理仍开启新事务"},{"key":"D","text":"外部调用方通过 Spring 代理调用 public 事务方法，数据源和事务管理器匹配，异常符合回滚规则"}]', reference_answer='D',
 scoring_rubric='["A：错误。非受管资源不会仅因方法有注解就自动纳入当前 Spring 事务。","B：错误。受检异常默认通常不回滚，需要按业务配置 rollbackFor；不能把它当作正确的默认回滚示例。","C：错误。同类 this 自调用通常绕过代理，改变传播级别也不会因此生效。","D：正确。外部代理调用、public 方法、受管数据源和匹配的事务管理器是常见生效前提，仍需按实际代理与框架配置验证。"]', explain_detail=NULL WHERE id=2295;

UPDATE question SET type='TRUE_FALSE',
 stem='TCP 三次握手的首个 SYN 报文中，协议强制要求确认号字段必须为 0。',
 options='[{"key":"A","text":"正确"},{"key":"B","text":"错误"}]', reference_answer='B',
 scoring_rubric='["A：错误。首个 SYN 的 ACK 标志位为 0，确认号字段不承载有效确认语义；常见实现通常填 0，但协议不是据此强制所有实现必须为 0。","B：正确。序列号字段承载 ISN，ISN 可以取 0；确认号是否显示为 0 要与 ACK 标志及字段语义区分。"]', explain_detail=NULL WHERE id=2349;

UPDATE question SET type='SINGLE_CHOICE',
 stem='在 RESTful API 中，请求语法错误或格式错误导致服务器无法解析时，最典型的状态码是什么？',
 options='[{"key":"A","text":"200 OK"},{"key":"B","text":"201 Created"},{"key":"C","text":"400 Bad Request"},{"key":"D","text":"404 Not Found"}]', reference_answer='C',
 scoring_rubric='["A：错误。200 表示成功，不表示请求格式错误。","B：错误。201 表示已创建资源。","C：正确。400 用于服务端认为请求语法、格式或参数无效而无法或不愿处理的典型场景。","D：错误。404 表示未找到目标资源，虽同属 4xx，但语义不同于请求格式错误。"]', explain_detail=NULL WHERE id=3119;

UPDATE question SET type='SINGLE_CHOICE',
 stem='在 DDD 中，限界上下文的主要作用是什么？',
 options='[{"key":"A","text":"界定统一语言和领域模型的适用范围，并通过上下文映射处理边界间集成"},{"key":"B","text":"保证每个上下文都必须独立部署为一个微服务"},{"key":"C","text":"消除所有跨团队协作成本"},{"key":"D","text":"要求所有上下文共用同一个模型和数据库"}]', reference_answer='A',
 scoring_rubric='["A：正确。限界上下文明确模型与术语在何处成立，上下文映射再描述不同模型之间的协作关系。","B：错误。业务模型边界与部署边界相关但不等同，一个上下文也可位于模块化单体。","C：错误。明确边界有助于协作，但不能消除全部组织和沟通成本。","D：错误。不同上下文可以有不同的模型，强行统一会破坏边界语义。"]', explain_detail=NULL WHERE id=3651;

UPDATE question SET type='SINGLE_CHOICE',
 stem='在 G1 中，达到或超过单个 Region 容量 50% 的对象通常如何分类和分配？',
 options='[{"key":"A","text":"按 Humongous 对象处理；若单个 Region 放不下，会占用连续的 Region"},{"key":"B","text":"一律作为普通小对象放入 Eden 的剩余空间"},{"key":"C","text":"达到 Region 容量 25% 就必须按 Humongous 处理"},{"key":"D","text":"无论对象多大都只能占用一个 Region"}]', reference_answer='A',
 scoring_rubric='["A：正确。G1 将达到或超过 Region 容量一半的对象视为 Humongous，大对象可使用连续 Region，需关注连续空间和回收压力。","B：错误。Humongous 有专门分配路径，不能一概按普通 Eden 小对象处理。","C：错误。常见阈值为 Region 容量的 50%，不是 25%。","D：错误。超过单个 Region 的对象需要多个连续 Region。"]', explain_detail=NULL WHERE id=3928;

UPDATE question SET type='TRUE_FALSE',
 stem='任何列表接口在依赖故障降级时，都应无条件返回空列表，并把它当作真实无数据处理。',
 options='[{"key":"A","text":"正确"},{"key":"B","text":"错误"}]', reference_answer='B',
 scoring_rubric='["A：错误。空列表表达业务为空，可能掩盖故障；订单、支付、库存等场景若据此继续处理会造成错误业务判断。","B：正确。兜底应按业务语义选择缓存、明确降级状态、默认值或异常；只有调用方能安全接受时，空列表才可作为可选策略。"]', explain_detail=NULL WHERE id=5835;

UPDATE question SET
 stem='请解释 TCP 三次握手和连接关闭过程，并说明为什么关闭不一定恰好四个报文，以及 TIME_WAIT 的作用。',
 reference_answer='## 三次握手\n\nTCP 用初始序列号 ISN 同步双方发送方向。典型过程为：客户端发送 `SYN, seq=x`；服务端回复 `SYN, seq=y, ACK=1, ack=x+1`；客户端再发送 `ACK=1, ack=y+1`。第三次握手让服务端确认客户端确实收到了它的 SYN，也能避免已失效的连接请求报文在网络中延迟到达后，服务端单方面建立旧连接。前两个报文的 SYN 各消耗一个序列号，所以后续确认使用 ISN 加一。\n\n```mermaid\nsequenceDiagram\n    participant C as 客户端\n    participant S as 服务端\n    C->>S: SYN，seq=x\n    S->>C: SYN，seq=y；ACK，ack=x+1\n    C->>S: ACK，ack=y+1\n```\n\n## 连接关闭与半关闭\n\nTCP 全双工的两个发送方向分别关闭。常见情形是主动关闭方发送 FIN，对端先 ACK；对端应用把剩余数据处理完后再发 FIN，主动关闭方最后 ACK，因此通常看到四个报文。ACK 只表示收到 FIN，不等于对端已经决定关闭自己的发送方向，这段时间可形成半关闭。\n\n关闭并非协议规定必须恰好四个报文：如果对端没有剩余数据且选择把对 FIN 的 ACK 与自己的 FIN 合并发送，就可能用三个报文完成；双方同时主动关闭时还会出现同时关闭流程。异常中止则可使用 RST，不走正常 FIN 四次挥手。\n\n```mermaid\nsequenceDiagram\n    participant A as 主动关闭方\n    participant B as 对端\n    A->>B: FIN\n    B->>A: ACK\n    Note over B: 仍可发送剩余数据\n    B->>A: FIN（满足条件时可与上一 ACK 合并）\n    A->>B: ACK\n```\n\n## TIME_WAIT\n\n通常是主动关闭方在发出最后 ACK 后进入 TIME_WAIT，常规等待时间为 2MSL，而不是固定由客户端承担。目的有两个：最后 ACK 若丢失，对端会重传 FIN，等待期间仍能再次确认；同时让本次连接四元组对应的旧报文尽量消亡，降低其误入后续新连接的概率。高并发服务不能仅靠粗暴缩短 tcp 相关内核参数解决问题，应结合连接复用、端口资源和具体操作系统语义评估。',
 scoring_rubric=JSON_ARRAY('说明 SYN、SYN+ACK、ACK 及双方 ISN 与确认号','说明第三次握手确认服务端 SYN 并防范延迟旧连接请求','说明全双工方向独立关闭及 ACK 后的半关闭状态','说明 ACK 与 FIN 可合并、同时关闭及 RST 等例外','说明通常由主动关闭方等待 2MSL','说明 TIME_WAIT 用于处理最后 ACK 丢失和旧报文消亡'), explain_detail=NULL
WHERE id=5933 AND type='SHORT_ANSWER';

-- 同一知识点中的近似重复题保留，但用题目上下文消除完全相同的题干。
UPDATE question SET stem='在 MyBatis Mapper XML 中，以下哪个选项正确描述了 #{} 与 ${} 的区别？' WHERE id=5060;
UPDATE question SET stem='在高并发系统的数据访问层中，以下哪个选项准确描述了缓存的主要作用？' WHERE id=5403;

-- 历史题目曾使用 1/2/3 作为答案键；判分器仅保留 A-Z，统一改为字母。
UPDATE question SET reference_answer = CASE id
 WHEN 5866 THEN 'AC' WHEN 5868 THEN 'ABC' WHEN 5871 THEN 'AD'
 WHEN 5873 THEN 'ABC' WHEN 5875 THEN 'ABC' WHEN 5877 THEN 'ABD'
 WHEN 5879 THEN 'ABD' WHEN 5881 THEN 'AD' WHEN 5883 THEN 'B'
 WHEN 5885 THEN 'BC' WHEN 5887 THEN 'BD' WHEN 5889 THEN 'ABC'
 WHEN 5891 THEN 'B' WHEN 5893 THEN 'C' WHEN 5895 THEN 'AC'
 WHEN 5898 THEN 'AB' WHEN 5902 THEN 'AB' WHEN 5904 THEN 'ABC'
 WHEN 5905 THEN 'ABD' WHEN 5908 THEN 'ABC' WHEN 5909 THEN 'ABC'
 WHEN 5910 THEN 'ABC' WHEN 5912 THEN 'ACD' WHEN 5913 THEN 'ABD'
 WHEN 5914 THEN 'AB' WHEN 5916 THEN 'ABC' WHEN 5918 THEN 'ACD'
 WHEN 5920 THEN 'ACD' WHEN 5924 THEN 'ABC' WHEN 5925 THEN 'ABC'
 WHEN 5931 THEN 'ABCE' WHEN 5932 THEN 'ABCD'
 ELSE reference_answer END
WHERE id IN (5866,5868,5871,5873,5875,5877,5879,5881,5883,5885,5887,5889,5891,5893,5895,5898,5902,5904,5905,5908,5909,5910,5912,5913,5914,5916,5918,5920,5924,5925,5931,5932);

UPDATE question SET options=JSON_SET(options,'$[0].key','A') WHERE JSON_UNQUOTE(JSON_EXTRACT(options,'$[0].key'))='1';
UPDATE question SET options=JSON_SET(options,'$[1].key','B') WHERE JSON_UNQUOTE(JSON_EXTRACT(options,'$[1].key'))='2';
UPDATE question SET options=JSON_SET(options,'$[2].key','C') WHERE JSON_UNQUOTE(JSON_EXTRACT(options,'$[2].key'))='3';
UPDATE question SET options=JSON_SET(options,'$[3].key','D') WHERE JSON_UNQUOTE(JSON_EXTRACT(options,'$[3].key'))='4';
UPDATE question SET options=JSON_SET(options,'$[4].key','E') WHERE JSON_UNQUOTE(JSON_EXTRACT(options,'$[4].key'))='5';
