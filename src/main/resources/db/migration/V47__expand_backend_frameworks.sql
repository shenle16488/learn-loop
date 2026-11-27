-- V47: 后端框架与 Web 工程（领域 83、知识点 1559-1568、题目 6001-6030）
-- 本迁移仅写入静态学习内容，不调用外部服务；知识卡 ID 由数据库自增。

INSERT INTO knowledge_domain (id, name, tech_stack, sort_order) VALUES
(83, '后端框架与 Web 工程', 'backend', 83);

INSERT INTO knowledge_point (id, domain_id, parent_id, name, difficulty, frequency, description) VALUES
(1559, 83, 0, 'Spring Boot 3自动配置与条件装配', 4, 5, 'AutoConfiguration.imports、条件注解、条件报告与自定义 starter'),
(1560, 83, 0, 'Spring MVC请求处理与参数绑定', 4, 5, 'DispatcherServlet、HandlerAdapter、参数解析、消息转换与异常处理'),
(1561, 83, 0, 'Spring Security 6过滤器链与方法安全', 5, 5, 'SecurityFilterChain、SecurityContext、认证授权与代理方法安全'),
(1562, 83, 0, 'MyBatis执行流程与插件', 4, 4, 'Mapper 代理、Executor、StatementHandler、拦截器签名与缓存边界'),
(1563, 83, 0, 'JPA/Hibernate持久化上下文与N+1', 5, 5, '实体状态、一级缓存、脏检查、关联加载与 N+1 治理'),
(1564, 83, 0, 'Netty Reactor与ByteBuf', 5, 4, 'EventLoop、ChannelPipeline、零拷贝边界、引用计数与背压'),
(1565, 83, 0, 'FastAPI依赖注入与异步', 4, 4, 'Depends、yield 清理、请求级缓存、事件循环与线程池'),
(1566, 83, 0, 'NestJS模块/管道/守卫/拦截器', 4, 4, '模块边界、依赖注入、执行顺序、校验与响应横切逻辑'),
(1567, 83, 0, 'Go net/http与中间件', 3, 4, 'Handler、ServeMux、Go 1.22 路由、中间件组合与服务端超时'),
(1568, 83, 0, 'gRPC/HTTP2与四种调用模式', 5, 4, 'HTTP/2 多路复用、Protobuf、一元与流式 RPC、截止时间和背压');

INSERT INTO knowledge_card (knowledge_point_id, title, content, source_ref) VALUES
(1559, 'Spring Boot 3 自动配置与条件装配：可覆盖的默认机制', '## 导读
自动配置的目标不是替业务做所有决定，而是在 classpath、属性和已有 Bean 满足条件时提供一套可覆盖的默认值。阅读本文后，应能解释 starter 与自动配置的区别、编写一个 Boot 3 starter，并通过条件报告定位“为什么 Bean 没有创建”。

## 核心概念
- **starter**：依赖与自动配置模块的集合，本身不等于 Bean。
- **自动配置类**：使用 `@AutoConfiguration` 标记，通常配合 `@EnableConfigurationProperties` 绑定配置。
- **条件装配**：`@ConditionalOnClass`、`@ConditionalOnMissingBean`、`@ConditionalOnProperty`、`@ConditionalOnWebApplication` 等在注册 Bean 前做判断。
- **用户优先**：默认 Bean 常加 `@ConditionalOnMissingBean`，让业务方显式声明的同类型 Bean 生效。
- **自动配置顺序**：`@AutoConfiguration(after = ..., before = ...)` 表达自动配置之间的处理顺序，不等同于所有 Bean 的运行时启动顺序。

```mermaid
flowchart TD
    A[启动 ApplicationContext] --> B[读取 AutoConfiguration.imports]
    B --> C[解析自动配置类与顺序]
    C --> D{条件是否全部满足}
    D -- 否 --> E[跳过并记录条件报告]
    D -- 是 --> F[处理配置属性与 Bean 方法]
    F --> G{Bean 方法条件是否满足 含 ConditionalOnMissingBean}
    G -- 否 --> H[跳过对应默认 Bean 并记录条件报告]
    G -- 是 --> I[注册默认 Bean 定义]
```

## 最小可运行示例：自定义 starter
自动配置模块提供 `DemoClient` 和配置属性，业务模块引入依赖后无需再写 Bean。

```java
@ConfigurationProperties(prefix = "demo.client")
public record DemoClientProperties(String endpoint, Duration timeout) {
    public DemoClientProperties {
        if (timeout == null) {
            timeout = Duration.ofSeconds(2);
        }
    }
}

public final class DemoClient {
    private final String endpoint;
    private final Duration timeout;
    public DemoClient(String endpoint, Duration timeout) {
        this.endpoint = endpoint;
        this.timeout = timeout;
    }
    public String endpoint() { return endpoint; }
    public Duration timeout() { return timeout; }
}

@AutoConfiguration
@ConditionalOnClass(DemoClient.class)
@EnableConfigurationProperties(DemoClientProperties.class)
@ConditionalOnProperty(prefix = "demo.client", name = "enabled",
        havingValue = "true", matchIfMissing = true)
public class DemoClientAutoConfiguration {
    @Bean
    @ConditionalOnMissingBean
    DemoClient demoClient(DemoClientProperties properties) {
        return new DemoClient(properties.endpoint(), properties.timeout());
    }
}
```

在自动配置模块的 `src/main/resources/META-INF/spring/org.springframework.boot.autoconfigure.AutoConfiguration.imports` 中写入：

```text
com.example.demo.DemoClientAutoConfiguration
```

业务侧配置如下；`endpoint` 应由实际环境提供，示例不包含任何密钥。

```yaml
demo:
  client:
    enabled: true
    endpoint: http://localhost:8081
    timeout: 2s
```

调试时可在本地设置 `debug: true` 查看 Condition Evaluation Report；也可引入 Actuator 并在受控环境开放 `conditions` 端点。不要把包含敏感配置的完整报告暴露到公网。

## 方案与版本对比
| 方案或版本 | 自动配置登记方式 | 适用说明 |
|---|---|---|
| Boot 2.6 及更早 | `META-INF/spring.factories` 中的 `EnableAutoConfiguration` 键 | 老项目常见形式 |
| Boot 2.7 | 新的 `AutoConfiguration.imports` 与旧机制可过渡 | 可先迁移登记文件再升 Boot 3 |
| Boot 3.x | 使用 `AutoConfiguration.imports` 注册自动配置 | 基于 Spring Framework 6、Jakarta 命名空间和 Java 17+；不要仍只登记旧键 |
| `@Component` 普通配置 | 依赖组件扫描 | 不适合需要按需启用的通用 starter，易侵入业务扫描范围 |
| `@Import` 显式导入 | 由业务明确选择 | 可控，但失去 starter 的自动发现便利 |

注意：`spring.factories` 并未从所有 Spring 机制中消失，只是 Boot 3 不再用它登记自动配置。带 `@ConditionalOnClass` 的 `@Bean` 方法若直接以缺失类型作为返回类型，还可能在条件求值前触发类加载问题；可把该 Bean 方法隔离到独立的嵌套自动配置中。

## 常见误区
1. **引入 starter 就一定会创建 Bean**：属性、classpath、Web 应用类型和用户 Bean 都可能让条件不成立。
2. **`@ConditionalOnMissingBean` 是绝对防重**：它依赖处理顺序、Bean 类型与名称等条件；不应靠它补救混乱的配置边界。
3. **`@AutoConfigureOrder` 能控制所有初始化顺序**：它主要约束自动配置处理顺序，不能替代码理 Bean 依赖。
4. **把业务密钥写进 starter 默认值**：默认配置只能放非敏感、可覆盖的值，凭据由环境或密钥系统提供。

## 实战检查清单
- [ ] imports 文件的包名、文件名与资源目录完全正确，并已打入最终 JAR。
- [ ] 自动配置类可被条件独立评估，缺失可选依赖时不会提前加载其类型。
- [ ] 默认 Bean 使用精确类型，并允许业务覆盖；多个候选 Bean 场景有明确限定策略。
- [ ] 配置属性包含合理默认值、类型转换和必要的启动期校验。
- [ ] 用开启、关闭、用户覆盖、缺失依赖四组测试验证条件报告和实际 Bean。
- [ ] starter 不包含环境密钥，不依赖业务包扫描，不随意改变全局 Bean 顺序。', 'Spring Boot 3 Reference: Auto-configuration、Creating Your Own Auto-configuration、Condition Evaluation Report');

INSERT INTO knowledge_card (knowledge_point_id, title, content, source_ref) VALUES
(1560, 'Spring MVC 请求处理与参数绑定：从 DispatcherServlet 到返回值', '## 导读
Spring MVC 的核心不是注解字符串匹配，而是一条可扩展的处理链：先找到处理器，再由适配器调用，参数解析器和消息转换器负责把 HTTP 数据变成 Java 对象，最后处理返回值或异常。理解这条链，才能判断 400、404、415 和参数为 null 分别发生在哪一层。

## 核心概念
- `DispatcherServlet`：前端控制器，统一接收请求并协调各组件。
- `HandlerMapping`：根据 URL、HTTP 方法、headers 等映射到 `HandlerMethod`。
- `HandlerAdapter`：调用具体处理器；注解控制器由相应适配器处理。
- `HandlerMethodArgumentResolver`：处理 `@PathVariable`、`@RequestParam`、`@RequestBody` 等参数。
- `HttpMessageConverter`：在 JSON、XML、表单等表示与 Java 对象之间转换，并参与 Content-Type 协商。
- `HandlerMethodReturnValueHandler` 与 `HandlerExceptionResolver`：分别处理返回值和异常。

```mermaid
sequenceDiagram
    participant C as Client
    participant D as DispatcherServlet
    participant M as HandlerMapping
    participant A as HandlerAdapter
    participant R as ArgumentResolver
    participant H as Controller
    C->>D: HTTP 请求
    D->>M: 查找处理器
    M-->>D: HandlerMethod 与拦截器链
    D->>A: 调用处理器
    A->>R: 解析并校验参数
    R->>R: 必要时使用 HttpMessageConverter
    A->>H: 执行 Controller 方法
    H-->>A: 返回值或抛异常
    A-->>D: 消息转换或异常解析
    D-->>C: HTTP 响应
```

## 最小可运行示例
以下接口同时展示路径变量、请求参数、JSON 请求体和 Bean Validation。项目引入 `spring-boot-starter-web`、`spring-boot-starter-validation`，以 Spring Boot 3 和 Java 17+ 运行。

```java
@SpringBootApplication
public class MvcApplication {
    public static void main(String[] args) {
        SpringApplication.run(MvcApplication.class, args);
    }
}

public record CreateOrderRequest(
        @NotBlank String sku,
        @Min(1) int quantity) {}

public record OrderResponse(long id, String sku, int quantity, boolean preview) {}

@RestController
@RequestMapping("/api/orders")
class OrderController {
    @PostMapping("/{orderId}")
    OrderResponse create(@PathVariable long orderId,
                         @RequestParam(defaultValue = "false") boolean preview,
                         @Valid @RequestBody CreateOrderRequest request) {
        return new OrderResponse(orderId, request.sku(), request.quantity(), preview);
    }
}
```

请求必须使用 `POST /api/orders/42?preview=true`、`Content-Type: application/json`，请求体包含 `sku` 和正整数 `quantity`。`@RequestBody` 默认必需；缺少 JSON 或 JSON 无法转换时，不会进入业务方法。`@Valid` 校验失败由 MVC 异常机制处理，生产项目可再用 `@RestControllerAdvice` 统一错误结构，但不要把内部堆栈直接返回客户端。

其他绑定方式要按语义选择：`@ModelAttribute` 适合从请求参数绑定对象，`@RequestPart` 适合 multipart 中的 JSON 或文件部分，`@RequestHeader` 和 `@CookieValue` 读取对应元数据。不要用一个巨型方法签名代替清晰的输入模型。

## 方案与版本对比
| 方案或版本 | 特点 | 选择建议 |
|---|---|---|
| Spring Boot 2 / Framework 5 | 常见 Jakarta 迁移前代码使用 `javax.validation`、`javax.servlet` | 老项目按原依赖矩阵维护 |
| Spring Boot 3 / Framework 6 | 使用 `jakarta.validation`、`jakarta.servlet`，Java 17+ | 示例采用此基线；迁移时同步升级第三方依赖 |
| `@RequestParam` | 单个查询或表单参数，支持默认值和类型转换 | 少量标量参数最直观 |
| `@ModelAttribute` | 将多个参数绑定到对象 | 表单或多字段查询更合适 |
| `@RequestBody` | 通过消息转换器读取请求体 | JSON API 首选，配合 `@Valid` |
| `@RequestPart` | 处理 multipart 的指定部分 | 文件与结构化元数据混合上传 |
| `ResponseEntity` | 显式控制状态码、headers 和 body | 需要动态响应元数据时使用 |

默认参数名解析依赖编译保留的参数名信息；若运行环境未保留，显式写 `@RequestParam("page")`、`@PathVariable("id")` 更稳妥。集合校验、嵌套对象校验还需要 `@Validated`、`@Valid` 放到正确位置。

## 常见误区
1. **JSON 字段名和 Java 属性一定自动一致**：命名策略、Jackson 模块、构造器与 record 支持都会影响绑定； unknown 字段是否报错也取决于配置。
2. **`@RequestParam` 能读取 JSON body**：它主要读取查询或表单参数，JSON body 应使用 `@RequestBody`。
3. **Controller 返回对象就一定会变成 JSON**：还受 `@RestController`、消息转换器、Accept 与 Content-Type 协商影响。
4. **校验失败仍会执行 Controller**：方法参数校验在调用前完成；嵌套对象未加 `@Valid` 则可能不会级联校验。
5. **统一异常响应等于打印全部异常**：客户端需要稳定错误码，服务端需要受控日志，两者不能混为一谈。

## 实战检查清单
- [ ] 路由方法、路径变量、查询参数、Content-Type 与 Accept 的测试均已覆盖。
- [ ] 请求 DTO 有明确约束，嵌套对象和集合元素按需级联校验。
- [ ] 400、404、405、415 与业务异常的响应结构可区分且稳定。
- [ ] 时间、枚举、自定义类型转换失败时有可理解的错误信息。
- [ ] 文件上传设置大小限制，并验证 multipart 各部分的类型。
- [ ] 不在响应中泄露堆栈、SQL 或敏感请求头，参数日志经过脱敏。', 'Spring Framework 6 Web MVC Reference、Spring Boot 3 Web Documentation、Jakarta Bean Validation');

INSERT INTO knowledge_card (knowledge_point_id, title, content, source_ref) VALUES
(1561, 'Spring Security 6 过滤器链与方法安全：两层授权边界', '## 导读
Spring Security 6 的 Web 安全由 Servlet 过滤器链承载，方法安全则由代理拦截方法调用。URL 放行不代表整个过滤器链被跳过，Controller 已鉴权也不代表内部 Service 方法天然安全。两层应分工：Web 层处理认证与粗粒度授权，领域服务保护关键业务能力。

## 核心概念
- `DelegatingFilterProxy`：把 Servlet 容器中的 `springSecurityFilterChain` 委托给 Spring Bean。
- `FilterChainProxy`：按请求匹配一个或多个 `SecurityFilterChain`，并调用其中的安全过滤器。
- `Authentication`：表示当前认证信息，包含 principal、credentials 和 authorities；认证后不应把 credentials 当作长期可用数据。
- `SecurityContextHolder`：默认通过 ThreadLocal 策略保存当前上下文，异步场景需要显式传播。
- `AuthorizationFilter`：在 Security 6 的 `authorizeHttpRequests` 模型中执行请求授权。
- `@PreAuthorize`、`@PostAuthorize`、`@PreFilter`、`@PostFilter`：由方法安全机制在代理边界执行；优先使用前两种，集合适用过滤注解要谨慎评估性能。

```mermaid
flowchart LR
    A[Servlet 请求] --> B[DelegatingFilterProxy]
    B --> C[FilterChainProxy]
    C --> D[匹配的 SecurityFilterChain]
    D --> E[认证与上下文过滤器]
    E --> F[AuthorizationFilter]
    F --> G[DispatcherServlet]
    G --> H[Controller]
    H --> I{Service 代理方法}
    I --> J[PreAuthorize 等方法拦截]
    J --> K[领域方法]
```

## 结构完整示例：无状态 API 与方法授权
下面是 Spring Security 6 的组件式配置，不使用已移除的 `WebSecurityConfigurerAdapter`。示例采用 HTTP Basic 仅为了展示链配置；真实系统应接入明确的身份提供方、TLS 和凭据管理。

```java
@Configuration
@EnableWebSecurity
@EnableMethodSecurity
public class SecurityConfig {
    @Bean
    SecurityFilterChain apiSecurityFilterChain(HttpSecurity http) throws Exception {
        http
            .csrf(AbstractHttpConfigurer::disable)
            .sessionManagement(session ->
                session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
            .authorizeHttpRequests(authorize -> authorize
                .requestMatchers("/api/public/**").permitAll()
                .requestMatchers("/api/admin/**").hasRole("ADMIN")
                .anyRequest().authenticated())
            .httpBasic(Customizer.withDefaults());
        return http.build();
    }
}

@Service
public class OrderQueryService {
    @PreAuthorize("hasAuthority(''order:read'')")
    public String findOrder(long id) {
        return "order-" + id;
    }
}
```

关闭 CSRF 只适用于不依赖浏览器 Cookie 自动认证、且已评估跨站请求风险的场景，不能把它当作无状态 API 的固定口号。`permitAll()` 表示授权阶段允许匿名访问，请求仍会经过已配置的安全过滤器。多个 `SecurityFilterChain` 应使用 `securityMatcher` 限定范围，并用 `@Order` 明确优先顺序，避免更宽的链先匹配。

方法安全默认通过代理生效：同类内部自调用通常绕过代理；`final` 方法、错误的 Bean 创建方式也可能让注解不生效。响应式应用需使用对应的 Reactive Security 配置和上下文传播方式，不能照搬 Servlet ThreadLocal 结论。

## 方案与版本对比
| 方案或版本 | 配置模型 | 迁移与选择要点 |
|---|---|---|
| Spring Security 5 老项目 | 常见继承 `WebSecurityConfigurerAdapter`，使用 `antMatchers` | 先识别认证管理器和请求匹配行为，再迁移 |
| Spring Security 6 | 声明 `SecurityFilterChain` Bean，使用 `requestMatchers` 和 `authorizeHttpRequests` | 示例基线；组件式配置支持多条链 |
| URL 授权 | 在过滤器链内按请求匹配 | 适合入口边界与静态资源规则 |
| 方法安全 | 在 Spring 代理调用边界执行 SpEL 授权 | 适合保护领域能力，但要处理自调用与上下文 |
| 基于角色的 `hasRole` | 默认补 `ROLE_` 前缀 | 数据库角色值和表达式必须一致 |
| 基于权限的 `hasAuthority` | 精确匹配 authority | 更适合 `order:read` 这类细粒度权限 |

## 常见误区
1. **`permitAll` 等于不过滤**：只是授权允许，日志、认证解析等过滤器仍可能执行。
2. **Controller 安全就足够**：消息消费者、内部任务或其他入口可能直接调用 Service，关键方法仍需授权。
3. **方法注解加在同类任意调用上都生效**：自调用绕过代理是高频漏洞。
4. **异步线程天然继承 SecurityContext**：默认 ThreadLocal 不会自动跨线程，必须使用框架支持的传播机制。
5. **禁用 CSRF 总是安全**：基于 Cookie 的浏览器认证一旦禁用，可能重新暴露跨站请求伪造风险。

## 实战检查清单
- [ ] 每条 `SecurityFilterChain` 的匹配范围、顺序和最终 `anyRequest` 规则明确。
- [ ] 匿名、普通用户、管理员、越权访问均有集成测试，不只测试登录成功。
- [ ] 角色前缀和 authority 命名一致，方法安全覆盖关键 Service 入口。
- [ ] 已检查自调用、异步执行、定时任务和消息消费者的身份上下文。
- [ ] CSRF、CORS、Session 策略按真实认证方式配置，而非机械复制模板。
- [ ] 认证失败与授权失败响应可区分，日志不记录密码、完整令牌或敏感 claims。', 'Spring Security 6 Reference: Servlet Architecture、Authorization、Method Security');

INSERT INTO knowledge_card (knowledge_point_id, title, content, source_ref) VALUES
(1562, 'MyBatis 执行流程与插件：在正确扩展点拦截', '## 导读
MyBatis 用 Mapper 接口提供类型安全入口，底层仍要完成 SQL 解析、参数设置、JDBC 执行和结果映射。插件是基于 JDK 动态代理的责任链扩展，不是任意修改框架行为的魔法。只有掌握四大可拦截对象和签名，才能避免分页、审计、脱敏插件相互破坏。

## 核心概念
- `SqlSessionFactory`：线程安全、通常应用级单例，保存配置并创建 `SqlSession`。
- `SqlSession`：一次工作单元的入口，非线程安全；Spring 集成会按事务管理其实际生命周期。
- `MapperProxy`：把 Mapper 接口方法调用转换为 `MapperMethod` 执行。
- `Executor`：协调 SQL 执行、事务和本地缓存，常见实现有 `SimpleExecutor`、`ReuseExecutor`、`BatchExecutor`。
- `StatementHandler`：处理 JDBC `Statement`，并协同 `ParameterHandler` 和 `ResultSetHandler`。
- 一级缓存默认位于 SqlSession 范围；二级缓存按 namespace 共享，需要显式开启并承担一致性和序列化成本。

```mermaid
flowchart TD
    A[Mapper 接口调用] --> B[MapperProxy / MapperMethod]
    B --> C[SqlSession]
    C --> D[Executor]
    D --> E[StatementHandler]
    E --> P[prepare 创建 JDBC Statement]
    P --> Q[ParameterHandler 设置参数]
    Q --> R[StatementHandler 执行 SQL]
    R --> S[查询时由 ResultSetHandler 映射结果]
    S --> I[返回实体或集合]
    R --> U[更新时返回更新计数]
    D -. 插件代理 .-> J[Interceptor 责任链]
    E -. 插件代理 .-> J
```

## 结构完整示例：Mapper 与更新审计插件
以下代码适用于 MyBatis 3.5 与相应 Spring Boot 3 starter。审计只记录语句 ID 和参数类型，不打印可能含敏感数据的参数值。

```java
@Mapper
public interface UserMapper {
    @Select("SELECT id, name FROM app_user WHERE id = #{id}")
    Map<String, Object> findById(@Param("id") long id);

    @Update("UPDATE app_user SET name = #{name} WHERE id = #{id}")
    int rename(@Param("id") long id, @Param("name") String name);
}

@Intercepts({
    @Signature(type = Executor.class, method = "update",
        args = {MappedStatement.class, Object.class})
})
@Component
public final class UpdateAuditInterceptor implements Interceptor {
    private static final Logger log = LoggerFactory.getLogger(UpdateAuditInterceptor.class);

    @Override
    public Object intercept(Invocation invocation) throws Throwable {
        MappedStatement statement = (MappedStatement) invocation.getArgs()[0];
        long start = System.nanoTime();
        try {
            return invocation.proceed();
        } finally {
            long elapsedMicros = (System.nanoTime() - start) / 1_000;
            log.info("mapper statement={} elapsedMicros={}",
                statement.getId(), elapsedMicros);
        }
    }

    @Override
    public Object plugin(Object target) {
        return Plugin.wrap(target, this);
    }
}
```

`@Signature` 的 `method` 和 `args` 必须精确匹配目标接口的方法重载。Spring Boot starter 会发现容器中的 `Interceptor` 并注册到 MyBatis 配置；非 Spring 项目也可在 XML 的 `<plugins>` 中登记。插件实例可能被多线程共享，不要保存单次请求的可变字段。

若需改写 SQL，通常应在明确的 `StatementHandler` 或 `Executor` 方法扩展点操作，并使用 `MetaObject`、`BoundSql` 等框架 API。字符串替换 SQL 容易破坏参数占位符和方言语义，不应作为通用方案。

## 方案与版本对比
| 方案或版本 | 特点 | 注意事项 |
|---|---|---|
| MyBatis 3.5.x | 提供本文 Executor、插件、缓存等核心 API | 插件签名以实际 3.5.x 接口为准 |
| mybatis-spring-boot-starter 2.x | 面向 Spring Boot 2 系列 | 不应直接当作 Boot 3 集成依赖 |
| mybatis-spring-boot-starter 3.x | 面向 Spring Boot 3、Jakarta 生态 | 具体补丁版本按官方兼容矩阵选择 |
| `SimpleExecutor` | 每次执行创建新的 Statement | 默认执行器，行为直观 |
| `ReuseExecutor` | 按 SQL 复用 Statement | 需理解复用范围和资源释放 |
| `BatchExecutor` | 批处理更新 | 返回更新计数和结果行为与逐条执行不同，查询不等同于批量更新 |
| 一级缓存 | SqlSession 范围 | Spring 事务边界会影响实际生命周期 |
| 二级缓存 | Mapper namespace 范围 | 多实例、多表更新下的一致性需额外设计 |

## 常见误区
1. **Mapper 接口就是 SQL 执行器**：它只是代理入口，真正链路还包括 Executor 和 StatementHandler。
2. **插件能拦截 Mapper 接口的所有方法**：插件代理的是规定的四个 MyBatis 对象，不是业务 Mapper 本身。
3. **在插件里随意吞异常**：会破坏事务回滚；审计插件应保留原异常语义。
4. **二级缓存总是提升性能**：写频繁、跨 namespace 更新或多实例部署可能导致旧数据和额外开销。
5. **`#{}` 与 `${}` 可以互换**：`#{}` 使用预编译参数；`${}` 直接文本替换，只有严格白名单的标识符场景才考虑后者。

## 实战检查清单
- [ ] 插件拦截类型、方法名和参数数组与实际 MyBatis 版本完全一致。
- [ ] 每次调用恰好执行一次 `invocation.proceed()`，异常不被吞掉或错误包装。
- [ ] 插件无请求级可变状态，并验证多个插件的顺序和嵌套行为。
- [ ] 分页插件在真实数据库方言、排序和复杂关联 SQL 下通过测试。
- [ ] SQL 参数全部优先使用 `#{}`，动态标识符经过严格白名单。
- [ ] 一级、二级缓存边界与事务一致，多实例环境没有依赖本地缓存保证一致性。', 'MyBatis 3 Reference: Configuration、Mappers、Plugins、Cache、MyBatis Spring Boot Starter Documentation');

INSERT INTO knowledge_card (knowledge_point_id, title, content, source_ref) VALUES
(1563, 'JPA/Hibernate 持久化上下文与 N+1：先识别加载边界', '## 导读
JPA 的 `EntityManager` 不只是 SQL 包装器，它维护持久化上下文：同一事务内实体身份、状态和快照都由它管理。N+1 往往并非 Hibernate 自动生成“坏 SQL”，而是代码先查 N 个主体，再逐个触发懒加载。解决前要区分对象图访问和分页查询的真实需求。

## 核心概念
- **Transient**：刚 new 出来、尚未与持久化上下文关联。
- **Managed**：由当前 `EntityManager` 管理，提交前可根据快照进行脏检查并生成更新。
- **Detached**：曾有持久化身份，但当前上下文已关闭或实体被清除。
- **Removed**：已标记删除，flush 时生成删除操作。
- **一级缓存**：持久化上下文内按实体类型和标识维护，保证同一上下文中的身份一致性。
- **懒加载**：访问未初始化代理或集合时可能执行 SQL；事务外访问还可能触发 `LazyInitializationException`。

```mermaid
sequenceDiagram
    participant S as Service
    participant R as Repository
    participant P as PersistenceContext
    participant D as Database
    S->>R: 查询订单列表
    R->>D: SELECT orders，得到 N 行
    R->>P: 管理 N 个订单实体
    loop 遍历 N 个订单并读取 customer.name
        S->>P: 访问未初始化 customer 代理
        P->>D: SELECT customer WHERE id=?
    end
    Note over S,D: 1 次主查询 + 最多 N 次关联查询
```

## 结构完整示例：JPQL fetch join 消除单次列表的 N+1
Spring Boot 3 使用 Jakarta Persistence 与 Hibernate 6。实体名使用 `PurchaseOrder`，避免与部分数据库关键字混淆。

```java
@Entity
public class Customer {
    @Id private Long id;
    private String name;
    protected Customer() {}
    public String getName() { return name; }
}

@Entity
public class PurchaseOrder {
    @Id private Long id;
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    private Customer customer;
    protected PurchaseOrder() {}
    public Long getId() { return id; }
    public Customer getCustomer() { return customer; }
}

public interface PurchaseOrderRepository extends JpaRepository<PurchaseOrder, Long> {
    @Query("select o from PurchaseOrder o join fetch o.customer")
    List<PurchaseOrder> findAllWithCustomer();
}

public record OrderView(long id, String customerName) {}

@Service
public class OrderQueryService {
    private final PurchaseOrderRepository repository;
    public OrderQueryService(PurchaseOrderRepository repository) {
        this.repository = repository;
    }

    @Transactional(readOnly = true)
    public List<OrderView> list() {
        return repository.findAllWithCustomer().stream()
            .map(order -> new OrderView(order.getId(), order.getCustomer().getName()))
            .toList();
    }
}
```

该示例在一次只读事务中完成关联加载与 DTO 转换，避免 Controller 序列化时再触发懒加载。若只需要两个标量字段，直接写 `select new ...OrderView(o.id, o.customer.name)` 的 DTO 投影通常更清晰，避免加载完整实体。

集合关联需要特别谨慎：对集合 `join fetch` 同时分页可能改为内存分页或产生重复行；同时 fetch 多个 `List` 包集合还可能触发 `MultipleBagFetchException`。可改为两阶段查询、`Set`、合适的 `@BatchSize`，或基于业务键先分页查 ID 再查完整对象。不要盲目把所有关联改成 EAGER，这只会把 N+1 变成不受控的大对象图。

## 方案与版本对比
| 方案或版本 | 特点 | 使用建议 |
|---|---|---|
| Boot 2 + Hibernate 5 | 常见 `javax.persistence` 模型 | 老系统按原依赖矩阵维护 |
| Boot 3 + Hibernate 6 | 使用 `jakarta.persistence`，JPQL 与标准 API 基于 Jakarta Persistence 3.x | 示例基线；升级需验证 HQL、方言与结果映射变化 |
| 默认 LAZY | 使用时加载关联 | 保持小查询，但必须设计好事务和 DTO 边界 |
| `join fetch` | 一条 JPQL 明确抓取对象图 | 适合单次查询；集合分页和多个 bag 需谨慎 |
| `@EntityGraph` | 声明查询时抓取的属性路径 | 可复用加载计划，底层 SQL 仍需验证 |
| `@BatchSize` | 一批代理或集合一起加载 | 将 N+1 降为分批查询，不等于一次查询 |
| DTO 投影 | 只选择需要的列 | 报表、列表接口优先考虑，避免脏检查开销 |

## 常见误区
1. **一级缓存是跨用户全局缓存**：它属于持久化上下文，不应被当作分布式缓存。
2. **调用 save 才一定更新实体**：Managed 实体会在 flush 时脏检查，误修改也可能被写入。
3. **加 `join fetch` 就解决所有 N+1**：集合分页、多层对象图和多个 bag 会带来新问题。
4. **Open EntityManager in View 是根治方案**：它可能把 SQL 延迟到视图渲染阶段，只是隐藏问题，不能替代加载设计。
5. **看到 SQL 数量多就只调批大小**：还要检查重复实体、无用字段和事务范围，必要时改 DTO 查询。

## 实战检查清单
- [ ] 用 SQL 日志或观测工具统计每个接口的真实查询次数，而非只看 JPQL。
- [ ] 所有懒加载访问都有明确事务边界，不在序列化阶段偶然触发 SQL。
- [ ] Managed 实体修改符合预期，只读查询使用只读事务或 DTO 投影。
- [ ] 集合分页、多个 bag、关联去重分别做过集成测试。
- [ ] 批量抓取有合理 batch size，并验证内存与 SQL IN 长度。
- [ ] 以真实数据量检查返回行数、数据库耗时、序列化成本和对象图大小。', 'Jakarta Persistence 3.1 Specification、Hibernate 6 ORM User Guide、Spring Data JPA Reference');

INSERT INTO knowledge_card (knowledge_point_id, title, content, source_ref) VALUES
(1564, 'Netty Reactor 与 ByteBuf：事件循环、管线和内存所有权', '## 导读
Netty 把连接事件组织为 Channel 上的事件流，由 EventLoop 串行驱动 ChannelPipeline。ByteBuf 则提供带读写索引、可直接内存分配和引用计数的缓冲区。高吞吐的关键不是“用了 NIO”，而是避免阻塞 EventLoop、正确转移缓冲区所有权，并让写入速度受控。

## 核心概念
- **Boss/EventLoopGroup**：在典型服务端模型中接受连接；**Worker** 处理已注册 Channel 的 I/O 事件。具体线程数量由配置和传输实现决定。
- `EventLoop`：一个 Channel 的事件通常固定由同一 EventLoop 执行，从而减少 ChannelHandler 内的并发竞争。
- `ChannelPipeline`：Inbound 与 Outbound 处理器组成双向责任链，解码、业务、编码顺序必须与协议一致。
- `ByteBuf`：维护 `readerIndex` 和 `writerIndex`，读操作推进读索引，写操作推进写索引。
- **引用计数**：池化或直接缓冲区通常需要按所有权规则 `retain`/`release`；GC 不能替代及时归还。
- **可写性**：`Channel.isWritable()` 与高、低写水位线帮助控制发送队列增长，不等于完整业务背压。

```mermaid
flowchart LR
    A[Boss EventLoop 接受连接] --> B[注册到 Worker EventLoop]
    B --> C[Socket 可读事件]
    C --> D[ChannelPipeline Inbound]
    D --> E[FrameDecoder]
    E --> F[StringDecoder]
    F --> G[业务 ChannelHandler]
    G --> H[Outbound Encoder]
    H --> I[Channel 写队列与 Socket]
    J[耗时任务] -. 应卸载 .-> K[独立业务 Executor]
```

## 最小可运行示例：按行分隔的 Echo 服务
示例使用 Netty 4.1.x 的 NIO 传输。它只用于本机协议实验，不是包含认证、限流和优雅停机的生产服务。

```java
public final class EchoServer {
    public static void main(String[] args) throws InterruptedException {
        EventLoopGroup boss = new NioEventLoopGroup(1);
        EventLoopGroup worker = new NioEventLoopGroup();
        try {
            ServerBootstrap bootstrap = new ServerBootstrap();
            bootstrap.group(boss, worker)
                .channel(NioServerSocketChannel.class)
                .childHandler(new ChannelInitializer<SocketChannel>() {
                    @Override
                    protected void initChannel(SocketChannel ch) {
                        ch.pipeline().addLast(new LineBasedFrameDecoder(1024));
                        ch.pipeline().addLast(new StringDecoder(StandardCharsets.UTF_8));
                        ch.pipeline().addLast(new StringEncoder(StandardCharsets.UTF_8));
                        ch.pipeline().addLast(new SimpleChannelInboundHandler<String>() {
                            @Override
                            protected void channelRead0(ChannelHandlerContext ctx, String msg) {
                                ctx.writeAndFlush(msg + System.lineSeparator());
                            }
                        });
                    }
                });
            Channel channel = bootstrap.bind(8080).sync().channel();
            channel.closeFuture().sync();
        } finally {
            worker.shutdownGracefully();
            boss.shutdownGracefully();
        }
    }
}
```

`LineBasedFrameDecoder` 解决 TCP 字节流的粘包与拆包中的“按行分帧”，不是把 TCP 变成消息协议。`SimpleChannelInboundHandler` 会在 `channelRead0` 返回后自动释放其接收的引用计数消息；若保留消息供异步使用，必须按文档执行 `retain` 并转移释放责任。若直接写原始 `ByteBuf`，成功调用 `writeAndFlush` 后所有权交给出站管线，不能在 finally 中再释放一次。

耗时数据库调用、同步 HTTP 调用或大计算不要运行在 EventLoop 上，应提交到有界业务执行器，并在完成回调中回到 Channel 对应语义下写响应。同时限制队列长度，否则只是将阻塞改成无限积压。

## 方案与版本对比
| 方案或版本 | 特点 | 适用与注意 |
|---|---|---|
| Java 原生 NIO | Selector、Channel、ByteBuffer 由业务直接管理 | 控制力高，但分帧、线程、异常和状态机成本高 |
| Netty 4.1.x | 提供 EventLoop、Pipeline、ByteBuf 和丰富编解码器 | 本文 API 基线；升级补丁版并核对传输模块 |
| Heap ByteBuf | 数据位于 JVM 堆数组 | 便于访问数组，某些 I/O 路径可能复制到直接内存 |
| Direct ByteBuf | 数据位于堆外 | 适合 I/O，但分配、释放和容量监控要求更高 |
| Pooled Allocator | 复用内存，降低频繁分配成本 | 必须遵守引用计数，Netty 4.1 常用默认分配器 |
| Unpooled Allocator | 每次独立分配 | 生命周期直观，长期高吞吐下需评估分配与 GC 成本 |
| `writeAndFlush` | 写数据并触发 flush | 高频逐条 flush 也需评估系统调用与合并策略 |

## 常见误区
1. **Netty 的 reactor 等于业务全异步**：业务 handler 仍可直接阻塞 EventLoop，阻塞后同组 Channel 都受影响。
2. **ByteBuf 可以只靠 GC 回收**：引用计数资源需要及时释放，泄漏检测不能代替正确所有权。
3. **`slice` 后是独立副本**：它通常共享底层内存，生命周期需要 `retain`；需要独立数据时使用复制语义。
4. **`write` 一定立即发到网络**：`write` 只进入出站流程，需 `flush` 才推动写出。
5. **无限调用 writeAndFlush 总能扛住**：对端慢时写队列会增长，必须检查可写性和应用队列。

## 实战检查清单
- [ ] 明确 boss、worker、业务执行器职责，EventLoop 中无阻塞调用。
- [ ] 编解码器顺序与协议一致，帧长度有上限，异常输入会关闭或恢复。
- [ ] 所有 ByteBuf 分支都有唯一清晰的所有权，保留、释放和异常路径经过评审。
- [ ] 开启合适的泄漏检测做测试，并监控直接内存、池化分配和 GC。
- [ ] 检查 `isWritable`、写水位线和对端慢消费，避免无限堆积。
- [ ] 使用真实报文做粘包、拆包、半包、连接断开和优雅停机测试。', 'Netty 4.1 User Guide、Netty API: ByteBuf、ReferenceCounted、ChannelPipeline、EventLoopGroup');

INSERT INTO knowledge_card (knowledge_point_id, title, content, source_ref) VALUES
(1565, 'FastAPI 依赖注入与异步：把资源生命周期和并发模型分开', '## 导读
FastAPI 的 `Depends` 负责组装请求所需对象并处理依赖缓存和清理，`async def` 则决定路径函数是否能以非阻塞方式挂起。两者组合并不等于数据库访问自动异步：同步驱动仍会阻塞，异步驱动也需要连接池、超时和取消语义配合。

## 核心概念
- `Depends`：声明可调用依赖，支持函数、类和子依赖，并能利用类型注解完成注入。
- `Annotated`：把类型与 `Depends`、参数约束组合，减少重复声明。
- **请求级缓存**：同一请求中同一依赖默认复用结果，`use_cache=False` 可改变此行为；它不是跨请求缓存。
- `yield` 依赖：在 `yield` 前创建资源，之后清理；清理应使用 `try/finally` 或上下文管理器保证执行。
- **异步路径函数**：`async def` 在事件循环中执行，必须避免直接调用阻塞 I/O。
- **普通 def**：FastAPI 会将普通路径函数或依赖放到外部线程池，适合受控同步阻塞代码，但线程池仍有容量上限。

```mermaid
flowchart TD
    A[HTTP 请求] --> B[解析路径与依赖图]
    B --> C{依赖是否已缓存}
    C -- 是 --> D[复用请求内结果]
    C -- 否 --> E[执行依赖并创建资源]
    D --> F[调用路径操作]
    E --> F
    F --> G[生成响应]
    G --> H[yield 依赖清理资源]
    I[async 路径中的同步阻塞调用] -. 应避免 .-> J[改用异步驱动或受控线程池]
```

## 最小可运行示例：lifespan、Depends 与异步仓储
以下示例不依赖外部数据库，安装 FastAPI 与 ASGI 服务器后即可运行。`InMemoryRepository` 用异步接口表示未来可替换为异步数据库驱动。

```python
from contextlib import asynccontextmanager
from dataclasses import dataclass
from typing import Annotated, AsyncIterator

from fastapi import Depends, FastAPI, HTTPException, Request


@dataclass(frozen=True)
class User:
    id: int
    name: str


class InMemoryRepository:
    def __init__(self) -> None:
        self._users = {1: User(id=1, name="Ada")}

    async def find(self, user_id: int) -> User | None:
        return self._users.get(user_id)


@asynccontextmanager
async def lifespan(app: FastAPI) -> AsyncIterator[None]:
    app.state.repository = InMemoryRepository()
    yield


app = FastAPI(lifespan=lifespan)


def get_repository(request: Request) -> InMemoryRepository:
    return request.app.state.repository


RepositoryDep = Annotated[InMemoryRepository, Depends(get_repository)]


@app.get("/users/{user_id}", response_model=User)
async def get_user(user_id: int, repository: RepositoryDep) -> User:
    user = await repository.find(user_id)
    if user is None:
        raise HTTPException(status_code=404, detail="User not found")
    return user
```

真实数据库依赖可使用 SQLAlchemy 2 的 `AsyncSession`：

```python
async def get_session() -> AsyncIterator[AsyncSession]:
    async with async_session_factory() as session:
        try:
            yield session
        finally:
            await session.close()
```

不要在 `async def` 中直接执行 requests、同步文件 I/O 或同步数据库驱动；应换用对应异步客户端，或把确有必要的同步调用放到受控线程池。异步只提高等待期间的调度能力，不会提高单次 CPU 计算速度，也不会消除数据库连接池上限。

## 方案与版本对比
| 方案或版本 | 特点 | 注意事项 |
|---|---|---|
| FastAPI + Pydantic v1 老项目 | 常见 `@validator`、旧配置风格 | 升级时审查序列化与校验行为 |
| FastAPI 支持 Pydantic v2 的版本 | 使用 `field_validator`、`ConfigDict` 等 v2 API | 具体 FastAPI/Pydantic 版本按兼容表选择，不能只改导入 |
| 普通 `def` 路径函数 | 在外部线程池运行 | 适合同步阻塞代码，要控制并发和线程安全 |
| `async def` + 异步驱动 | I/O 等待时挂起协程 | 任何同步阻塞调用仍可能卡住事件循环 |
| 函数依赖 | 简单、可组合、支持子依赖 | 请求内默认缓存，不应当作全局单例 |
| 类依赖 | 用 `__init__` 参数组织多个子依赖 | 适合复杂依赖图，但仍需管理资源生命周期 |
| `yield` 依赖 | 获取与清理集中声明 | 不同 FastAPI 版本对响应、后台任务与退出代码边界有演进，按目标版本文档验证 |

## 常见误区
1. **写了 async 就全程非阻塞**：同步驱动和 CPU 密集代码照样占用事件循环。
2. **Depends 是跨请求单例缓存**：默认缓存仅在同一请求依赖图中，真正单例应由应用生命周期管理。
3. **每个请求 new 引擎或连接池**：昂贵资源应在 lifespan 中创建并共享，请求只获取会话。
4. **后台任务永远可以继续使用 yield 资源**：退出代码与后台任务执行顺序随版本有变化，长任务应自行管理资源或使用任务系统。
5. **异步可以无限并发**：下游连接池、限流、文件描述符和内存仍是硬边界。

## 实战检查清单
- [ ] 依赖图没有循环依赖，请求级缓存与 `use_cache` 选择符合语义。
- [ ] 引擎、HTTP 客户端等昂贵资源由 lifespan 管理，会话按请求关闭。
- [ ] async 链路使用异步驱动；同步阻塞工作有明确的线程池和并发上限。
- [ ] 数据库、外部 HTTP 调用设置超时，取消时资源能够释放。
- [ ] 后台任务不依赖已经关闭的请求资源，长任务交给可靠任务队列。
- [ ] 压测同时观察事件循环延迟、线程池、连接池和下游错误率。', 'FastAPI Documentation: Dependencies、yield Dependencies、Concurrency and async/await、Lifespan、Pydantic v2 Documentation');

INSERT INTO knowledge_card (knowledge_point_id, title, content, source_ref) VALUES
(1566, 'NestJS 模块、管道、守卫与拦截器：先记住执行顺序', '## 导读
NestJS 用模块组织依赖注入边界，用守卫决定能否执行，用管道转换和校验输入，用拦截器包装调用前后逻辑。四者都能写代码，但职责不能互换：权限判断不应藏在管道里，DTO 校验也不应放进拦截器碰运气。

## 核心概念
- `@Module`：声明 controllers、providers、imports、exports。Provider 只有在模块可见范围内才能被注入，跨模块使用需要导出与导入。
- **Guard**：实现 `CanActivate`，返回 boolean、Promise 或 Observable，决定当前请求是否继续。
- **Pipe**：实现 `PipeTransform` 或使用 `ValidationPipe`、`ParseIntPipe`，在参数进入处理器前转换、校验。
- **Interceptor**：实现 `NestInterceptor`，通过 `CallHandler` 和 RxJS 在调用前后处理结果、异常、耗时或缓存。
- `ExecutionContext`：统一封装 HTTP、WebSocket、RPC 等上下文，HTTP 项目再切换到对应 request。

典型 HTTP 顺序可记为：Middleware → Guards → Interceptors 前置 → Pipes → Controller/Service → Interceptors 后置 → Exception Filters。全局绑定、控制器绑定、方法绑定的同层组件还有各自顺序，跨层不要只凭源码注册位置猜测。

```mermaid
flowchart LR
    A[Request] --> B[Middleware]
    B --> C{Guard 允许?}
    C -- 否 --> D[Forbidden 响应]
    C -- 是 --> E[Interceptor 前置]
    E --> F[Pipe 转换与校验]
    F --> G[Controller Handler]
    G --> H[Service]
    H --> I[Interceptor 后置]
    I --> J[Response]
    G -. 异常 .-> K[Exception Filter]
```

## 结构完整示例：模块、守卫、校验管道与日志拦截器
依赖包括 `@nestjs/common`、`@nestjs/core`、`@nestjs/platform-express`、RxJS，以及 DTO 校验所需的 `class-validator`、`class-transformer`。

```typescript
export class CreateUserDto {
    @IsString()
    @Length(1, 64)
    name!: string;
}

@Injectable()
export class UsersService {
    create(dto: CreateUserDto) {
        return { id: 1, name: dto.name };
    }
}

@Injectable()
export class AuthenticatedGuard implements CanActivate {
    canActivate(context: ExecutionContext): boolean {
        const request = context.switchToHttp().getRequest();
        return request.user !== undefined;
    }
}

@Injectable()
export class TimingInterceptor implements NestInterceptor {
    intercept(context: ExecutionContext, next: CallHandler): Observable<unknown> {
        const started = Date.now();
        return next.handle().pipe(
            tap(() => {
                const elapsed = Date.now() - started;
                console.log(`handler elapsed=${elapsed}ms`);
            })
        );
    }
}

@Controller("users")
@UseGuards(AuthenticatedGuard)
@UseInterceptors(TimingInterceptor)
export class UsersController {
    constructor(private readonly users: UsersService) {}

    @Post()
    create(@Body() dto: CreateUserDto) {
        return this.users.create(dto);
    }
}

@Module({
    controllers: [UsersController],
    providers: [UsersService, AuthenticatedGuard, TimingInterceptor],
    exports: [UsersService]
})
export class UsersModule {}

async function bootstrap() {
    const app = await NestFactory.create(AppModule);
    app.useGlobalPipes(new ValidationPipe({
        whitelist: true,
        forbidNonWhitelisted: true,
        transform: true
    }));
    await app.listen(3000);
}
```

`AppModule` 必须导入 `UsersModule`。示例守卫假定已有上游认证中间件或组件填充 `request.user`，守卫本身不负责登录。`whitelist` 会剥离未声明属性，`forbidNonWhitelisted` 则直接拒绝；是否转换原始数据由 `transform` 和 DTO 元数据共同决定。全局响应包装要同时定义分页、错误、流式响应等例外协议。

## 方案与版本对比
| 方案或版本 | 特点 | 选择与迁移建议 |
|---|---|---|
| NestJS 8/9 老项目 | 核心模块、守卫、管道、拦截器模型与示例一致 | 重点核对已弃用 API 和第三方包 peerDependencies |
| NestJS 10 | 核心执行模型保持一致 | `@nestjs/*` 包按同一主版本体系升级，避免混搭 |
| NestJS 11 | 核心概念不变，平台与路由依赖需按迁移指南检查 | 特别验证 Express/Fastify、通配符路由和测试工具行为 |
| Express 平台适配器 | 默认常用生态，中间件丰富 | Request/Response 类型与 Express 相关 |
| Fastify 平台适配器 | 使用 Fastify 平台能力 | 原生 Express 中间件与响应 API 不能无条件照搬 |
| 全局 Pipe/Guard/Interceptor | 横切所有路由 | 适合统一约定，但需保留特定路由的逃生设计 |
| 方法级绑定 | 范围最小、意图清晰 | 适合个别接口的特殊规则 |

## 常见误区
1. **Provider 写了 `@Injectable` 就能全局注入**：仍必须注册在正确模块，并满足 imports/exports 可见性。
2. **Guard 就是认证完整实现**：Guard 主要做允许与否的判断，身份解析通常由认证策略或上游组件完成。
3. **Pipe 会在 Guard 前执行**：Guard 先决定请求是否继续，随后才是参数管道。
4. **Interceptor 能替代所有异常处理**：它可包装 RxJS 流，但统一异常响应应使用 Exception Filter 体系。
5. **返回响应后拦截器还能任意修改已发送内容**：响应已结束时不能再按普通返回值修改，流和文件响应需单独处理。

## 实战检查清单
- [ ] 模块只导出必要的 Provider，跨模块依赖方向清晰且没有意外循环依赖。
- [ ] 认证与授权职责分开，公开路由和受保护路由均有测试。
- [ ] DTO 使用真实校验元数据，未知字段、类型转换和嵌套对象行为明确。
- [ ] 拦截器返回 `next.handle()` 的 Observable，不吞异常，不产生重复订阅副作用。
- [ ] 日志、指标不记录敏感 body，错误响应由 Filter 统一且状态码正确。
- [ ] 对 Express/Fastify 特定能力做平台级集成测试，升级主版本时检查 peerDependencies。', 'NestJS Documentation: Modules、Guards、Pipes、Interceptors、Execution Context、Migration Guide');

INSERT INTO knowledge_card (knowledge_point_id, title, content, source_ref) VALUES
(1567, 'Go net/http 与中间件：用 Handler 组合而不是全局魔法', '## 导读
Go 标准库 `net/http` 以很小的 `Handler` 接口统一服务器、路由和中间件。Go 1.22 起 `ServeMux` 支持 HTTP 方法、路径变量和更明确的匹配规则。标准库足以构建清晰服务，但生产仍需超时、恢复、认证、上下文取消和优雅停机。

## 核心概念
- `http.Handler`：只有 `ServeHTTP(ResponseWriter, *Request)` 一个方法，是所有处理链的稳定抽象。
- `http.HandlerFunc`：让普通函数适配成 Handler。
- `http.ServeMux`：标准请求多路复用器；Go 1.22 可写 `GET /users/{id}` 并通过 `r.PathValue("id")` 取值。
- **中间件**：接收下一个 Handler 并返回新 Handler，形成洋葱式调用链；顺序由嵌套关系决定。
- `Request.Context()`：携带截止时间、取消信号和请求范围值，下游调用应传递该 context。
- `http.Server`：生产应配置 `ReadHeaderTimeout` 等超时，避免慢连接长期占用资源。

```mermaid
flowchart TD
    A[net/http Server] --> B[Recover 中间件]
    B --> C[Logging 中间件]
    C --> D[Auth 中间件]
    D --> E[ServeMux 路由匹配]
    E --> F[业务 Handler]
    F --> G[数据库或下游调用使用 request context]
    G --> H[WriteHeader 与 JSON Body]
    H --> I[中间件逐层返回]
```

## 最小可运行示例：Go 1.22 路由与日志中间件
保存为 `main.go` 后可用 Go 1.22+ 运行。这里只使用标准库，且没有硬编码任何凭据。

```go
package main

import (
    "encoding/json"
    "log"
    "net/http"
    "time"
)

func logging(next http.Handler) http.Handler {
    return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
        started := time.Now()
        next.ServeHTTP(w, r)
        log.Printf("method=%s path=%s elapsed=%s", r.Method, r.URL.Path, time.Since(started))
    })
}

func writeJSON(w http.ResponseWriter, status int, value any) {
    w.Header().Set("Content-Type", "application/json; charset=utf-8")
    w.WriteHeader(status)
    if err := json.NewEncoder(w).Encode(value); err != nil {
        log.Printf("encode response: %v", err)
    }
}

func main() {
    mux := http.NewServeMux()
    mux.HandleFunc("GET /health", func(w http.ResponseWriter, r *http.Request) {
        writeJSON(w, http.StatusOK, map[string]string{"status": "ok"})
    })
    mux.HandleFunc("GET /users/{id}", func(w http.ResponseWriter, r *http.Request) {
        writeJSON(w, http.StatusOK, map[string]string{"id": r.PathValue("id")})
    })

    server := &http.Server{
        Addr:              ":8080",
        Handler:           logging(mux),
        ReadHeaderTimeout: 5 * time.Second,
        ReadTimeout:       10 * time.Second,
        WriteTimeout:      15 * time.Second,
        IdleTimeout:       60 * time.Second,
    }
    log.Fatal(server.ListenAndServe())
}
```

`WriteHeader` 和 Body 写入顺序不能颠倒；一旦响应头发送，后续状态码修改不会按预期生效。日志中间件若需要真实状态码和响应字节数，应包装 `ResponseWriter`，并正确处理 `Flusher`、`Hijacker`、`Pusher`、`ReaderFrom` 等可选接口，或使用成熟观测组件。

生产入口还应通过 `http.Server` 配合 signal、`Shutdown(ctx)` 做优雅停机，并给 Shutdown 设置截止时间。`WriteTimeout` 对长连接、SSE、WebSocket 等场景要单独评估，不能机械套用短请求数值。

## 方案与版本对比
| 方案或版本 | 路由与使用方式 | 注意点 |
|---|---|---|
| Go 1.21 及更早的 ServeMux | 不支持本文的方法与 `{id}` 路径变量语法 | 需自行分发方法或选路由器，旧模式语义也不同 |
| Go 1.22+ ServeMux | 支持 `GET /path/{id}`、通配符和 `PathValue` | 优先使用明确方法模式，并为冲突路由写测试 |
| `http.Handle` 默认 DefaultServeMux | 包级全局注册 | 简单示例方便，大型应用测试隔离和依赖边界较差 |
| 私有 `http.NewServeMux` | 显式创建并注入 Handler | 推荐用于可测试、可组合服务 |
| 第三方 chi、Gin、Echo 等 | 提供额外路由、中间件或绑定能力 | 仍应理解底层 Handler、context 和超时语义 |
| `http.ListenAndServe` 便捷函数 | 少量参数即可启动 | 不便于完整配置 Server 超时和生命周期 |

## 常见误区
1. **中间件顺序无关紧要**：认证在日志外层还是内层、恢复在最外层还是最内层，会改变可观测与异常行为。
2. **所有请求都套固定 WriteTimeout**：流式响应和长连接会被影响，应按路由和协议设计。
3. **把请求所有数据放入 context.Value**：它适合请求范围的少量元数据，不是通用业务参数容器。
4. **启动成功就具备生产保护**：无 header 读取超时、无连接限制和无优雅停机都可能在压力下暴露。
5. **ResponseWriter 包装只记录状态码即可**：包装可能破坏底层可选接口，流式与升级连接尤其明显。

## 实战检查清单
- [ ] 使用私有 ServeMux 和明确 HTTP 方法，路由优先级、通配符和 404/405 有测试。
- [ ] 中间件顺序文档化，panic recover 位于能覆盖下游 panic 的位置。
- [ ] Server 设置 ReadHeaderTimeout、读写与空闲超时，并按流式路由调整。
- [ ] 所有数据库和下游 HTTP 调用传递 `r.Context()` 并设置合理截止时间。
- [ ] Header 在 WriteHeader 前设置，错误编码不会重复写状态码或泄露内部细节。
- [ ] 使用 signal 与 `Shutdown(ctx)` 做优雅停机，压测慢客户端和连接取消。', 'Go 1.22 Release Notes: Enhanced Routing Patterns、Go net/http Package Documentation');

INSERT INTO knowledge_card (knowledge_point_id, title, content, source_ref) VALUES
(1568, 'gRPC/HTTP2 与四种调用模式：从服务契约到流生命周期', '## 导读
gRPC 用 Protocol Buffers 定义服务契约，并基于 HTTP/2 传输 RPC。HTTP/2 的多路复用允许多个 stream 共享连接，却不意味着无队头阻塞、无流控或无限并发。四种调用模式的区别在消息数量和方向，不在是否使用 HTTP/2：它们都使用同一传输基础。

## 核心概念
- **Unary**：客户端一个请求，服务端一个响应，最接近普通函数调用。
- **Server streaming**：客户端一个请求，服务端发送多个响应消息后完成。
- **Client streaming**：客户端发送多个请求消息，服务端在读取完成后返回一个响应。
- **Bidirectional streaming**：双方独立发送消息流，可交错读写，必须明确完成、错误和取消规则。
- **HTTP/2 stream**：一次 RPC 通常映射到一个 stream，HEADERS 和 DATA 帧承载元数据与长度前缀消息。
- **Deadline**：调用方给出的整体截止时间，应沿调用链传播；它不是每次 socket read 的简单超时。
- **背压与流控**：HTTP/2 有流量控制，但应用仍需限制未处理消息、缓存和回调生产速度。

```mermaid
flowchart TD
    A[proto 服务契约] --> B[生成客户端 Stub 与服务端基类]
    B --> C{调用模式}
    C --> D[Unary: 1 请求 1 响应]
    C --> E[Server Stream: 1 请求 N 响应]
    C --> F[Client Stream: N 请求 1 响应]
    C --> G[Bidi Stream: N 请求 N 响应]
    D --> H[HTTP/2 Stream]
    E --> H
    F --> H
    G --> H
    H --> I[连接多路复用与流量控制]
    J[Deadline 或 Cancellation] -. 终止 .-> H
```

## 结构完整示例：一个 proto 定义四种模式
以下契约可用于 grpc-java 1.x 代码生成。实际构建需配置 protobuf 与 gRPC 插件，并由构建工具生成 Stub；不要把生成代码手写进迁移或业务源码。

```proto
syntax = "proto3";

package demo.chat.v1;

option java_multiple_files = true;
option java_package = "com.example.chat.v1";

service ChatService {
  rpc GetMessage(GetMessageRequest) returns (Message);
  rpc WatchMessages(WatchRequest) returns (stream Message);
  rpc UploadMessages(stream Message) returns (UploadReply);
  rpc Chat(stream Message) returns (stream Message);
}

message GetMessageRequest { string id = 1; }
message WatchRequest { string topic = 1; }
message UploadReply { int32 accepted = 1; }
message Message {
  string id = 1;
  string topic = 2;
  string text = 3;
}
```

服务端处理流时必须实现 `StreamObserver` 的 `onNext`、`onError`、`onCompleted` 语义；一元响应通常在成功后调用一次 `onNext` 再调用 `onCompleted`。客户端流和双向流使用异步 Stub；grpc-java 的阻塞 Stub适合一元和服务端流，客户端流与双向流不能使用阻塞 Stub按同样方式完成。

示例调用端应明确 deadline，而不是只依赖连接保活：

```java
ManagedChannel channel = ManagedChannelBuilder
    .forAddress("localhost", 50051)
    .usePlaintext()
    .build();
try {
    ChatServiceGrpc.ChatServiceBlockingStub stub = ChatServiceGrpc
        .newBlockingStub(channel)
        .withDeadlineAfter(2, TimeUnit.SECONDS);
    Message reply = stub.getMessage(GetMessageRequest.newBuilder().setId("m-1").build());
} finally {
    channel.shutdown();
}
```

`usePlaintext()` 只用于本机开发；跨信任边界必须配置 TLS、身份认证和授权。不要记录完整业务消息或凭据。流式接口还应定义最大消息数、最大帧/消息大小、空闲超时、客户端提前取消后的清理方式。

## 方案与版本对比
| 方案或版本 | 契约与传输 | 适用与限制 |
|---|---|---|
| HTTP/1.1 + JSON REST | 文本表示、资源语义直观 | 浏览器与调试生态好；严格类型和流式能力需另建约定 |
| gRPC + HTTP/2 + Protobuf | 强契约、代码生成、四种 RPC 模式 | 服务间通信常用；需管理 proto 兼容、deadline 和观测 |
| gRPC-Web | 浏览器通过代理或支持组件访问 gRPC | 不等同于浏览器直接拥有全部原生 gRPC 能力，流式支持按实现核对 |
| grpc-java 1.x blocking stub | 一元和服务端流使用方便 | 客户端流、双向流使用 async stub；future stub 的流能力也有限 |
| Protobuf proto3 可选字段演进 | 字段编号和 wire 兼容是核心 | 不复用已删除字段编号，保留 reserved，谨慎改变字段语义 |
| HTTP/2 长连接 | 多 stream 复用连接 | TCP 层仍可能有丢包影响，代理 idle timeout 和 max stream 也需配置 |

## 常见误区
1. **HTTP/2 多路复用等于没有任何队头阻塞**：HTTP/2 解决 HTTP/1.1 的部分应用层问题，但共享 TCP 时丢包仍会影响多个 stream；HTTP/3/QUIC 是另一传输方案。
2. **流式 RPC 可以无限缓存消息**：必须同时考虑 HTTP/2 流控和应用处理速度，否则内存仍会增长。
3. **只给连接设置超时就足够**：deadline 属于单次调用，连接 idle、keepalive 和代理超时是不同层次。
4. **proto 改字段名一定破坏线上兼容**：wire 兼容主要看字段编号与类型，但生成源码 API 会因改名变化；语义改变同样危险。
5. **服务端 onError 后还能继续发送**：终止后流生命周期已结束，实现应按约定停止后续操作并释放资源。

## 实战检查清单
- [ ] proto 字段编号稳定，删除字段使用 reserved，并执行兼容性检查。
- [ ] 四种模式由真实业务选择，流式接口明确完成、取消、错误和最大消息约束。
- [ ] 每次调用设置 deadline，服务间调用传播截止时间和必要元数据。
- [ ] 客户端流与双向流使用正确 Stub，回调不阻塞关键线程，异常只终止一次。
- [ ] 配置 TLS、认证授权、最大消息大小和连接/流限制，不使用生产明文。
- [ ] 压测慢消费者、客户端取消、代理 idle timeout、连接重建和内存背压。', 'gRPC Documentation: Core Concepts、RPC Life Cycle、Deadlines、gRPC over HTTP2、Protocol Buffers proto3 Guide、grpc-java 1.x Documentation');

INSERT INTO question (id, knowledge_point_id, type, difficulty, stem, options, reference_answer, scoring_rubric, source, status, explain_detail) VALUES
(6001, 1559, 'SINGLE_CHOICE', 3,
'在 Spring Boot 3 自定义 starter 中，自动配置类应登记在哪个文件？',
'[{"key":"A","text":"META-INF/spring/org.springframework.boot.autoconfigure.AutoConfiguration.imports"},{"key":"B","text":"META-INF/spring.factories 的 EnableAutoConfiguration 键，且 Boot 3 只认此方式"},{"key":"C","text":"META-INF/spring/aot.factories，作为 Boot 3 唯一的自动配置发现入口"},{"key":"D","text":"META-INF/MANIFEST.MF 的 Main-Class 属性"}]',
'A',
'["A：正确。Boot 3 从该 imports 文件发现自动配置类，每行写一个全限定类名。","B：错误。旧 spring.factories 的 EnableAutoConfiguration 键是 Boot 2 老方式，不是 Boot 3 自动配置登记方式。","C：错误。aot.factories 用于特定 AOT 扩展注册，不是普通自动配置 imports 文件的替代入口。","D：错误。MANIFEST.MF 的 Main-Class 用于可执行入口描述，不负责自动配置发现。"]',
'HUMAN', 'APPROVED',
'正确答案：A。\n选项逐个剖析：A 正确，Boot 3 自动配置模块应提供 META-INF/spring/org.springframework.boot.autoconfigure.AutoConfiguration.imports；B 错误，Boot 2.6 及更早常用 spring.factories，Boot 2.7 可做过渡，Boot 3 不应只写旧键；C 错误，aot.factories 服务于特定 AOT 扩展点，不替代自动配置 imports；D 错误，Main-Class 只描述启动入口。\n核心机制：启动时 Boot 收集 imports 中的候选自动配置，再根据条件注解、处理顺序和已有 Bean 决定是否注册。登记成功不等于 Bean 必然创建。\n常见误区：把 starter 当成组件扫描包，或认为 spring.factories 的所有用途都被删除。实际上这里变化的是自动配置登记机制，其他 Spring 扩展仍可能使用自己的工厂文件。'),

(6002, 1559, 'MULTIPLE_CHOICE', 4,
'关于 Spring Boot 3 条件装配和自定义 starter，哪些说法正确？',
'[{"key":"A","text":"@ConditionalOnMissingBean 常用于让业务自定义 Bean 覆盖默认实现"},{"key":"B","text":"引入 starter 后，其中所有 Bean 都无条件创建"},{"key":"C","text":"条件报告可用于分析自动配置生效或未生效的原因"},{"key":"D","text":"@ConditionalOnProperty 可依据配置值决定是否启用一段配置"}]',
'ACD',
'["A：正确。默认 Bean 常配合该条件，在业务已提供合适 Bean 时退出。","B：错误。classpath、属性、Web 应用类型和已有 Bean 等条件均可能阻止装配。","C：正确。Condition Evaluation Report 能记录匹配与未匹配原因，是排障入口。","D：正确。该注解可按 prefix、name、havingValue 和 matchIfMissing 等规则控制配置。"]',
'HUMAN', 'APPROVED',
'正确答案：A、C、D。\n选项逐个剖析：A 正确，它体现“提供默认值但不抢占业务实现”的设计；B 错误，starter 主要提供依赖和自动配置入口，条件不满足时不会创建对应 Bean；C 正确，可通过 debug 或受控的 Actuator conditions 端点查看报告；D 正确，常用 havingValue=true 与 matchIfMissing 控制开关语义。\n核心机制：自动配置发现、条件求值、Bean 注册是连续但不同的步骤。条件处理顺序也会影响 MissingBean 的判断，因此自动配置应保持清晰边界并做覆盖测试。\n常见误区：把 @ConditionalOnMissingBean 当成任何场景都不会重复的强约束，或用自动配置顺序注解控制所有运行时初始化顺序。正确做法是验证最终容器和条件报告，而不是只阅读注解。'),

(6003, 1559, 'SHORT_ANSWER', 4,
'请设计一个 Spring Boot 3 自定义 starter，说明 starter 与自动配置的关系、登记文件、至少三个条件注解、业务覆盖默认 Bean 的方式，以及如何验证。',
NULL,
'参考答案：starter 是依赖与自动配置能力的发布单元，自动配置类才负责按条件注册 Bean，两者不能画等号。Boot 3 在自动配置模块的 META-INF/spring/org.springframework.boot.autoconfigure.AutoConfiguration.imports 中逐行登记 @AutoConfiguration 类。可用 @ConditionalOnClass 限定 classpath，用 @ConditionalOnProperty 提供 enabled 开关，用 @ConditionalOnWebApplication 区分 Web 类型，用 @ConditionalOnMissingBean 让业务显式声明的同类型 Bean 优先；也可结合 @ConditionalOnSingleCandidate。配置属性通过 @ConfigurationProperties 和 @EnableConfigurationProperties 绑定。验证至少包含：默认启用、属性关闭、业务覆盖、可选依赖缺失四种场景，检查容器 Bean 与 Condition Evaluation Report，而不是只确认应用能启动。若可选依赖类型仅在某些环境存在，要避免 @Bean 返回类型在条件判断前触发类加载，可隔离到独立配置。',
'["说明starter是依赖/自动配置发布单元而非必然创建所有Bean","给出Boot 3的AutoConfiguration.imports准确路径","至少三个条件注解及其语义","说明ConditionalOnMissingBean与业务覆盖方式","覆盖开关、用户覆盖、缺失依赖及条件报告测试"]',
'HUMAN', 'APPROVED', NULL),

(6004, 1560, 'SINGLE_CHOICE', 3,
'在 Spring MVC 注解控制器中，哪个组件负责把 JSON 请求体转换为 Java 对象？',
'[{"key":"A","text":"HandlerMapping"},{"key":"B","text":"HttpMessageConverter"},{"key":"C","text":"HandlerExceptionResolver"},{"key":"D","text":"ViewResolver"}]',
'B',
'["A：错误。HandlerMapping 负责查找与请求匹配的处理器，不负责 JSON 反序列化。","B：正确。支持相应媒体类型的 HttpMessageConverter 负责请求体和响应体转换。","C：错误。HandlerExceptionResolver 负责异常解析与错误响应分派。","D：错误。ViewResolver 用于视图解析，不是 @RequestBody JSON 转换器。"]',
'HUMAN', 'APPROVED',
'正确答案：B。\n选项逐个剖析：A 错误，HandlerMapping 产出 HandlerMethod 等处理链信息；B 正确，@RequestBody 参数解析过程中会选择支持输入类型与 Content-Type 的 HttpMessageConverter；C 错误，异常解析器处理转换失败等异常，但不是转换本身；D 错误，@RestController 的 JSON 响应通常也不走传统 ViewResolver。\n核心机制：HandlerAdapter 调用参数解析器，@RequestBody 对应解析器借助消息转换器把输入流绑定成方法参数；校验器随后在适用时执行约束校验。\n常见误区：看到 400 就认为是 Controller 业务校验失败。缺少 body、JSON 语法错误、类型转换失败、Content-Type 不支持都可能发生在方法执行之前，应结合异常类型和日志定位。'),

(6005, 1560, 'MULTIPLE_CHOICE', 4,
'关于 Spring MVC 参数绑定与异常处理，哪些说法正确？',
'[{"key":"A","text":"@RequestParam 默认用于读取查询参数或表单参数，而不是 JSON 请求体"},{"key":"B","text":"嵌套 DTO 的约束校验可通过在相应字段或参数上使用 @Valid 级联触发"},{"key":"C","text":"只要 Controller 返回对象，任何情况下都必然由 Jackson 输出 JSON"},{"key":"D","text":"@RestControllerAdvice 可集中处理控制器异常并定义稳定错误结构"}]',
'ABD',
'["A：正确。JSON body 应通过 @RequestBody 等机制处理，不能用查询参数思维代替。","B：正确。@Valid 在正确位置可触发级联校验，集合和嵌套对象也要检查注解位置。","C：错误。返回表示还受 @ResponseBody、转换器、Accept、Content-Type 与配置影响。","D：正确。结合 @ExceptionHandler 可统一异常映射，同时避免向客户端泄露内部细节。"]',
'HUMAN', 'APPROVED',
'正确答案：A、B、D。\n选项逐个剖析：A 正确，@RequestParam 主要面向 query/form 参数；B 正确，外层校验不必然递归到所有嵌套对象，级联位置必须正确；C 错误，消息转换需要合适的返回处理器、转换器和内容协商条件；D 正确，@RestControllerAdvice 与 @ExceptionHandler 能统一错误协议。\n核心机制：参数解析、类型转换、消息转换、Bean Validation 是相邻但不同的环节；任何一个环节失败都可能在 Controller 前终止，并交给异常解析流程。\n常见误区：把 400、415、404 都归入业务异常，或认为加 @Valid 就会校验所有层级。排障应先确认路由、媒体类型、参数来源和异常发生层，再修改绑定代码。'),

(6006, 1560, 'SHORT_ANSWER', 4,
'描述一次带 @RequestBody 的 POST 请求在 Spring MVC 中从进入到响应的主要流程，并说明 404、400、415 各自常见发生在哪一步。',
NULL,
'参考答案：DispatcherServlet 接收请求后，HandlerMapping 根据路径、方法和其他条件定位 HandlerMethod；没有匹配处理器常见返回 404。HandlerAdapter 调用控制器前，HandlerMethodArgumentResolver 处理 @PathVariable、@RequestParam 和 @RequestBody 等参数。@RequestBody 解析器根据 Content-Type 与目标类型选择 HttpMessageConverter，415 常见于没有支持该媒体类型的转换器；JSON 语法错误、字段类型转换失败或缺少必需 body 常见为 400。若配置 @Valid，绑定后执行 Bean Validation，约束失败也通常转为 400。控制器执行后由返回值处理器与消息转换器生成响应，异常则交给 HandlerExceptionResolver 或 @RestControllerAdvice。415 与业务校验失败不能混为一谈，404 也不是 Service 查不到数据的唯一解释。',
'["完整描述DispatcherServlet到HandlerMapping和HandlerAdapter","说明ArgumentResolver与HttpMessageConverter处理RequestBody","404对应无路由或处理器匹配","400对应绑定/JSON/校验等客户端输入问题","415对应媒体类型无支持转换器并区分业务异常"]',
'HUMAN', 'APPROVED', NULL),

(6007, 1561, 'SINGLE_CHOICE', 4,
'在 Spring Security 6 中，对某个请求规则调用 permitAll() 的准确含义是什么？',
'[{"key":"A","text":"请求授权允许匿名访问，但仍会经过匹配的安全过滤器链"},{"key":"B","text":"整个请求绕过所有 Servlet Filter 和 Spring Security 过滤器"},{"key":"C","text":"自动为用户授予 ROLE_ANONYMOUS 以外的所有角色"},{"key":"D","text":"只关闭 CSRF，不改变授权结果"}]',
'A',
'["A：正确。permitAll 是授权结果，不是过滤器链跳过开关。","B：错误。请求仍进入已匹配 SecurityFilterChain，其他 Servlet Filter 也不因此消失。","C：错误。放行不会为 Authentication 添加任意业务权限。","D：错误。CSRF 由独立配置控制，permitAll 的语义是请求授权。"]',
'HUMAN', 'APPROVED',
'正确答案：A。\n选项逐个剖析：A 正确，匿名或已认证用户都可在该规则下通过授权；B 错误，认证解析、上下文、异常处理等安全过滤器仍可能执行；C 错误，授权规则不会凭空改变 authorities；D 错误，CSRF 是另一套防护配置。\n核心机制：FilterChainProxy 先根据请求选择 SecurityFilterChain，链中的 AuthorizationFilter 再评估规则。permitAll 只影响该授权决策。\n常见误区：为了“提高性能”给静态资源放行后仍看到安全日志就以为配置失效。若确实要绕过特定安全链，应设计 securityMatcher 或框架提供的忽略机制，并评估审计与保护缺失，而不是混淆 permitAll。'),

(6008, 1561, 'MULTIPLE_CHOICE', 5,
'关于 Spring Security 6 过滤器链与方法安全，哪些说法正确？',
'[{"key":"A","text":"SecurityFilterChain Bean 是 Security 6 推荐的组件式 Web 安全配置方式"},{"key":"B","text":"@PreAuthorize 在同类内部自调用时通常仍会被代理拦截"},{"key":"C","text":"使用 hasRole 检查 ADMIN 角色时，默认与 ROLE_ADMIN 权限匹配"},{"key":"D","text":"默认 ThreadLocal SecurityContext 不能假设会自动传播到任意异步线程"}]',
'ACD',
'["A：正确。Security 6 使用 SecurityFilterChain Bean，不再依赖 WebSecurityConfigurerAdapter。","B：错误。自调用通常不经过 Spring 代理，因此方法安全注解可能被绕过。","C：正确。hasRole 默认添加 ROLE_ 前缀，数据中的权限命名必须对应。","D：正确。异步执行需要框架支持或显式上下文传播，并注意清理。"]',
'HUMAN', 'APPROVED',
'正确答案：A、C、D。\n选项逐个剖析：A 正确，HttpSecurity 构建 SecurityFilterChain 是当前组件式模型；B 错误，同类 this 调用不经过外部代理；C 正确，hasRole 与 hasAuthority 的前缀语义不同；D 正确，普通新线程不会天然继承请求 ThreadLocal。\n核心机制：Web 授权发生在过滤器链，方法授权发生在代理调用边界。两者使用同一 Authentication/SecurityContext 概念，但触发位置与代理约束不同。\n常见误区：只在 Controller 上保护而暴露其他 Service 入口，或通过自调用绕过 @PreAuthorize。还应检查异步、定时任务和消息消费者，这些入口没有普通 HTTP 请求的天然安全上下文。'),

(6009, 1561, 'SHORT_ANSWER', 5,
'设计一个 Spring Security 6 无状态订单 API 的安全方案：说明过滤器链、认证上下文、URL 规则、Service 方法授权，以及异步和自调用风险。',
NULL,
'参考答案：声明 SecurityFilterChain Bean，使用 authorizeHttpRequests 配置公开端点、管理员端点和 anyRequest 认证规则，按实际令牌或 Session 方案决定 CSRF；无状态令牌 API 通常设置 SessionCreationPolicy.STATELESS。认证过滤器验证凭据后构造 Authentication 并放入 SecurityContext，AuthorizationFilter 在 Web 入口执行 URL 授权。多链时用 securityMatcher 和 @Order 明确范围。Service 层启用 @EnableMethodSecurity，关键查询或命令使用 @PreAuthorize 做权限校验，例如 order:read，防止非 HTTP 入口绕过。默认 SecurityContext 基于 ThreadLocal，异步任务需使用框架支持的传播与清理，不能直接假设继承。方法安全依赖代理，同类自调用通常不生效，应拆分 Bean 或调整调用路径。测试需覆盖匿名、越权、角色前缀、异步、自调用和消息消费者入口，且日志不记录令牌。',
'["SecurityFilterChain与无状态/CSRF按认证方式配置","认证生成Authentication并进入SecurityContext及URL授权","EnableMethodSecurity和PreAuthorize保护Service","说明异步上下文传播和同类自调用风险","给出多链顺序及匿名越权等测试"]',
'HUMAN', 'APPROVED', NULL),

(6010, 1562, 'SINGLE_CHOICE', 4,
'MyBatis 调用 Mapper 接口方法后，负责协调 SQL 执行、事务和本地缓存的核心对象是哪一项？',
'[{"key":"A","text":"Executor"},{"key":"B","text":"ResultSetHandler"},{"key":"C","text":"TypeHandler"},{"key":"D","text":"SqlSessionFactoryBuilder"}]',
'A',
'["A：正确。Executor 是执行协调中心，并与事务、本地缓存及 StatementHandler 协作。","B：错误。ResultSetHandler 负责 JDBC 结果集映射，不负责整体执行协调。","C：错误。TypeHandler 处理 Java 类型与 JDBC 类型转换。","D：错误。SqlSessionFactoryBuilder 用于构建 SqlSessionFactory，不负责单条 Mapper SQL 的执行协调。"]',
'HUMAN', 'APPROVED',
'正确答案：A。\n选项逐个剖析：A 正确，SimpleExecutor、ReuseExecutor、BatchExecutor 都是 Executor 实现；B 错误，它聚焦结果集到对象；C 错误，它聚焦参数和结果中的类型转换；D 错误，SqlSessionFactoryBuilder 是工厂构建入口，不是执行器。\n核心机制：MapperProxy 把接口方法转成 MapperMethod 调用，SqlSession 将执行交给 Executor，Executor 再通过 StatementHandler 使用 JDBC，并协调 ParameterHandler 与 ResultSetHandler。\n常见误区：把 Mapper 接口代理视为真正执行 SQL 的对象，或认为插件只能代理 Mapper。MyBatis 插件可拦截的是 Executor、StatementHandler、ParameterHandler、ResultSetHandler 这些明确扩展点。'),

(6011, 1562, 'MULTIPLE_CHOICE', 4,
'关于 MyBatis 插件、参数与缓存，哪些说法正确？',
'[{"key":"A","text":"@Signature 的 method 与 args 必须匹配目标接口的具体方法重载"},{"key":"B","text":"#{} 通常生成 JDBC 预编译参数，而 ${} 进行文本替换"},{"key":"C","text":"二级缓存开启后在任何多实例写场景都能自动保证强一致"},{"key":"D","text":"插件实例可能被并发复用，不应保存单次请求的可变状态"}]',
'ABD',
'["A：正确。签名不精确会导致拦截不到目标方法或扩展行为不符合预期。","B：正确。#{} 使用参数绑定，${} 直接替换文本，后者用于标识符时必须白名单。","C：错误。namespace 本地缓存无法自动解决跨表更新、多实例与外部写的一致性。","D：正确。请求状态应放在局部变量或合适的上下文，避免并发串数据。"]',
'HUMAN', 'APPROVED',
'正确答案：A、B、D。\n选项逐个剖析：A 正确，插件以接口方法签名定位 JoinPoint；B 正确，预编译参数与文本替换的安全模型不同；C 错误，二级缓存是共享缓存而非分布式一致性协议；D 正确，Interceptor 常作为共享对象被多个执行线程调用。\n核心机制：Plugin.wrap 创建代理，Interceptor 责任链围绕目标对象执行；缓存则位于 Executor/Mapper 配置体系中。二者都能改变观察到的 SQL 行为，但不能突破事务和分布式一致性约束。\n常见误区：在插件里吞异常、重复 proceed，或为了动态表名直接拼接未经白名单验证的 ${}。这些做法分别会破坏事务、重复执行和引入 SQL 注入。'),

(6012, 1562, 'SHORT_ANSWER', 5,
'请说明 MyBatis 从 Mapper 方法到 JDBC 结果映射的执行链，并设计一个更新审计插件：拦截哪个对象和方法，如何注册，有哪些并发与事务注意事项？',
NULL,
'参考答案：Mapper 接口由 MapperProxy 代理，MapperMethod 根据命令类型调用 SqlSession；SqlSession 交给 Executor，Executor 协调缓存、事务并创建/使用 StatementHandler。StatementHandler 准备 JDBC Statement，ParameterHandler 设置参数，执行后由 ResultSetHandler 将 ResultSet 映射成 Java 对象。更新审计可用 @Intercepts 和 @Signature 拦截 Executor.update(MappedStatement,Object)，在 invocation.proceed 前后记录 statement id、耗时与成功/失败，不输出敏感参数，finally 只做记录且不吞异常。Spring Boot 项目可将 Interceptor 注册为 Bean，由匹配的 mybatis-spring-boot-starter 收集；非 Spring 项目可配置 plugins。插件对象可能多线程共享，不保存请求字段；proceed 只能按设计执行一次，原异常必须继续传播以保证事务回滚。还要验证多个插件顺序和实际 MyBatis 版本的方法签名。',
'["完整执行链含MapperProxy/SqlSession/Executor/StatementHandler","说明ParameterHandler和ResultSetHandler职责","准确给出Executor.update签名与proceed审计方式","说明Spring Bean或XML插件注册","覆盖线程安全、异常传播、事务和插件顺序"]',
'HUMAN', 'APPROVED', NULL),

(6013, 1563, 'SINGLE_CHOICE', 4,
'一个订单列表先执行 1 次订单查询，遍历订单时又逐个触发 customer 懒加载，这最典型地说明了什么？',
'[{"key":"A","text":"N+1 查询问题"},{"key":"B","text":"数据库二阶段提交"},{"key":"C","text":"Hibernate 二级缓存的必然结果"},{"key":"D","text":"JPA 实体一定变成 Transient"}]',
'A',
'["A：正确。1 次主查询加最多 N 次关联查询正是典型 N+1。","B：错误。二阶段提交是分布式事务协议，与关联懒加载次数无直接关系。","C：错误。二级缓存与关联懒加载不是同一层机制，该现象并非二级缓存的必然结果。","D：错误。懒加载通常要求实体仍受管理且会话可用，不能推断为 Transient。"]',
'HUMAN', 'APPROVED',
'正确答案：A。\n选项逐个剖析：A 正确，每次访问未初始化 customer 代理都可能触发 SQL；B 错误，事务提交协议不改变这种对象图加载模式；C 错误，二级缓存不是产生逐次代理加载的必然原因；D 错误，Transient 指尚未持久化关联，而这里的订单来自查询。\n核心机制：持久化上下文管理查询得到的实体，关联代理在首次访问时执行额外 SQL。若会话已关闭，还可能出现 LazyInitializationException，而不是成功执行 N 次查询。\n常见误区：看到主查询只有一条就认定数据访问高效，或把关联全部改 EAGER。正确做法是按接口对象图选择 join fetch、EntityGraph、批量加载或 DTO 投影，并统计真实 SQL 与返回行数。'),

(6014, 1563, 'MULTIPLE_CHOICE', 5,
'关于 JPA/Hibernate 持久化上下文与 N+1 治理，哪些说法正确？',
'[{"key":"A","text":"Managed 实体的字段修改可在 flush 时通过脏检查生成 UPDATE"},{"key":"B","text":"对集合关联使用 join fetch 并分页时无需关注结果重复或内存分页"},{"key":"C","text":"@BatchSize 可把逐个懒加载改为分批加载，但不等于始终只剩一条 SQL"},{"key":"D","text":"只需要少数字段时，DTO 投影可减少完整实体和对象图加载成本"}]',
'ACD',
'["A：正确。持久化上下文根据管理实体与快照检测变化，flush 时同步数据库。","B：错误。集合 join 会扩展行，分页语义、去重和多个 bag 都需要专门验证。","C：正确。批量大小将 N 次缩减为若干批，批次数量取决于代理数量与大小。","D：正确。DTO 查询只选择需要的数据，适合列表与报表并降低脏检查开销。"]',
'HUMAN', 'APPROVED',
'正确答案：A、C、D。\n选项逐个剖析：A 正确，Managed 不等于必须再次调用 save；B 错误，集合 fetch join 与分页组合是高风险点；C 正确，@BatchSize 是分批而非无条件单次查询；D 正确，投影避免加载不需要的实体状态。\n核心机制：一级缓存、实体状态与脏检查属于持久化上下文；N+1 来自关联加载计划与访问模式。两者相关但不是同一问题。\n常见误区：用 Open EntityManager in View 把 SQL 延后到视图阶段就当治理完成，或同时 fetch 多个 List。应先明确事务与 DTO 边界，再用 SQL 观测验证查询数量、结果去重和数据库分页。'),

(6015, 1563, 'SHORT_ANSWER', 5,
'解释 JPA 的四种实体状态和一级缓存，并给出一个订单-客户 N+1 的治理方案；如果关联是集合且需要分页，应如何调整？',
NULL,
'参考答案：Transient 是新创建且未关联持久化上下文；Managed 由当前 EntityManager 管理并参与一级缓存与脏检查；Detached 有持久化身份但已脱离当前上下文；Removed 已标记删除并在 flush 时删除。一级缓存处于持久化上下文范围，同一身份在同一上下文中复用实体，不是跨用户全局缓存。订单列表先查 N 条再逐个读 customer 会产生 1+N；可在一次查询中用 JPQL join fetch 或 @EntityGraph 明确抓取，也可用 @BatchSize 分批，只取少数字段时优先 DTO 投影。若 customer 换成集合且需分页，不应直接对集合 fetch join 后假设数据库分页正确，因为行扩展会影响页大小并可能内存分页；可先分页查订单 ID，再按 ID 查询必要对象图，配合批量加载和去重，多个 bag 不应盲目一起 fetch。用真实 SQL、返回行数和内存测试验证。',
'["准确说明Transient/Managed/Detached/Removed","说明一级缓存范围和脏检查身份一致性","解释1+N产生原因","比较join fetch/EntityGraph/BatchSize/DTO投影","集合分页采用两阶段或批量方案并处理重复和多个bag"]',
'HUMAN', 'APPROVED', NULL),

(6016, 1564, 'SINGLE_CHOICE', 4,
'Netty 中成功把原始 ByteBuf 传给 writeAndFlush 后，通常应如何处理该缓冲区？',
'[{"key":"A","text":"所有权已转交出站管线，不应在 finally 中再重复 release"},{"key":"B","text":"无论是否成功都必须立即连续 release 两次"},{"key":"C","text":"调用 readerIndex(0) 就会永久释放内存"},{"key":"D","text":"只要变量离开作用域，引用计数会自动归零且无需管线处理"}]',
'A',
'["A：正确。成功写出后由出站管线接管所有权，重复 release 会导致引用计数错误。","B：错误。释放次数必须与 retain/所有权约定匹配，不能固定释放两次。","C：错误。调整索引只改变读写位置，不负责引用计数释放。","D：错误。池化/直接内存依赖明确释放，不能只依赖局部变量生命周期。"]',
'HUMAN', 'APPROVED',
'正确答案：A。\n选项逐个剖析：A 正确，writeAndFlush 成功接收后由管线负责后续释放；B 错误，重复释放可能抛 IllegalReferenceCountException 或破坏复用内存；C 错误，readerIndex 与引用计数是正交概念；D 错误，GC 与 ReferenceCounted 的及时归还机制不能互相替代。\n核心机制：ByteBuf 的 readerIndex/writerIndex 控制数据视图，retain/release 控制共享资源生命周期，writeAndFlush 还包含所有权转移语义。\n常见误区：在 try/finally 里无条件 release，又在 try 中 writeAndFlush 同一个 buf，造成成功路径双重释放。异步保留 SimpleChannelInboundHandler 收到的消息时也要 retain，并明确最终释放者。'),

(6017, 1564, 'MULTIPLE_CHOICE', 5,
'关于 Netty EventLoop、ChannelPipeline 与 ByteBuf，哪些说法正确？',
'[{"key":"A","text":"耗时数据库调用不应直接阻塞处理 I/O 的 EventLoop"},{"key":"B","text":"write 与 writeAndFlush 完全等价，都会立即 flush"},{"key":"C","text":"slice 通常与原 ByteBuf 共享底层内存，异步持有时要处理引用计数"},{"key":"D","text":"Channel 可写性和写水位线可用于发现慢消费者导致的写出积压"}]',
'ACD',
'["A：正确。阻塞 EventLoop 会拖慢分配给它的其他 Channel，应使用有界业务执行器。","B：错误。write 只写出站流程，writeAndFlush 还触发 flush。","C：正确。slice 是共享视图而非独立副本，需要按所有权 retain/release。","D：正确。isWritable 与高低水位线可帮助实施应用层背压。"]',
'HUMAN', 'APPROVED',
'正确答案：A、C、D。\n选项逐个剖析：A 正确，事件循环需要尽快处理 I/O；B 错误，flush 的差异会直接影响网络写出时机；C 正确，共享底层缓冲意味着生命周期也相互关联；D 正确，无限写入会耗内存，需停止或限制生产。\n核心机制：Reactor 事件由 EventLoop 驱动，Pipeline 组织入站和出站处理器，ByteBuf 引用计数管理内存，可写性反映出站队列压力。\n常见误区：把任务丢进无界线程池就认为不会阻塞，或在业务 handler 中忽略帧长限制。卸载只是转移压力，仍需有界队列、协议帧上限、取消和监控。'),

(6018, 1564, 'SHORT_ANSWER', 5,
'设计一个 Netty 4.1 TCP 文本服务，说明 boss/worker、Pipeline 编解码、EventLoop 上业务调用的限制，以及 ByteBuf 在同步、异步保留和写出三种情况下的释放规则。',
NULL,
'参考答案：典型 ServerBootstrap 使用 boss 接受连接、worker 处理已注册 Channel 的 I/O；Pipeline 按协议顺序加入帧解码器、字符解码器、业务 handler、字符编码器，帧长必须有限制。EventLoop 不执行阻塞数据库或同步 HTTP，耗时任务交给有界业务 Executor，并限制积压。同步处理引用计数消息时，SimpleChannelInboundHandler 默认在处理后释放；自定义 handler 则按所有权用 finally 或 ReferenceCountUtil 释放。异步保留消息或 slice 前按共享关系 retain，完成后由异步消费者 release。原始 ByteBuf 成功交给 writeAndFlush 后所有权转移给出站管线，不能再 finally 重复释放；若写出前失败且所有权尚未转移，由当前持有者释放。还需用 isWritable 和高低水位线控制慢消费者，并做泄漏检测和半包测试。',
'["说明boss接受连接和worker处理I/O及Pipeline顺序","指出EventLoop不能阻塞且业务执行器必须有界","区分SimpleChannelInboundHandler自动释放与手动释放","异步保留或slice需要retain并最终release","writeAndFlush所有权转移且慢消费者需要可写性控制"]',
'HUMAN', 'APPROVED', NULL),

(6019, 1565, 'SINGLE_CHOICE', 3,
'FastAPI 的 async def 路径函数中直接调用同步阻塞数据库驱动，主要风险是什么？',
'[{"key":"A","text":"阻塞事件循环，使其他协程无法及时调度"},{"key":"B","text":"自动把该驱动转换成异步驱动且没有风险"},{"key":"C","text":"必然让 Pydantic 校验失效"},{"key":"D","text":"只会把返回状态码改成 204"}]',
'A',
'["A：正确。同步阻塞调用占住事件循环线程，其他协程的等待与调度都会受影响。","B：错误。async 语法不会修改同步驱动的内部实现。","C：错误。它可能影响整体延迟，但与 Pydantic 校验是否失效没有必然关系。","D：错误。阻塞调用不会自动改变响应状态码。"]',
'HUMAN', 'APPROVED',
'正确答案：A。\n选项逐个剖析：A 正确，这是 async 应用中混用同步 I/O 的典型问题；B 错误，必须替换异步驱动或显式交给线程池；C 错误，请求/响应模型校验是独立机制；D 错误，状态码由路由和响应逻辑决定。\n核心机制：async def 只提供可挂起函数的定义，真正的非阻塞依赖 await 背后的异步 I/O。普通 def 路径函数会由 FastAPI 放到外部线程池，但线程池也有并发上限。\n常见误区：全链路写 async 后仍然使用 requests、time.sleep 或同步 ORM，然后认为服务已经非阻塞。应通过事件循环延迟、连接池和压测识别真正阻塞点。'),

(6020, 1565, 'MULTIPLE_CHOICE', 4,
'关于 FastAPI 依赖注入和异步资源管理，哪些说法正确？',
'[{"key":"A","text":"同一请求内同一 Depends 依赖默认会复用结果，而不是跨请求永久缓存"},{"key":"B","text":"yield 依赖可用于集中声明资源获取与清理"},{"key":"C","text":"普通 def 路径函数通常由 FastAPI 放到外部线程池执行"},{"key":"D","text":"异步服务不需要连接池上限，因为协程数量可以无限增加"}]',
'ABC',
'["A：正确。Depends 默认缓存是请求范围，use_cache=False 可针对依赖改变。","B：正确。yield 前获取资源、之后清理，结合上下文管理器能保证释放。","C：正确。普通 def 用于同步代码时在线程池运行，不应与事件循环内阻塞混淆。","D：错误。数据库连接、内存、文件描述符和下游容量仍需要严格限制。"]',
'HUMAN', 'APPROVED',
'正确答案：A、B、C。\n选项逐个剖析：A 正确，请求内缓存可减少重复创建子依赖；B 正确，yield 依赖适合会话等短生命周期资源；C 正确，这是 FastAPI 对同步路径函数的执行方式；D 错误，协程轻量不等于下游资源无限。\n核心机制：依赖注入解决对象组装和生命周期，async/await 解决等待时调度，连接池与线程池解决有限资源共享，三者必须配合。\n常见误区：每个请求创建数据库引擎、在 lifespan 中创建后却不关闭、或让长后台任务继续使用已经关闭的 yield 会话。版本升级时还要核对 yield 退出代码、响应和后台任务的执行边界。'),

(6021, 1565, 'SHORT_ANSWER', 4,
'设计一个 FastAPI 异步用户查询接口，说明应用级资源与请求级会话分别如何创建和关闭、Depends 的缓存语义、普通 def 与 async def 的选择，以及后台任务的资源边界。',
NULL,
'参考答案：数据库引擎、连接池和可复用异步 HTTP 客户端在 FastAPI lifespan 中创建，应用关闭时统一释放；每个请求通过 yield 依赖从 async_session_factory 创建 AsyncSession，使用 async with 或 try/finally 在请求结束清理。路径函数用 Annotated[AsyncSession, Depends(get_session)] 注入并 await 异步查询。Depends 默认在同一请求依赖图中缓存同一可调用依赖的结果，不是跨请求缓存，必要时 use_cache=False。全异步 I/O 使用 async def；必须运行同步阻塞代码时普通 def 会进入外部线程池，也可用受控线程池显式卸载，并限制并发。后台任务不能假设请求 yield 会话仍可用，长任务应自己创建会话或交给独立任务队列，并按目标 FastAPI 版本确认响应与依赖退出顺序。所有下游设置超时、取消与连接池上限。',
'["lifespan管理引擎/客户端并在关闭时释放","yield或async with管理请求AsyncSession","说明Depends请求内缓存与use_cache","区分普通def线程池和async异步驱动并限制并发","后台任务独立管理资源且有超时取消"]',
'HUMAN', 'APPROVED', NULL),

(6022, 1566, 'SINGLE_CHOICE', 3,
'在 NestJS 典型 HTTP 请求链中，下列哪个顺序正确？',
'[{"key":"A","text":"Guards → Interceptors 前置 → Pipes → Controller → Interceptors 后置"},{"key":"B","text":"Pipes → Controller → Guards → Middleware → Interceptors"},{"key":"C","text":"Controller → Guards → Pipes → Middleware → Interceptors"},{"key":"D","text":"Interceptors → Exception Filters → Guards → Pipes → Middleware"}]',
'A',
'["A：正确。守卫先允许请求，拦截器包裹调用，管道在处理器参数进入前执行。","B：错误。管道不会在守卫前按此顺序执行，Controller 也不是先于 Guard。","C：错误。Controller 在 Guard 和参数 Pipe 之后执行。","D：错误。Middleware 位于典型链前端，Exception Filter 处理异常而非固定先于 Guard。"]',
'HUMAN', 'APPROVED',
'正确答案：A。\n选项逐个剖析：A 正确，完整常见链还可向前补 Middleware、向后补 Exception Filters；B 错误，把 Guard 放在 Controller 后失去入口授权意义；C 错误，参数必须先经过管道再调用 Controller；D 错误，中间件与过滤器的位置被颠倒。\n核心机制：Interceptor 通过 next.handle() 包裹后续调用，所以前置逻辑在 Pipe/Controller 前，后置 RxJS 逻辑在结果返回时执行；Pipe 则专注于参数转换和校验。\n常见误区：只背“全局、控制器、方法”注册顺序而忽略组件层级，或把 Guard 和 Pipe 都当成同一种 AOP。排障应画完整请求链，再确定绑定点和作用域。'),

(6023, 1566, 'MULTIPLE_CHOICE', 4,
'关于 NestJS 模块、守卫、管道与拦截器，哪些说法正确？',
'[{"key":"A","text":"跨模块注入 Provider 时，提供方模块通常需要 export，使用方模块需要 import"},{"key":"B","text":"ValidationPipe 可结合 DTO 元数据进行转换与校验"},{"key":"C","text":"Interceptor 的 next.handle() 返回 Observable，可用 RxJS 处理结果"},{"key":"D","text":"只要类标注 @Injectable，就无需在任何 Module 注册即可被所有模块注入"}]',
'ABC',
'["A：正确。模块 imports/exports 定义 Provider 的可见边界。","B：正确。whitelist、transform 等选项配合 class-validator/class-transformer 工作。","C：正确。CallHandler 提供 Observable 结果流，可使用 tap、map、catchError 等。","D：错误。@Injectable 只声明可注入能力，Provider 仍需注册且满足模块可见性。"]',
'HUMAN', 'APPROVED',
'正确答案：A、B、C。\n选项逐个剖析：A 正确，导出和导入共同建立跨模块依赖；B 正确，ValidationPipe 是输入边界常用组件；C 正确，拦截器基于 RxJS 可组合调用前后行为；D 错误，没有模块注册的 Provider 不会因注解自动变成全局面。\n核心机制：Nest DI 容器按模块解析 Provider；Guard 负责 canActivate，Pipe 负责 transform，Interceptor 负责 intercept，不同职责通过统一 ExecutionContext 获取当前调用信息。\n常见误区：把权限校验藏进 DTO Pipe，或在 Interceptor 里忘记返回 next.handle() 导致请求无法完成。升级 Nest 主版本还应同步检查 @nestjs/*、Express/Fastify 和第三方包的兼容关系。'),

(6024, 1566, 'SHORT_ANSWER', 4,
'请为 NestJS 用户创建接口设计模块、守卫、管道和拦截器，说明各自代码职责、执行顺序，以及全局 ValidationPipe 的 whitelist、forbidNonWhitelisted、transform 含义。',
NULL,
'参考答案：UsersModule 注册 UsersController、UsersService 和所需组件，UsersService 若跨模块使用则由本模块 exports、其他模块 imports。AuthenticatedGuard 实现 CanActivate，从 ExecutionContext 获取 request，验证上游认证结果并决定是否放行。CreateUserDto 使用 class-validator 约束，Controller 的 @Body 由 ValidationPipe 转换和校验，@Post 调用 Service。TimingInterceptor 实现 NestInterceptor，调用前记录时间，返回 next.handle().pipe(tap(...)) 观察完成，不吞异常。典型顺序为 Middleware、Guard、Interceptor 前置、Pipe、Controller/Service、Interceptor 后置，异常交给 Exception Filter。whitelist 剥离 DTO 未声明属性，forbidNonWhitelisted 对未知属性直接报错，transform 将普通对象转换为目标 DTO 类型并按配置转换参数。守卫假设的 request.user 来源、公开路由、错误响应和日志脱敏均需测试。',
'["模块providers/controllers及exports/imports边界","Guard负责访问决策且说明身份来源","DTO与ValidationPipe及Service调用链","Interceptor返回next.handle并用RxJS且不吞异常","准确解释三个ValidationPipe选项和完整顺序"]',
'HUMAN', 'APPROVED', NULL),

(6025, 1567, 'SINGLE_CHOICE', 3,
'在 Go 1.22+ 的 net/http 中，要取得路由 GET /users/{id} 的 id 路径变量，应使用什么？',
'[{"key":"A","text":"调用 Request.PathValue，并传入路径变量名 id"},{"key":"B","text":"调用 URL.Query().Get，并传入 {id} 作为查询参数名"},{"key":"C","text":"调用 Header.Get，并传入 id 作为请求头名称"},{"key":"D","text":"调用 http.DetectContentType 检测响应内容类型，而不是读取路径变量"}]',
'A',
'["A：正确。Go 1.22 增强 ServeMux 的路径变量可通过 Request.PathValue 读取。","B：错误。Query 读取 URL 查询参数，不会读取命名路径段。","C：错误。Header 读取 HTTP 请求头，与路径变量无关。","D：错误。DetectContentType 用于内容类型嗅探，不是路由取值 API。"]',
'HUMAN', 'APPROVED',
'正确答案：A。\n选项逐个剖析：A 正确，mux.HandleFunc("GET /users/{id}", handler) 与 r.PathValue("id") 配套；B 错误，查询参数是 ?id=... 的另一来源；C 错误，路径 id 不在请求头中；D 错误，内容类型检测与路由无关。\n核心机制：Go 1.22 ServeMux 在路由匹配时解析方法和路径通配符，并把命名段保存为请求的 path values。Go 1.21 及更早版本不能照搬该语法。\n常见误区：升级 Go 版本号后仍使用旧路由器的行为推断匹配优先级，或省略 GET 导致方法约束与预期不同。应为 404、405、通配符冲突和路径转义写路由测试。'),

(6026, 1567, 'MULTIPLE_CHOICE', 4,
'关于 Go net/http 中间件与生产服务配置，哪些说法正确？',
'[{"key":"A","text":"中间件可写成 func(http.Handler) http.Handler，并通过嵌套明确调用顺序"},{"key":"B","text":"数据库和下游 HTTP 调用应传递 r.Context()，以响应取消和截止时间"},{"key":"C","text":"生产服务只需调用 http.ListenAndServe，超时和优雅停机会自动得到完整保障"},{"key":"D","text":"包装 ResponseWriter 记录状态时，要留意 Flusher、Hijacker 等可选接口"}]',
'ABD',
'["A：正确。Handler 签名让日志、认证、恢复等能力可组合，外层先进入后返回。","B：正确。传递请求上下文可让客户端断开或 deadline 触发下游取消。","C：错误。生产需显式配置 Server 超时，并用 signal 与 Shutdown 管理生命周期。","D：正确。简单包装可能破坏流式响应或连接升级所需的底层能力。"]',
'HUMAN', 'APPROVED',
'正确答案：A、B、D。\n选项逐个剖析：A 正确，标准中间件模型不依赖全局注册；B 正确，context 是请求取消传播主通道；C 错误，便捷入口不会替业务决定全部超时和停机策略；D 正确，ResponseWriter 的可选接口影响流式、WebSocket 等功能。\n核心机制：Server 调用最外层 Handler，中间件逐层包裹，最终 ServeMux 选择业务 Handler；响应头、状态码和 Body 由 ResponseWriter 管理，Header 需在 WriteHeader 前设置。\n常见误区：中间件顺序写反、认证失败后仍调用 next.ServeHTTP、所有请求机械使用相同 WriteTimeout，或用 context.Value 传大量业务数据。这些都与框架抽象的正确使用有关。'),

(6027, 1567, 'SHORT_ANSWER', 4,
'用 Go 1.22 标准库设计一个生产向 HTTP 服务骨架：说明路由、日志/认证/恢复中间件顺序、ResponseWriter 注意点、超时、context 取消与优雅停机。',
NULL,
'参考答案：使用私有 http.NewServeMux，注册带方法和路径变量的模式，例如 GET /users/{id}，处理器用 r.PathValue 读取。中间件统一为 func(http.Handler) http.Handler，通常 recover 放在足够外层以覆盖下游 panic，日志可在外层记录完整请求，认证内层拒绝时不得调用 next；实际顺序按需求明确。ResponseWriter 在 WriteHeader 前设置 Content-Type，若包装记录状态码/字节数，要保留或正确处理 Flusher、Hijacker、ReaderFrom 等可选接口。使用显式 http.Server 设置 ReadHeaderTimeout、ReadTimeout、WriteTimeout、IdleTimeout，SSE/WebSocket 单独评估。数据库与下游请求传递 r.Context() 并设置 deadline。监听 OS signal 后停止接新流量，调用带超时 context 的 server.Shutdown，等待进行中请求退出，再关闭资源；Shutdown 无法等待的后台任务需单独管理。测试慢客户端、客户端取消、panic 和 404/405。',
'["私有ServeMux和Go1.22方法/PathValue路由","中间件签名与recover/logging/auth顺序及拒绝短路","WriteHeader前设Header及ResponseWriter可选接口","Server各项超时与r.Context传播","signal加带deadline的Shutdown和剩余资源清理"]',
'HUMAN', 'APPROVED', NULL),

(6028, 1568, 'SINGLE_CHOICE', 3,
'gRPC 四种调用模式中，“客户端连续发送多条消息，服务端最终返回一条消息”属于哪一种？',
'[{"key":"A","text":"Unary"},{"key":"B","text":"Server streaming"},{"key":"C","text":"Client streaming"},{"key":"D","text":"Bidirectional streaming"}]',
'C',
'["A：错误。Unary 是一个请求消息对应一个响应消息。","B：错误。Server streaming 是一个请求消息对应多个服务端响应。","C：正确。Client streaming 由客户端发送消息流，服务端完成后返回单个响应。","D：错误。双向流允许双方各自发送多条消息，而非最终只有一个服务端响应的固定模式。"]',
'HUMAN', 'APPROVED',
'正确答案：C。\n选项逐个剖析：A 错误，Unary 没有客户端消息流；B 错误，方向相反，服务端才是多消息发送方；C 正确，对应 rpc Upload(stream Message) returns (UploadReply)；D 错误，双向流在 proto 中请求与响应两侧都标 stream。\n核心机制：四种模式描述应用层消息基数和方向，不改变它们都基于 HTTP/2 stream 承载这一事实。客户端流仍需处理 onCompleted、错误、取消和应用背压。\n常见误区：把“流式”理解成响应一定是无限流，或认为客户端流在 grpc-java 中可以用 blocking stub 按普通迭代方式完成。客户端流和双向流通常使用 async stub。'),

(6029, 1568, 'MULTIPLE_CHOICE', 5,
'关于 gRPC、HTTP/2、Protobuf 与流式调用，哪些说法正确？',
'[{"key":"A","text":"deadline 是单次 RPC 的整体截止时间，应与连接 idle/keepalive 等概念区分"},{"key":"B","text":"HTTP/2 多路复用后，共享 TCP 连接时丢包绝不可能影响多个 stream"},{"key":"C","text":"流式 RPC 仍需应用层限制缓存与处理速度，不能只依赖 HTTP/2 流控"},{"key":"D","text":"proto 删除字段时应避免编号被未来字段复用，可使用 reserved 保留"}]',
'ACD',
'["A：正确。调用 deadline、连接保活和代理空闲超时属于不同层次，需分别配置。","B：错误。HTTP/2 多路复用不消除 TCP 丢包带来的跨 stream 影响。","C：正确。应用仍可能无限生产或缓存消息，必须实施背压和资源上限。","D：正确。复用编号可能让旧数据或旧客户端被错误解释，reserved 可防止误用。"]',
'HUMAN', 'APPROVED',
'正确答案：A、C、D。\n选项逐个剖析：A 正确，deadline 作用于单次调用并可在链路传播；B 错误，HTTP/2 解决部分 HTTP 层队头问题，不等于 TCP 层无影响；C 正确，HTTP/2 flow control 不能替业务限制所有队列；D 正确，wire 兼容需要稳定编号和类型。\n核心机制：一次 RPC 映射到 HTTP/2 stream，连接负责复用和帧流控，gRPC 负责消息与状态，应用负责生产消费速度、资源清理和语义兼容。\n常见误区：只改 proto 字段名就认为必然破坏 wire 兼容，或改字段语义却不通知客户端；另外 usePlaintext 仅限本机开发，生产仍需 TLS 与认证授权。'),

(6030, 1568, 'SHORT_ANSWER', 5,
'请用 proto 形式说明 gRPC 四种调用模式，并解释 HTTP/2 多路复用、deadline、取消、流控与背压各自解决的问题；grpc-java 选择 Stub 时有什么限制？',
NULL,
'参考答案：一元写 rpc Get(Request) returns (Reply)；服务端流写 rpc Watch(Request) returns (stream Reply)；客户端流写 rpc Upload(stream Request) returns (Reply)；双向流写 rpc Chat(stream Request) returns (stream Reply)。HTTP/2 多路复用让多个 RPC stream 共享连接，减少连接层面的串行限制，但共享 TCP 时丢包仍可能影响多个 stream。deadline 限定单次调用整体最迟完成时间并应向下游传播；取消表示调用方提前终止，双方需停止工作并释放资源；HTTP/2 flow control 控制帧发送与接收窗口，应用背压还要限制业务队列、回调速度和未处理消息，不能无限缓存。grpc-java blocking stub 适合一元与服务端流，客户端流和双向流应使用 async stub；future stub 也不提供完整双向流模型。生产还要设置最大消息大小、TLS、认证授权、连接与代理超时，并保证 onError/onCompleted 后不再发送。',
'["用带stream的proto签名准确区分四种模式","说明HTTP2复用及TCP层限制","区分deadline与取消并传播和清理资源","区分HTTP2流控与应用背压/队列限制","说明grpc-java blocking/async stub限制及生产安全约束"]',
'HUMAN', 'APPROVED', NULL);
