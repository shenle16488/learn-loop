-- V30: 新增领域 82（Spring Boot 3.x 新特性与迁移），覆盖 3.2/3.3/3.4/3.5 的核心变化
INSERT INTO knowledge_domain (id, name, tech_stack, sort_order) VALUES
(82, 'Spring Boot 3.x 新特性与迁移', 'java', 82);

INSERT INTO knowledge_point (id, domain_id, parent_id, name, difficulty, frequency, description) VALUES
(1552, 82, 0, 'Spring Boot 3.x 全景变化：2.x 到 3.x 迁移地图', 4, 5, 'Jakarta EE 迁移、最低 Java 17、依赖升级、破坏性变更清单'),
(1553, 82, 0, 'GraalVM Native Image 与 AOT 编译', 5, 5, 'native-image、Spring AOT、Runtime Hints、性能对比与限制'),
(1554, 82, 0, '虚拟线程（Virtual Threads）与 Spring Boot 3.2+', 4, 5, 'Java 21 虚拟线程、spring.threads.virtual.enabled、异步场景应用'),
(1555, 82, 0, '结构化日志（Structured Logging）', 3, 4, 'Logback JSON/ETW、日志属性、Distributed Tracing 集成'),
(1556, 82, 0, 'Configuration Properties 改进与新自动配置', 4, 4, '@ConfigurationProperties 新能力、TaskExecutor 更名、新 starters'),
(1557, 82, 0, 'Spring Boot 3.x Actuator 增强与可观测', 4, 4, '指标采集、Prometheus 集成、Observability API、Micrometer 统一'),
(1558, 82, 0, 'Spring Boot 3.4/3.5 最新变化速查', 3, 3, '3.4 Spring AI 集成、3.5 Structured Logging 改进、TaskExecutor 断舍离');

INSERT INTO knowledge_card (knowledge_point_id, title, content, source_ref) VALUES
(1552, 'Spring Boot 3.x 全景变化：从 2.x 到 3.x 的迁移地图', '## 版本与 Java 基线
| 版本 | 发布时间 | 最低 Java | 推荐 Java | Spring Framework |
|---|---|---|---|---|
| **3.0** | 2022.11 | Java 17 | Java 17-19 | Spring 6.0.x |
| **3.1** | 2023.05 | Java 17 | Java 17-21 | Spring 6.0.x |
| **3.2** | 2023.11 | Java 17 | Java **21**（推荐） | Spring 6.1.x |
| **3.3** | 2024.05 | Java 17 | Java 21 | Spring 6.1.x |
| **3.4** | 2024.11 | Java 17 | Java 21 | Spring 6.2.x |
| **3.5** | 2025.05 | Java 17 | Java 21 | Spring 6.2.x |

**结论**：新 Spring Boot 3.x 项目可优先选择受支持版本搭配 **Java 21**，使用虚拟线程、record patterns、sequenced collections 等特性，并以官方兼容矩阵为准。

## 必须改的：Jakarta EE 包名迁移
Spring Boot 3 基于 Jakarta EE 10，相关 `javax.*` 包名迁移到 `jakarta.*`——这是最核心的破坏性变更：
```
javax.servlet          → jakarta.servlet
javax.validation       → jakarta.validation
javax.persistence      → jakarta.persistence
javax.mail             → jakarta.mail
javax.annotation       → jakarta.annotation
javax.xml.bind         → jakarta.xml.bind（JAXB 已从 JDK 移出）
```

### 自动迁移工具
```bash
# 用 IntelliJ IDEA 的 Jakarta EE 迁移功能自动改包名
# 或用 OpenRewrite 的 Boot 3 Upgrade Recipe
mvn rewrite:run -Drewrite.recipeArtifactCoordinates=org.openrewrite.recipe:rewrite-spring:LATEST \
    -Drewrite.activeRecipes=org.openrewrite.java.spring.boot3.UpgradeSpringBoot_3_2
```
OpenRewrite 能自动完成大量机械修改，剩余工作主要是依赖 javax 包的第三方库升级、行为差异处理和回归测试。

## 依赖升级清单
| 依赖 | Boot 2.x | Boot 3.x |
|---|---|---|
| Spring Framework | 5.x | 6.x |
| Spring Security | 5.x | **6.x（配置方式变化大）** |
| Spring Data | 2.x | 3.x |
| Hibernate | 5.x | **6.x（包名也迁移到 jakarta）** |
| Tomcat | 9.x | **10.1+** |
| Jackson | 2.x | 2.15+（按 Boot 依赖管理） |
| Spring Cloud | 2021.x | **2022.x+（具体版本按兼容矩阵选择）** |

## 其他破坏性变化
- **Spring Boot Maven/Gradle Plugin 配置**：检查 `spring-boot.run.jvmArguments` 等构建配置，并按新版本文档调整。
- **自动配置导入位置变了**：Boot 2 使用 `META-INF/spring.factories`，Boot 3 使用 `META-INF/spring/org.springframework.boot.autoconfigure.AutoConfiguration.imports`。**如果自定义 starter 还只写旧文件，Boot 3 不会按旧方式加载自动配置**。
- **ApplicationRunner/CommandLineRunner 排序**：检查 `@Order`、`Ordered` 及实际启动行为，避免依赖未明确声明的执行顺序。
- **Actuator endpoint 暴露方式**：需要显式配置 `management.endpoints.web.exposure.include`，生产环境不要直接暴露全部端点。
- **TaskExecutor Bean 名称变更（3.5）**：Boot 3.5 保留 `applicationTaskExecutor`，移除旧别名 `taskExecutor`。如果代码使用 `@Resource(name = "taskExecutor")`，升级后可能报 NoSuchBeanDefinitionException。

## 迁移策略建议
| 策略 | 适用 | 步骤 |
|---|---|---|
| **直接升级受支持的 3.x** | 新项目 / Boot 2.7 | 升级 Java → OpenRewrite 自动迁移 → 修编译错误 → 全量测试 |
| **渐进迁移** | Boot 2.5 或更早 | 先升级到 Boot 2.7（兼容部分新旧自动配置格式）→ 处理 javax 到 jakarta → 再升级到 3.x |
| **Docker 基础镜像** | 容器化项目 | 使用受支持的 `eclipse-temurin:21-jre` 等镜像替代过旧的 JDK 11 镜像，并评估 Alpine 兼容性 |

## 面试易错点
1. Jakarta EE 包名迁移不是 Spring Boot 自行发明的——Java EE 移交 Eclipse Foundation 后演进为 Jakarta EE，相关生态统一迁移了命名空间。
2. Boot 2.7 可作为过渡版本——它支持新的自动配置 imports 文件，同时保留部分旧机制。跨大版本迁移可以先在 2.7 完成前置清理。
3. Spring Cloud 版本要和 Boot 匹配：应查官方兼容矩阵，**版本不匹配可能直接导致启动失败或运行时异常**。
4. Boot 3.5 的 TaskExecutor 变化：旧代码用 `@Qualifier("taskExecutor")` 的应改为 `@Qualifier("applicationTaskExecutor")`，或直接按类型注入并明确所需执行器。', 'Spring Boot 官方迁移指南、Spring Boot 3.5 发布公告、OpenRewrite Boot 3 Recipe、阿里云 Boot 2 到 3 迁移实战'),

(1553, 'GraalVM Native Image + Spring AOT：秒级启动的秘密', '## 为什么需要 Native Image
传统 Spring Boot 应用启动需要经历 JVM 启动、类加载、Bean 创建和即时编译预热，启动时间通常为秒级，内存中还包含 JVM 与运行时元数据开销。GraalVM Native Image 在构建期进行**封闭世界静态分析和提前编译**，把应用及所需依赖生成平台相关的本地可执行文件：
- 启动时间可降至几十到几百毫秒，具体取决于应用规模、初始化逻辑和运行环境。
- 通常能降低冷启动内存占用，但不代表所有工作负载都更省内存。
- 适合 Serverless、需要快速弹性扩缩容的容器服务和边缘计算场景。
- 代价是构建更慢、动态能力受到约束，排障和性能测试方法也会变化。

## 编译流程
```
Java 源码 → class 文件
  → Spring AOT 处理应用上下文、生成优化后的 Bean 定义与源码
  → 收集反射、资源、序列化和代理等 Runtime Hints
  → GraalVM native-image 封闭世界静态分析
  → 编译可达代码并生成 ELF、Mach-O 或 PE 可执行文件
```
静态分析要求构建期能够确定可达代码。运行时才发现的反射目标、资源或代理接口如果没有元数据，可能在 native 测试中失败，而不是被编译器自动猜出来。

## 快速上手
```xml
<!-- pom.xml：版本仅作示例，实际应选择相互兼容且受支持的版本 -->
<parent>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-starter-parent</artifactId>
    <version>3.5.0</version>
</parent>

<dependencies>
    <dependency>
        <groupId>org.springframework.boot</groupId>
        <artifactId>spring-boot-starter-web</artifactId>
    </dependency>
</dependencies>

<build>
    <plugins>
        <plugin>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-maven-plugin</artifactId>
        </plugin>
    </plugins>
</build>
```

```bash
# 使用 GraalVM JDK，并通过 Boot 自带的 native profile 构建
mvn -Pnative native:compile

# 也可以构建包含 native 可执行文件的容器镜像
mvn -Pnative spring-boot:build-image

# 本地构建后直接运行
./target/myapp
```
构建前应运行常规测试，并使用 `mvn -PnativeTest test` 等原生测试流程验证反射、序列化和资源加载。示例日志中的启动时间只能说明某次运行，不能当作所有应用的性能承诺。

## Spring AOT 做了什么
AOT（Ahead-Of-Time Processing）在构建期执行部分原本发生在启动期的处理：
- 在禁止提前实例化 Bean 的约束下处理应用上下文，生成更直接的 Bean 定义和配置代码。
- 对自动配置与条件进行评估和裁剪，减少运行期扫描与条件判断；依赖运行环境的行为仍需测试。
- 为已知的反射、动态代理、资源和序列化需求生成 Runtime Hints。
- 为后续 GraalVM 编译准备输入，但 **AOT 本身不等于 Native Image**。

### Runtime Hints 常见注册方式
```java
// 方式 1：为 JSON 绑定等场景注册类型
@RegisterReflectionForBinding({OrderRequest.class, OrderResponse.class})
@Configuration
public class WebConfig {
}

// 方式 2：集中注册反射、资源与 JDK 代理
@Configuration
@ImportRuntimeHints(MyHintsRegistrar.class)
public class NativeConfig {
}

class MyHintsRegistrar implements RuntimeHintsRegistrar {
    @Override
    public void registerHints(RuntimeHints hints, ClassLoader classLoader) {
        hints.reflection().registerType(
            SomeClass.class,
            MemberCategory.INVOKE_DECLARED_METHODS
        );
        hints.resources().registerPattern("mapper/*.xml");
        hints.proxies().registerJdkProxy(SomeInterface.class);
    }
}
```
方式 3 是提供 GraalVM reachability metadata 或框架支持的 JSON 配置。优先使用 Spring API 和依赖自带的元数据仓库，避免为整个包无差别开放所有成员；过宽配置会增大二进制并削弱静态分析收益。

## 性能对比：看指标，不看口号
| 指标 | 传统 JVM 运行 | Native Image | 正确理解 |
|---|---|---|---|
| 冷启动 | 通常秒级 | 通常显著更快 | 优势最明确，但要包含真实依赖初始化测试 |
| 初始内存 | 包含 JVM 与元数据开销 | 通常更低 | 稳态内存仍由缓存、连接池和业务对象决定 |
| 峰值吞吐 | JIT 可长期采集画像并动态优化 | 取决于 GraalVM、GC 与构建选项 | 不能笼统宣称 native 更高 |
| 延迟 | 预热后通常稳定 | 冷启动优势明显，稳态需实测 | 必须分别测冷启动和稳态 |
| 构建耗时与产物 | 构建快，JAR 跨平台 | 构建慢，产物与平台相关 | CI 需要更多 CPU、内存和缓存 |

## 重要限制（面试必问）
| 限制 | 原因 | 应对方式 |
|---|---|---|
| **运行时动态加载类受限** | 封闭世界要求构建期确定代码 | 将所需实现纳入构建，避免运行期下载并加载 JAR |
| **反射需要元数据** | 静态分析无法穷举字符串拼出的目标 | 使用 Runtime Hints 与共享元数据，并做 native 测试 |
| **动态代理需要预先声明** | 代理接口必须在构建期可知 | 使用 Spring AOT 生成结果或显式注册代理 |
| **序列化模型需要提示** | Jackson 等框架会反射访问模型 | 使用 `@RegisterReflectionForBinding` 等机制 |
| **运行时字节码增强受限** | 不能在原生镜像里随意生成新类 | 在构建期完成增强，检查 ByteBuddy、Javassist 等使用点 |
| **JVM Agent 与诊断方式不同** | 不再按普通 JVM 方式运行全部 Agent | 使用 native 支持的诊断能力和构建选项，提前验证监控方案 |
| **热部署不适用** | 产物是固定本地二进制 | 开发用 JVM，发布走不可变镜像与滚动升级 |

## 组件支持要按版本验证
| 组件 | 支持情况 | 核对重点 |
|---|---|---|
| Spring Web MVC / WebFlux | Boot 3 提供支持 | 视图技术、过滤器及第三方 Servlet 组件 |
| Spring Data JPA | 受支持但有额外约束 | Hibernate 模型、实体监听器和数据库驱动 |
| Spring Security | 受支持 | 自定义表达式、动态代理和扩展模块 |
| MyBatis | 取决于 MyBatis 与 Spring 集成版本 | Mapper XML、类型处理器和反射模型 |
| Redis / Kafka | 取决于客户端及 Spring 集成版本 | 序列化器、监听器和自定义类型 |
| Spring Cloud / Dubbo / RocketMQ | 不可一概而论 | 必须逐项查官方兼容矩阵并跑 native 集成测试 |

## 面试易错点
1. Native Image **不是性能银弹**。它最稳定的收益是冷启动和初始 footprint；峰值吞吐可能与充分预热的 JIT 不同，必须用同一负载压测。
2. Runtime Hints 不是让编译器保留所有动态能力的万能开关。错误目标、资源路径或序列化配置仍会在运行期暴露，测试必须直接运行 native 产物。
3. AOT 与 Native Image 是两个概念：Spring AOT 可以为 JVM 和 native 构建做预处理，使用 AOT 不代表产物一定是本地二进制。
4. 启动快不等于请求都快。连接池预热、缓存填充、首次 TLS 握手等成本仍存在，Serverless 冷启动评测要覆盖完整请求链路。
5. 不能照搬传统 JVM 的 Agent、远程调试和热更新方案；可观测性与发布流程必须在引入 native 之前一起设计。', 'Spring Boot 3 Native Image 文档、GraalVM Native Image 文档、Spring AOT 文档、阿里云 Spring Boot 3 Native 实战'),

(1554, '虚拟线程：让 Java 后端单机扛下百万并发', '## 什么是虚拟线程
Java 21 虚拟线程（Virtual Threads）是 Project Loom 的核心产出——**轻量级线程对象，可以创建大量实例**，而平台线程（OS Thread）创建几千个就可能导致 OS 资源耗尽。

### 对比
| 维度 | 平台线程（Platform Thread） | 虚拟线程（Virtual Thread） |
|---|---|---|
| 本质 | 由 JVM 映射到 OS 线程 | JVM 调度到少量载体线程执行 |
| 创建成本 | 默认较大栈空间 + 内核数据结构 | 初始开销较小，栈按需存放在堆中 |
| 最大数量 | 通常受 OS 与内存限制 | 可远多于平台线程，仍受堆和下游资源限制 |
| 切换成本 | 涉及 OS 线程调度 | 主要由 JVM 在用户态调度 |
| 阻塞行为 | 阻塞 = 占住 OS 线程 | 可挂起阻塞操作 = **让出载体线程**，其他虚拟线程继续用 |

## Spring Boot 3.2+ 如何开启
```yaml
# application.yml：Spring Boot 3.2+ 原生支持，运行时使用 Java 21+
spring:
  threads:
    virtual:
      enabled: true
```

```java
// Java 代码也可以直接创建虚拟线程
@SpringBootApplication
public class MyApp {
    public static void main(String[] args) {
        Thread.startVirtualThread(() -> System.out.println("Hello from virtual thread!"));
    }
}
```
开启后，Spring Boot 会让支持的组件使用虚拟线程：
- 嵌入式 Web 服务器的**请求处理线程**（以具体服务器支持为准）。
- `@Async` 使用的 `applicationTaskExecutor`。
- `@Scheduled` 定时任务的执行器。
- 相关自动配置的简单异步任务执行场景；响应式 WebClient 不应被误解为需要虚拟线程才能并发。

## 实战场景
### 1. 同步阻塞 IO 场景（收益最大）
每个 HTTP 请求处理中需要调数据库 + 调外部 API + 读文件——传统平台线程模型下，每一步阻塞都占住一个 OS 线程。虚拟线程在可挂起的阻塞 IO 中让出载体线程给其他请求。
```java
// 传统做法：用线程池 + CompletableFuture 异步编排
CompletableFuture.supplyAsync(() -> db.query(userId), dbExecutor)
    .thenCombine(CompletableFuture.supplyAsync(() -> api.call(id), apiExecutor), ...);

// 虚拟线程做法：保留直观的同步代码，由虚拟线程执行阻塞任务
Order order = db.query(userId);
UserInfo info = api.call(order.userId);
return buildResponse(order, info);
```

### 2. 爬虫/批量任务
传统做法用固定大小线程池限制并发。虚拟线程下可以采用每个任务一个虚拟线程的模型，但仍要用信号量限制下游并发：
```java
// 传统：线程池 + Future
ExecutorService executor = Executors.newFixedThreadPool(200);
List<Future<String>> futures = new ArrayList<>();
for (String url : urls) {
    futures.add(executor.submit(() -> crawl(url)));
}

// 虚拟线程：每任务一个虚拟线程，try-with-resources 会等待任务完成
try (ExecutorService executor = Executors.newVirtualThreadPerTaskExecutor()) {
    for (String url : urls) {
        executor.submit(() -> crawl(url));
    }
}
```

## 关键限制（面试必问）
1. **Java 21 中 synchronized 内的阻塞操作可能 Pin 住载体线程**——长时间 IO 不要放在 synchronized 块里；需要互斥时评估 `ReentrantLock`。JDK 后续版本对此有改进，应按实际运行版本判断。
2. **Pin 问题（Pinned）**：虚拟线程在特定 synchronized 块或 native 调用中可能无法从载体线程卸载，期间不能让出。避免在同步块里做长时间 IO。
3. **普通 ThreadPoolExecutor 仍按自身线程工厂使用平台线程**——需要虚拟线程时使用 `Executors.newVirtualThreadPerTaskExecutor()`，并且不要再把固定池大小当作唯一限流手段。
4. **Spring Boot 3.2+ 自动配置需要 Java 21**——仅设置 enabled=true 并不能在 Java 17 上获得虚拟线程；自定义 `@Async` 执行器也要核对配置。
5. **监控工具要升级**——传统线程数、线程转储和连接池指标的语义会变化，结合 JFR 的虚拟线程事件和 Pin 诊断观察。

## 面试易错点
1. 虚拟线程**不是更快的 CPU 线程**——计算密集型任务不会因为虚拟线程获得额外 CPU。主要收益在高并发、阻塞 IO 密集型场景。
2. `new Thread()` 默认创建的是**平台线程**！要用 `Thread.startVirtualThread()` 或 `Executors.newVirtualThreadPerTaskExecutor()`。
3. synchronized 引发的 Pin 与具体 JDK 版本和代码路径有关——第三方库也在持续适配，升级后要压测而不是盲目开启。
4. 虚拟线程能降低线程成本，但数据库连接、下游 QPS、文件描述符仍是瓶颈；必须用连接池、信号量和超时保护资源。', 'Spring Boot 3.2 发布公告、Project Loom 官方文档、阿里云虚拟线程实战、CSDN Java 21 虚拟线程完全指南'),

(1555, '结构化日志（Structured Logging）：让日志会说话', '## 为什么需要结构化日志
传统日志（`log.info("订单创建成功 userId={}", userId)`）主要是**供人阅读的纯文本**。日志量小、格式稳定时可以靠正则解析；当服务多、字段变化频繁、每天产生大量日志后，Logstash、Loki、ELK 等平台就需要承担脆弱的文本解析工作。
结构化日志把事件表示为字段集合，常见输出是 JSON。时间、级别、日志名、线程、事件名、订单号和 traceId 都成为可检索字段，平台无需先猜测一整段消息的语义。

## Spring Boot 3.4/3.5 的结构化日志能力
Spring Boot 3.4 引入内置结构化日志配置，支持 Logback 与 Log4j2，并可为控制台和文件分别选择格式。常见内置格式包括 ECS、GELF、Logstash；具体格式和增强能力以所用 Boot 小版本文档为准。Boot 3.5 在此基础上继续完善结构化日志支持。
这不是一个叫 `@Log4j2 StructuredLogEvent` 的 Boot 注解，也不要求把现有日志实现全部替换掉。

### 配置方式
```yaml
# application.yml：控制台和文件可以独立配置
logging:
  structured:
    format:
      console: logstash
      file: ecs
```
开发环境可以继续输出便于阅读的文本，生产环境通过 profile 开启 JSON。若同时使用自定义 `logback-spring.xml`，要确认它不会覆盖 Boot 的 encoder 配置。

### 日志示例对比
```text
# 传统文本日志
2025-06-01 14:23:45 INFO [http-nio-8080-exec-3] c.d.s.OrderController - 订单创建成功 userId=12345 orderId=ORD-202506010001
```

```json
{
  "timestamp": "2025-06-01T14:23:45.123+08:00",
  "level": "INFO",
  "logger": "com.demo.spring.OrderController",
  "thread": "http-nio-8080-exec-3",
  "event": "order-created",
  "userId": 12345,
  "orderId": "ORD-202506010001",
  "traceId": "abc123def456"
}
```
不同 formatter 的字段名、嵌套结构和数据类型并不相同。采集端应依据选定格式的 schema 建索引，而不是把上述示例当作所有格式通用的固定协议。

### 用 MDC 传递请求上下文
```java
@Component
public class TraceFilter implements Filter {
    @Override
    public void doFilter(ServletRequest req, ServletResponse res, FilterChain chain)
            throws IOException, ServletException {
        String requestId = UUID.randomUUID().toString().replace("-", "");
        try (MDC.MDCCloseable ignored = MDC.putCloseable("requestId", requestId)) {
            chain.doFilter(req, res);
        }
    }
}
```
`try-with-resources` 很关键：Web 容器和异步执行器会复用线程，若不在结束时清理 MDC，下一个请求可能读到旧字段。异步任务还需要显式做上下文传播，不能假设 ThreadLocal 自动跨线程。

SLF4J 2 也提供流式键值 API：
```java
log.atInfo()
   .setMessage("订单创建成功")
   .addKeyValue("orderId", orderId)
   .addKeyValue("amount", amount)
   .log();
```
`addKeyValue` 是 **SLF4J 2 的 API**，不是 Boot 3.5 新发明的方法；最终如何写入 JSON 由日志实现和所选结构化 formatter 决定。

## 日志与分布式追踪集成
引入 Micrometer Tracing、相应 tracer bridge 和上报组件后，当前 Span 的 traceId、spanId 可以放入 MDC，再由结构化日志输出：
```
一次请求
  ├─ Span：记录服务间调用、耗时和错误
  ├─ 日志：通过 traceId 找回该请求在各服务中的事件
  └─ 指标：按服务、接口、状态码聚合；需要关联单条 Trace 时使用 Exemplar 等机制
```
不要把 traceId、userId 直接当成所有 Prometheus 指标的普通标签，这会产生极高的时间序列基数。生产还要设置合理采样率，并验证异步、消息消费和定时任务中的上下文传播。

## 面试易错点
1. Structured Logging 不是单纯把文本包进 JSON。它要求字段语义稳定、类型明确、事件可关联，底层仍可由 Logback 或 Log4j2 实现。
2. JSON 通常比纯文本占用更多磁盘和网络带宽，但增量比例取决于字段与编码，不能固定声称增加 30% 或 50%；收益是降低解析复杂度并提高检索可靠性。
3. 不要手动拼接 JSON 字符串。手动拼接容易产生转义错误、日志注入和字段类型不一致，应使用日志框架的结构化参数、MDC 与 formatter。
4. MDC 的 key 要统一规范，例如 traceId、tenantId、requestId；同时清理上下文，避免线程复用造成串号。
5. 订单号可以按业务需要记录，密码、令牌、身份证号等敏感数据必须脱敏或不记录。结构化以后字段更容易被索引，也意味着泄露面更明确。', 'Spring Boot 3.4/3.5 发布公告、Spring Boot Structured Logging 文档、Logback 官方结构化支持、阿里云结构化日志最佳实践'),

(1556, 'Configuration Properties 改进与新自动配置', '## @ConfigurationProperties 在 Boot 3.x 中的推荐写法
构造器绑定和 record 支持并不是 Boot 3.0 才突然出现的能力，Boot 2.x 后期已经提供。Boot 3.x 中应继续使用这些能力，同时把校验注解从 `javax.validation` 迁移到 `jakarta.validation`。

### JavaBean 绑定：适合需要 setter 的场景
```java
@Component
@ConfigurationProperties(prefix = "app.cache")
public class CacheProperties {
    private long ttl;
    private int maxSize;

    public long getTtl() { return ttl; }
    public void setTtl(long ttl) { this.ttl = ttl; }
    public int getMaxSize() { return maxSize; }
    public void setMaxSize(int maxSize) { this.maxSize = maxSize; }
}
```

### record + 构造器绑定：配置对象更简洁
```java
@ConfigurationProperties(prefix = "app.cache")
@Validated
public record CacheProperties(
    @Min(1) long ttl,
    @Min(10) int maxSize
) {
}
```

```java
// 方式一：精确启用一个配置类
@Configuration
@EnableConfigurationProperties(CacheProperties.class)
public class CacheConfiguration {
}

// 方式二：在应用入口按包扫描
@SpringBootApplication
@ConfigurationPropertiesScan
public class Application {
}
```
record 不需要无参构造器和 setter；只有一个构造器时通常不需要额外标注 `@ConstructorBinding`，存在多个构造器时才要明确指出绑定构造器。`@Validated` 配合 Jakarta Validation 注解可在启动时拒绝非法配置，但校验不是注解写上就必然生效，还要确保配置类已注册且校验依赖存在。

```yaml
app:
  cache:
    ttl: 5000
    max-size: 1000  # Relaxed Binding 自动映射到 maxSize
```

### 构造器绑定的收益与边界
- **绑定后不可通过 setter 修改**：减少运行期意外改写；如果 record 中包含可变集合或对象，仍要考虑深层可变性。
- **启动期快速失败**：`@Min`、`@Max`、`@NotNull` 等约束能把错误配置挡在启动阶段。
- **类型转换更明确**：可绑定 `Duration`、`DataSize`、枚举和嵌套对象，必要时用 `@DurationUnit`、`@DataSizeUnit` 指定默认单位。
- **注册方式不能遗漏**：使用 `@Component`、`@EnableConfigurationProperties` 或 `@ConfigurationPropertiesScan` 之一即可，避免重复注册。

## Spring Cloud Bootstrap：不要误记成 Boot 3.4 新变更
传统 Bootstrap 用于在 Spring Cloud Config、Nacos 等场景中提前创建引导上下文并加载远程配置。**Spring Cloud 2021.x 起就不再默认启用传统 Bootstrap**，不是 Spring Boot 3.4 才做的破坏性修改。
旧项目可临时通过以下依赖恢复兼容行为：
```xml
<dependency>
    <groupId>org.springframework.cloud</groupId>
    <artifactId>spring-cloud-starter-bootstrap</artifactId>
</dependency>
```
新项目通常优先使用 `spring.config.import`，例如按 Spring Cloud Config 文档导入远程配置。Nacos 等组件有自己的 import 语法和版本要求，不能直接照抄 Config Server 示例。
Bootstrap 引入了单独的引导上下文和更复杂的配置优先级。迁移时重点检查 `bootstrap.yml`、`application.yml`、profile 激活顺序以及远程配置失败策略，而不是只加一个依赖。

## Boot 3.5 的 TaskExecutor Bean 名称调整
Boot 3.5 移除了自动配置执行器的旧 `taskExecutor` 别名，保留 `applicationTaskExecutor`。依赖旧名称的代码需要调整：
```java
// 旧写法：升级到 3.5 后可能找不到该名称
@Resource(name = "taskExecutor")
private Executor executor;

// 新写法：显式指定保留的 Bean 名称
@Resource(name = "applicationTaskExecutor")
private Executor executor;
```
更推荐按需要的类型构造器注入，并在存在多个执行器时使用 `@Qualifier`。无脑按类型注入并不总能解决问题，因为 `Executor`、`TaskExecutor`、`AsyncTaskExecutor` 的候选 Bean 可能不同。升级前应全局搜索 `@Qualifier("taskExecutor")`、`@Resource(name = "taskExecutor")` 和 XML 中的名称引用。

## Boot 3.x 值得核对的自动配置能力
以下能力并非全部在 3.0 首次引入，升级笔记要区分“新增”和“继续增强”：
| 能力 | 代表版本 | 迁移核对点 |
|---|---|---|
| GraphQL starter | Boot 2.7 已提供，3.x 继续支持 | 不要误写成 Boot 3.0 才新增 |
| SSL Bundles | 3.1 | WebClient、RestTemplate 及支持的客户端如何引用 Bundle |
| Docker Compose 支持 | 3.1 | 只在开发环境启用，核对服务连接配置 |
| 虚拟线程自动配置 | 3.2 | 必须运行在 Java 21+，自定义执行器可能覆盖默认行为 |
| 结构化日志 | 3.4 | 核对 formatter、控制台与文件输出配置 |
| Actuator / Micrometer | 3.x 持续增强 | Observation、Tracing、指标名称和依赖版本变化 |

## 面试易错点
1. `@ConfigurationProperties` 的 record 写法简洁，但仍需注册为配置属性 Bean；`@EnableConfigurationProperties` 与 `@ConfigurationPropertiesScan` 是两种注册方式，不存在所有项目都必须选扫描的硬性结论。
2. Bootstrap 默认行为变化属于 Spring Cloud 的演进，不能简单归到 Boot 3.4。是否添加 `spring-cloud-starter-bootstrap` 要看旧架构，而不是使用配置中心就必须添加。
3. TaskExecutor 名称调整是 Boot 3.5 升级时的具体检查项；旧 Bean 名称、注入类型和自定义执行器要一起检查。
4. 自动配置不是越多越好。 starters 只是依赖与默认配置入口，最终 Bean 是否创建还受条件注解、配置项和 classpath 影响。
5. 属性校验应尽量在启动期完成，同时给配置项补全 metadata，让 IDE 能提示类型、默认值和说明。', 'Spring Boot 3.5 发布公告、Spring Boot Configuration Properties 文档、Spring Cloud Bootstrap 变更、阿里云 Boot 3 迁移实战'),

(1557, 'Actuator 增强与 Micrometer 可观测体系', '## Spring Boot 3.x 可观测性三件套
Spring Boot 3.x 以 **Micrometer** 为统一观测门面，通过 Observation API 为一次操作同时提供指标和追踪信号；日志仍由 SLF4J 与具体日志框架负责，并可通过 MDC 关联 Trace。
| 维度 | 核心 API / 组件 | 常见协议或采集方式 | 后端示例 |
|---|---|---|---|
| **指标 Metrics** | MeterRegistry、Counter、Gauge、Timer、DistributionSummary | Prometheus pull 或其他 registry | Prometheus + Grafana |
| **追踪 Tracing** | Observation、Tracer、Span | OpenTelemetry、Zipkin 等，取决于 bridge 与 exporter | Tempo、Jaeger、Zipkin |
| **日志 Logging** | SLF4J、Logback / Log4j2、MDC | 控制台、文件、日志采集器 | ELK、Loki 等 |

Micrometer Observation 并不等于单独替换所有 API：既可用 `@Observed`、`ObservationRegistry` 统一埋点，也可直接使用 MeterRegistry 和 Tracer 做更细粒度控制。

## Actuator 端点：启用不等于暴露
一个端点要对外可用，通常需要同时满足端点已启用、已通过 Web 或 JMX 暴露、所需依赖在 classpath 中。Boot 3.x 默认通过 HTTP 暴露的端点很克制，`/health` 是主要默认项；`/info`、`/metrics` 等要按需暴露，`/prometheus` 还需要 Prometheus registry 依赖。
| Endpoint | 用途 | 生产注意事项 |
|---|---|---|
| `/health` | 健康状态与探针 | 详情可能泄露依赖信息，按授权显示 |
| `/info` | 应用与构建信息 | 暴露后仍需通过 `management.info` 等提供内容 |
| `/metrics` | 查询指标名称与测量值 | 与 Prometheus 抓取端点用途不同 |
| `/prometheus` | Prometheus scrape 格式 | 需要 `micrometer-registry-prometheus` |
| `/beans`、`/mappings` | 查看 Bean 和路由 | 容易暴露内部结构，通常只在受控排障环境开放 |
| `/heapdump`、`/threaddump` | 诊断转储 | 包含敏感运行信息且可能消耗资源，严格保护 |

### 按需开启端点与探针
```yaml
management:
  endpoints:
    web:
      exposure:
        include: health,info,metrics,prometheus
  endpoint:
    health:
      show-details: when_authorized
      probes:
        enabled: true  # 提供 liveness / readiness 健康组
  metrics:
    tags:
      application: ${spring.application.name}
      env: ${ENV:local}
  tracing:
    sampling:
      probability: 0.1  # 示例采样率，按流量和排障需求调整
```
不要在生产图省事配置 `include: "*"` 或 `show-details: always`。敏感端点应结合认证授权、独立管理端口和网络策略保护；开启探针后还要把 Kubernetes liveness、readiness 分别指向正确健康组。

## Prometheus 与 Tracing 依赖
```xml
<dependency>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-starter-actuator</artifactId>
</dependency>
<dependency>
    <groupId>io.micrometer</groupId>
    <artifactId>micrometer-registry-prometheus</artifactId>
</dependency>
```
启动并暴露端点后，可访问 `http://localhost:8080/actuator/prometheus` 验证抓取数据。若需要链路追踪，还要选择 Micrometer Tracing bridge 和对应 exporter，例如 OpenTelemetry 组合，并配置上报地址；只添加 Actuator 不会自动生成完整调用链。

### 常见指标与 PromQL
Micrometer 使用点分名称，Prometheus registry 会按命名规范转换并添加适当后缀，查询前应以实际 scrape 输出为准。
| Micrometer 指标 | 说明 | Prometheus 查询示例 |
|---|---|---|
| `http.server.requests` | HTTP 请求数量与耗时 | `rate(http_server_requests_seconds_count[5m])` |
| HTTP 5xx | 按状态码计算错误速率 | `rate(http_server_requests_seconds_count{status=~"5.."}[5m])` |
| `jvm.memory.used` | JVM 内存使用 | `jvm_memory_used_bytes{area="heap"}` |
| `jvm.gc.pause` | GC 停顿 | `rate(jvm_gc_pause_seconds_sum[5m])` |
| Kafka listener 指标 | 消费处理情况 | 名称随 Spring Kafka / Micrometer 版本核对 |
| HikariCP 指标 | 连接池活跃、空闲、等待 | `hikaricp_connections_active` |

## Micrometer 自定义指标
```java
@Service
public class OrderService {
    private final Counter orderCreatedCounter;
    private final Timer orderProcessingTimer;

    public OrderService(MeterRegistry registry) {
        this.orderCreatedCounter = Counter.builder("orders.created")
            .description("订单创建计数")
            .tag("region", "hangzhou")
            .register(registry);
        this.orderProcessingTimer = Timer.builder("orders.processing")
            .description("订单处理耗时")
            .publishPercentileHistogram()
            .register(registry);
    }

    public Order createOrder(CreateOrderRequest req) {
        return orderProcessingTimer.record(() -> {
            Order order = doCreateOrder(req);
            orderCreatedCounter.increment();
            return order;
        });
    }
}
```
直方图、百分位数和发布到 Prometheus 后的 bucket 会带来额外时间序列，应按 SLO 设计，而不是所有 Timer 都无差别开启。对业务方法需要统一观测时，可考虑 `@Observed` 并配置相应切面，避免每个方法重复手写 Counter 与 Timer。

## 面试易错点
1. Micrometer 是指标和观测门面，类似“指标领域的 SLF4J”；真正的 Prometheus、OTLP 等后端仍由 registry、bridge、exporter 负责。
2. `management.endpoints.web.exposure.include=*` 会暴露所有已启用端点，但不等于绕过安全控制；生产应最小化暴露，而不是先全开再依赖隐蔽地址。
3. Boot 3 的 Tracing 通过 Micrometer Tracing 统一，旧 Spring Cloud Sleuth 项目不能原样照搬。迁移要检查 baggage、MDC 字段、采样和上报协议。
4. Metrics 的 tag 是聚合维度，但 **tag 值不能无界**。userId、orderId、完整 URL、traceId 会造成高基数，拖垮 Prometheus；URI 应使用模板，单请求关联交给 Trace 与日志。
5. 指标正常不代表链路完整，日志有 traceId 也不代表 Span 已上报。上线验收要分别检查 scrape、Trace 后端和日志平台，并覆盖异步与消息消费场景。', 'Spring Boot 3 Actuator 文档、Micrometer 官方文档、Prometheus + Grafana 最佳实践、阿里云 Micrometer 接入指南'),

(1558, 'Spring Boot 3.4 / 3.5 最新变化速查', '## 阅读说明
这里的“最新”指 Spring Boot 3.4（2024.11）和 3.5（2025.05）发布时的变化，不代表它们在任何后续时间点仍是受支持版本。升级时应以当前官方支持列表、发布说明和 Spring Initializr 可选版本为准；Boot 的版本号本身不等于 Java 式 LTS 承诺。

## Spring Boot 3.4：重点变化
| 变化 | 影响 | 迁移注意 |
|---|---|---|
| **结构化日志内置支持** | 控制台和文件可分别配置结构化格式 | 核对 Logback / Log4j2、ECS / GELF / Logstash 及自定义 encoder 的兼容性 |
| **Spring Framework 6.2 基线** | 获得 Framework 6.2 的 API 与行为更新 | 不是 Framework 6.1 的机械替换，要检查弃用项与完整回归测试 |
| **Spring Security 6.4 基线** | 安全配置和授权组件随依赖管理升级 | 不要误写成 Security 6.2；自定义 DSL、OAuth2 配置需按 6.4 文档核对 |
| **开发期服务连接增强** | Docker Compose、Testcontainers 等开发体验继续完善 | 支持范围按组件核对，生产连接仍由正式环境配置管理 |
| **可观测性与 HTTP 客户端持续增强** | Micrometer、RestClient / RestTemplate 相关集成更新 | 以实际 3.4.x 发布说明为准，检查超时、SSL、拦截器和指标行为 |

### Spring AI 与 Boot 3.4 的关系
Spring AI 是独立演进的项目，通过 **Spring AI BOM 和模型 starter** 提供自动配置，不是 Boot 3.4 把所有 Spring AI starter 内置进核心发行包。
```xml
<dependencyManagement>
    <dependencies>
        <dependency>
            <groupId>org.springframework.ai</groupId>
            <artifactId>spring-ai-bom</artifactId>
            <version>${spring-ai.version}</version>
            <type>pom</type>
            <scope>import</scope>
        </dependency>
    </dependencies>
</dependencyManagement>

<dependency>
    <groupId>org.springframework.ai</groupId>
    <artifactId>spring-ai-starter-model-openai</artifactId>
</dependency>
```
实际 artifact 名称、API 和 Boot 兼容范围随 Spring AI 版本变化，必须查对应参考文档。密钥通过环境变量或密钥管理服务提供，不能写进 SQL、仓库或日志。

### 两个容易张冠李戴的主题
- `@StreamListener` 属于 **Spring Cloud Stream** 的旧编程模型，不是 Kafka Streams API，也不是 Boot 3.4 单独废弃的注解。迁移到 `Consumer`、`Function`、`Supplier` 函数模型时要同步核对 Spring Cloud 版本。
- Spring Cloud Bootstrap 从 Spring Cloud 2021.x 起已不再默认启用，不能记成 Boot 3.4 新变更；CDS 支持在 Boot 3.3 已成为重要启动优化主题，也不能简单归为 3.4 首次加入。

## Spring Boot 3.5：重点变化
| 变化 | 影响 | 迁移注意 |
|---|---|---|
| **结构化日志继续增强** | formatter 与日志框架集成更完善 | `log.atInfo().addKeyValue(...).log()` 属于 SLF4J 2，不是 Boot 3.5 新建的统一日志 API |
| **TaskExecutor 旧别名移除** | 保留 `applicationTaskExecutor` | 全局搜索 `taskExecutor` 的名称注入，检查自定义执行器和 `@Async` 行为 |
| **Service Connection SSL 能力增强** | 部分开发期服务连接可更方便地使用 SSL | 支持范围因服务类型而异，不等于所有客户端自动获得同一套 SSL 配置 |
| **依赖基线继续升级** | Framework、Security、Data 等版本随 Boot 管理升级 | 检查依赖收敛、弃用 API、序列化与第三方 starter 兼容性 |
| **可观测性持续更新** | Micrometer 与 Actuator 集成继续演进 | 不要笼统声称自动新增所有中间件指标，以实际 classpath 和指标输出为准 |

### 不是 3.5 才出现的能力
- `SPRING_APPLICATION_JSON` 很早就能用于传入 JSON 格式属性，不是 3.5 新增；容器中仍要限制敏感配置可见性。
- `@WebFilter` 是 Servlet 注解，配合 `@ServletComponentScan` 或显式 `FilterRegistrationBean` 使用，不是 3.5 新增的 Filter 注册机制。
- 不要把所谓通用 `@BackgroundInitializing` 当成 Boot 3.5 的标准加速开关。后台预初始化必须使用版本文档明确支持的机制，并处理 Bean 依赖、初始化失败和 readiness，不能让未就绪实例提前接流量。

## 版本主线速记
```
Boot 3.0 → Jakarta 命名空间 + Java 17 基线 + Spring AOT / Native 支持
Boot 3.1 → SSL Bundles、Docker Compose 等能力
Boot 3.2 → Java 21 虚拟线程自动配置 + RestClient 集成
Boot 3.3 → CDS 启动优化等能力
Boot 3.4 → 内置结构化日志 + Framework 6.2 / Security 6.4 基线
Boot 3.5 → 结构化日志增强 + TaskExecutor 旧别名移除 + 依赖基线更新
```
这张表用于建立迁移地图，不替代每个小版本的完整发布说明。实际项目可能跨越多个版本，变化会叠加。

## 升级执行清单
1. 先升级到当前小版本的最新补丁，备份依赖树与关键配置，再逐个阅读目标版本发布说明。
2. 使用 Java 21 等受支持运行时，统一升级 Spring Cloud、Spring AI 和第三方 starter，避免 BOM 相互覆盖。
3. 搜索 `taskExecutor` 名称引用、旧日志 encoder、自定义安全配置、Actuator 暴露项和已弃用 API。
4. 至少覆盖启动、登录授权、数据库事务、HTTP 客户端超时、异步任务、指标与链路追踪测试；Native Image 项目还要直接测试原生二进制。
5. 灰度发布后对比启动时间、CPU、内存、错误率和 P99 延迟。升级成功不等于只编译通过，行为回归同样重要。

## 面试易错点
1. Spring AI 与 Spring Boot 是不同项目，使用 Spring AI BOM 不等于 AI 能力被 Boot 核心内置。回答版本问题要把项目边界说清楚。
2. TaskExecutor 别名移除是 Boot 3.5 的具体迁移点，但直接按类型注入也可能遇到多候选 Bean，必须理解执行器配置。
3. 结构化日志配置、SLF4J 流式 API、Logback / Log4j2 formatter 是三个层次，不能全部命名为 Boot 3.5 新 API。
4. CDS、AOT、Native Image、虚拟线程解决不同问题：类数据共享优化启动，AOT 做构建期预处理，Native Image 生成本地二进制，虚拟线程优化高并发阻塞任务模型。
5. 版本升级答案不要堆砌未经核对的新名词。能指出变更来源、兼容矩阵、迁移步骤和验证方法，比背一张“最新特性表”更可靠。', 'Spring Boot 3.4/3.5 发布博客、Spring Boot 官方迁移指南、Spring AI 参考文档、Spring Cloud Stream 参考文档');
