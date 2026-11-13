-- V26: 领域 77/78/79 练习题（共 14 道）
INSERT INTO question (id, knowledge_point_id, type, difficulty, stem, options, reference_answer, scoring_rubric, source, status) VALUES

-- ========== Domain 77: AI 大模型集成 ==========
(5896, 1516, 'SHORT_ANSWER', 4,
'Spring AI 是什么？它的 ChatClient、ChatModel、VectorStore 三个核心抽象分别做什么？',
NULL,
'Spring AI 是 Spring 官方的大模型集成框架，目标是用统一 API 屏蔽不同 LLM（OpenAI、通义、豆包等）的差异，让 Java 后端无需额外引入 Python 中间层。ChatModel 是底层模型接口，定义大模型的同步和流式对话能力；ChatClient 是高层 Fluent API 封装，用法类似 WebClient，业务开发通常直接使用 ChatClient；VectorStore 是向量存储的统一接口，支持 Milvus、PgVector、Redis Vector 等多种实现，是 RAG 的核心组件。Spring AI 与 Spring Boot 3.x 集成良好。',
'["Spring AI的定位:统一抽象屏蔽多LLM差异","ChatModel底层对话接口","ChatClient高层Fluent API封装","VectorStore向量存储统一接口","与Spring Boot良好集成"]',
'HUMAN', 'APPROVED'),

(5897, 1517, 'SHORT_ANSWER', 5,
'请描述 RAG 检索增强生成的完整链路，并说明每个环节的作用。为什么 RAG 能缓解 LLM 幻觉问题？',
NULL,
'RAG 完整链路：①文档加载（PDF/Word/DB → Document）；②文本切块（按 Token 或语义切分，例如 500～1000 Token/块）；③Embedding 向量化；④存入向量库（同时保存原始文本和元数据）；⑤在线检索（用户提问也向量化，通过 ANN 检索 Top-K 相关文档）；⑥组装 Prompt（System Prompt + 检索文档作为上下文 + 用户提问）；⑦调用 LLM 生成回答。RAG 缓解幻觉的核心原理是让 LLM 基于检索到的真实文档回答，而不是只依赖模型预训练时形成的记忆。但 RAG 不能 100% 消除幻觉——检索相关性不足、上下文窗口溢出、LLM 忽略上下文都可能导致幻觉。提升手段包括 Hybrid Search（向量+关键词）、Rerank 精排和 Query Rewriting。',
'["完整链路7环节","检索环节的ANN+TopK作用","组装Prompt把检索结果作为上下文注入","缓解幻觉=基于真实文档而非只靠预训练记忆","局限点:不能100%解决幻觉+优化手段"]',
'HUMAN', 'APPROVED'),

(5898, 1518, 'MULTIPLE_CHOICE', 4,
'关于向量数据库选型，以下说法正确的是？',
'["Milvus 支持大规模向量检索，但运维较复杂，适合大规模 RAG","PgVector 是 PostgreSQL 扩展，可复用现有数据库运维体系，但超大规模向量场景需评估性能","Redis Vector 内存受限，不适合任何生产 RAG","向量数据库只做语义检索，不能和关系查询混合"]',
'1,2',
'["Milvus大规模高性能正确","PgVector复用PostgreSQL生态、适合中小规模场景","Redis Vector在合适规模下可用于生产，不是完全不适合","PgVector支持关系+向量混合查询"]',
'HUMAN', 'APPROVED'),

(5899, 1519, 'SHORT_ANSWER', 5,
'什么是 Function Calling？Spring AI 中怎么让 LLM 调用你定义的 Java 方法？有什么安全风险？',
NULL,
'Function Calling 是 LLM 的核心工具调用能力：LLM 发现需要外部工具时输出结构化 JSON（函数名+参数），由应用层解析并调用真正的函数，再把结果回传给 LLM 继续生成。Spring AI 实现：在 Java 方法上加 @Tool 注解，并用 @ToolParam 描述参数，框架将工具元数据转换为大模型所需的函数定义，再根据模型返回的调用请求执行对应方法。@Tool 的 description 是 LLM 理解和选择工具的重要依据，写得越清楚，选对工具的概率越高。安全风险包括 Prompt Injection 诱导 LLM 调用危险工具。永远不要直接信任 LLM 输出，工具方法本身必须做权限校验（如 @PreAuthorize）、参数校验和审计，不能假设模型只会做正确的事。',
'["Function Calling定义和价值","@Tool+@ToolParam注解用法","Spring AI自动转换和处理调用","description对LLM选工具的重要性","安全风险+解法:工具做权限校验"]',
'HUMAN', 'APPROVED'),

(5900, 1521, 'SHORT_ANSWER', 5,
'从 Demo 到上线一个 AI 应用，你需要处理哪些生产级问题？至少说 4 个维度。',
NULL,
'至少四个维度：①Token 成本：不同模型和上下文档位价格差异明显。优化手段包括选择合适档位模型、缓存相同或相似请求的结果、压缩上下文、使用成本更低的 Embedding 模型。②延迟：LLM 单次响应可能达到秒级，远高于传统 API。可使用流式响应 SSE、异步任务、快速路径小模型 + 复杂请求大模型。③稳定性与降级：LLM API 会限流或故障，需要多 Provider 兜底、超时与重试控制、熔断降级，必要时返回模板回复。④安全：防范 Prompt Injection，后端 Function 必须二次鉴权；对敏感数据做 PII 脱敏并控制日志内容。⑤合规：根据金融、医疗、政务等行业要求选择合规模型和部署区域，并对输出做内容安全审核。',
'["成本维度:Token计费+选型+缓存","延迟维度:流式/异步/大小模型","稳定性:多Provider+降级+超时","安全:Prompt Injection+数据脱敏","合规:合规模型+内容审核"]',
'HUMAN', 'APPROVED'),

-- ========== Domain 78: DDD 领域驱动设计 ==========
(5901, 1522, 'SHORT_ANSWER', 5,
'DDD 战略设计产出的核心是什么？请解释限界上下文、上下文映射的几种关系模式，并说明限界上下文和微服务的关系。',
NULL,
'DDD 战略设计的核心产出是限界上下文（Bounded Context）和上下文映射图（Context Map）。限界上下文是业务边界，每个上下文有自己的模型、统一语言和团队职责。上下文映射描述上下文之间的关系，主要模式包括：①防腐层（ACL）：两个模型不兼容时，加一层适配器转换；②客户-供应商：上游提供能力给下游，下游需求向上游提出；③发布/订阅：通过事件驱动实现异步解耦；④共享内核：两个上下文谨慎共享一小块模型或代码；⑤遵奉者：下游只能遵从上游模型，例如接入外部支付。限界上下文与微服务的关系：限界上下文是业务概念（模型边界），微服务是部署形态。一个限界上下文可以是单体模块，也可以是一个微服务，或随演进进一步拆分。应先划业务边界，再选部署形态，不要反过来。',
'["限界上下文是业务边界核心产出","上下文映射图=关系描述","至少说出3种映射模式","限界上下文≠微服务:业务边界与部署形态","先划边界再选部署形态"]',
'HUMAN', 'APPROVED'),

(5902, 1523, 'MULTIPLE_CHOICE', 4,
'关于 DDD 战术设计，以下说法正确的是？',
'["值对象通常是不可变的，没有独立 ID，靠属性值判断相等","聚合根是聚合的唯一入口，外部只能通过聚合根访问内部对象","一个聚合可以跨事务随意修改","贫血模型是 DDD 推荐的模型风格"]',
'1,2',
'["值对象不可变、无独立ID正确","聚合根唯一入口正确","聚合内部一致性应由明确事务边界保障，不能随意跨事务修改","充血模型才符合DDD领域建模目标，贫血模型是常见反模式"]',
'HUMAN', 'APPROVED'),

(5903, 1525, 'SHORT_ANSWER', 5,
'DDD 在分布式微服务架构中如何落地？特别是跨服务的分布式事务问题怎么解决？',
NULL,
'DDD 微服务落地的核心是让服务边界对齐限界上下文，理想情况下一个限界上下文对应一个微服务，大型上下文也可继续拆分。跨上下文调用：同步用 RPC（OpenFeign/Dubbo），异步解耦用 MQ（RocketMQ/Kafka），也可采用 Materialized View 模式，订阅事件保存本地只读副本，避免频繁跨服务查询。分布式事务问题：DDD 不推荐用 2PC 把所有服务绑成一个大事务，而是在每个限界上下文内部用本地事务保证强一致，跨上下文采用最终一致性。典型方案是 SAGA：订单服务在本地事务中创建 PENDING 订单并可靠发布 OrderCreated 事件；库存服务订阅事件并预留库存，成功发布 StockReserved，失败发布 StockReserveFailed；订单服务根据事件将订单改为 CONFIRMED 或 CANCELLED。每一步都是单服务本地事务，并配套幂等、重试和补偿操作。',
'["限界上下文与微服务边界对应","跨上下文调用:RPC/MQ/Materialized View","核心原则:单服务本地事务+最终一致性","SAGA模式:补偿操作+事件驱动","避免用2PC跨服务大事务"]',
'HUMAN', 'APPROVED'),

(5904, 1527, 'MULTIPLE_CHOICE', 4,
'以下哪些是 DDD 的反模式？',
'["伪DDD：Repository只是MyBatis Mapper包装，Entity全是getter/setter","贫血模型：Entity只有getter/setter，业务逻辑全在Service","聚合根泛滥：每个Entity都是聚合根","CQRS：读写分离，命令侧和查询侧独立"]',
'1,2,3',
'["伪DDD只套用名词但没有领域建模实质","贫血模型是常见反模式","聚合根泛滥说明没有识别边界","CQRS是合理架构模式，不是DDD反模式"]',
'HUMAN', 'APPROVED'),

-- ========== Domain 79: Spring Security ==========
(5905, 1528, 'MULTIPLE_CHOICE', 4,
'关于 Spring Security 过滤器链，以下说法正确的是？',
'["Spring Security 本质是 Servlet Filter 链，请求按配置依次经过安全过滤器","SecurityContext 默认通过 ThreadLocal 持有，请求处理期间可获取","SecurityFilterChain 的 permitAll() 会让请求完全不经过 Security 过滤器","hasRole(ADMIN) 会自动添加 ROLE_ 前缀"]',
'1,2,4',
'["Filter链本质正确","SecurityContext默认使用ThreadLocal正确","permitAll只是授权放行，请求仍经过过滤器链；完全跳过需另行配置","hasRole自动添加ROLE_前缀正确"]',
'HUMAN', 'APPROVED'),

(5906, 1529, 'SHORT_ANSWER', 4,
'JWT 由哪三部分组成？HS256 与 RS256 签名有什么区别？为什么推荐 Access Token + Refresh Token 双令牌方案？',
NULL,
'JWT 三部分：Header（算法与令牌类型）、Payload（Claims，如 sub/iat/exp/roles）、Signature（对前两部分编码结果的签名），各部分使用 Base64URL 编码。HS256 与 RS256：HS256 使用对称密钥做 HMAC 签名，同一 secret 用于签名和验证，速度快，但所有验证方都必须安全持有 secret；RS256 使用 RSA 非对称密钥，私钥签名、公钥验证，公钥可分发，适合多服务验证，但运算成本更高。推荐双令牌：Access Token 短有效期（如 30min～2h），每次请求携带；Refresh Token 长有效期（如 7～30 天），只在刷新时使用，并应实施轮换和重用检测，可结合 Redis 做版本管理。好处是 Access Token 被盗后的影响窗口较短，Refresh Token 轮换也能降低被盗后的持续滥用风险，同时保留无状态访问令牌的优势。',
'["三部分Header.Payload.Signature及Base64URL编码","HS256对称密钥签名与RS256非对称密钥签名","双令牌方案:短有效期+长有效期配合","Refresh Token轮换机制","能结合密钥管理和令牌泄露风险说明"]',
'HUMAN', 'APPROVED'),

(5907, 1530, 'SHORT_ANSWER', 5,
'请描述 Spring Security + JWT 无状态认证的完整实现思路，至少涉及 SecurityConfig、自定义过滤器、登录接口、权限注解四个环节。',
NULL,
'①SecurityConfig：声明 SecurityFilterChain Bean，按业务需要关闭 CSRF，将 sessionManagement 设为 STATELESS，配置使用 BCrypt 的密码校验与 AuthenticationProvider，通过 addFilterBefore 把 JwtAuthFilter 放在 UsernamePasswordAuthenticationFilter 之前，并用 authorizeHttpRequests 配置 URL 权限。②JwtAuthFilter：继承 OncePerRequestFilter，从 Authorization Header 提取 Bearer Token，验证并解析 JWT，构造 Authentication 放入 SecurityContextHolder。③登录接口：POST /login，用 authenticationManager.authenticate 校验用户名密码，成功后签发 Access Token 和 Refresh Token 返回。④权限注解：@PreAuthorize("hasRole(''ADMIN'')") 检查角色，@PreAuthorize("hasAuthority(''order:create'')") 检查细粒度权限，Spring Security 从 SecurityContext 的 Authentication 中获取当前用户的 Authority 列表进行判断。关键是 Session 策略设为 STATELESS，并确保每个需要认证的请求都在过滤器中完成 Token 校验和 SecurityContext 设置。',
'["SecurityConfig:CSRF配置+STATELESS+JWT过滤器位置","JwtAuthFilter:提取Token→验证解析→构造Authentication→放SecurityContext","登录接口:AuthenticationManager认证→签发Token","@PreAuthorize角色/权限注解","无状态认证的必要配置"]',
'HUMAN', 'APPROVED'),

(5908, 1533, 'MULTIPLE_CHOICE', 4,
'以下哪些是 Spring Security + JWT 项目常见的安全加固要点？',
'["密码用 BCrypt 哈希存储，禁止明文或不可逆性不足的旧摘要算法","HS256 Secret 至少 256 位，用环境变量或配置中心管理，定期轮换","用户改密码后让旧 Token 立即失效，例如在 Redis 中保存版本号","JWT Payload 存用户手机号、身份证号等敏感信息方便校验"]',
'1,2,3',
'["BCrypt哈希存储正确","Secret长度和安全管理正确","改密码后版本号+1使旧Token失效正确","Payload只是Base64URL编码而非加密，敏感信息绝不能直接放入"]',
'HUMAN', 'APPROVED'),

(5909, 1534, 'MULTIPLE_CHOICE', 3,
'关于 Spring Security、Sa-Token、Shiro 三个框架的选型，以下说法正确的是？',
'["Apache Shiro 已停止演进（1.x 维护版），新项目不推荐","Sa-Token API 简洁，微服务跨服务鉴权是特色，学习成本较低","Spring Security Filter 链配置较复杂，但覆盖场景全面，与 Spring Cloud 整合良好","Spring Security 与 Sa-Token 都不支持 JWT，需要自己实现"]',
'1,2,3',
'["Shiro维护状态判断正确","Sa-Token简洁和微服务特色正确","Spring Security覆盖场景全面正确","两者都有JWT集成方案，不能笼统认为都要从零实现"]',
'HUMAN', 'APPROVED');
