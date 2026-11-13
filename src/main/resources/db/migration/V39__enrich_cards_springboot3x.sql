-- V39: Spring Boot 3.x 领域 7 张知识卡正文加厚（knowledge_point_id 1552-1558）
-- 背景：V19-V31 已执行且不可修改，这里用 UPDATE 覆盖 knowledge_card.content，把 2700-4300 字符的简略卡片扩写至 5000-6500 字符
-- 约定：content 是 MySQL 单引号字符串；正文中的英文单引号写成两个单引号，反斜杠写成两个反斜杠
-- 影响：每张卡 version 自增 1，不新增知识点、不修改其他表

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：Spring Boot 的 starter 依赖与自动配置、Servlet 容器基础、Maven 依赖仲裁、Java 8 与 Java 17 的语言差异。

**概念地图**

```
Spring Boot 3.x 迁移地图
├── 运行时：Java 17 最低，21 / 25 推荐
├── 命名空间：javax.servlet / validation / persistence → jakarta
├── 框架：Framework 6.x、Security 6.x、Hibernate 6.x
├── 构建期：Spring AOT、GraalVM Native Image
└── 配置：AutoConfiguration.imports、spring.config.import
```

学完能做什么：为存量 2.7 项目列出可执行升级清单，区分编译期报错与运行期行为变化，并准备验证与回滚方案。

## 一句话理解

生活化类比：整座城市统一换门牌号和道路名，房子没拆、家具没搬，但所有快递单和导航地址都得重写，错一处就找不到门。

技术定义：Spring Boot 3.x 是跨大版本升级：JDK 基线 17、命名空间迁到 Jakarta、内核换成 Framework 6，并加入 AOT/Native 与 Micrometer 可观测。多数改造是机械替换，少数是语义变化。

## 为什么需要它

Java EE 在 2017 年移交 Eclipse 基金会并更名 Jakarta EE，Oracle 不允许后续版本继续用 javax 命名空间；Spring Boot 2.7 是最后一个 2.x，开源支持已于 2023 年 11 月结束。

不升级就用不上 Java 21 虚拟线程与 Security 6 授权模型、拿不到 JDK 补丁、新版 Spring Cloud 也不支持。但升级不只是改版本号：javax 与 jakarta 是两套包，混用会抛 NoClassDefFoundError。

## 核心概念逐个讲

**1. Java 17 基线**

是什么：编译与运行都要求 JDK 17 及以上，Framework 6 内部大量使用 record、sealed 类型和模式匹配。

生活例子：新修的高铁只跑标准轨距，旧车厢得先换转向架。

代码里：`<java.version>17</java.version>` 即可编译；生产建议用 21 或 25，才能启用虚拟线程等能力。

**2. javax 到 jakarta 的包迁移**

是什么：包名变了，类名与语义基本不变，`javax.servlet.http.HttpServletRequest` 变成 `jakarta.servlet...HttpServletRequest`。

生活例子：小区改了门牌号，住户没变，但按旧地址寄的快递送不到。

代码里：`import jakarta.validation.constraints.NotBlank;`；依赖的第三方库也必须迁到 jakarta，否则运行期认不出来。

**3. 自动配置装载位置变更**

是什么：自动配置类不再写进 `META-INF/spring.factories`，改为 `META-INF/spring/org.springframework.boot.autoconfigure.AutoConfiguration.imports`，每行一个类名。

生活例子：公告栏从一楼搬到二楼，仍贴在一楼的通知没人看。

代码里：starter 若只留 spring.factories，升级后自动配置静默失效，启动不报错但 Bean 为 null。

**4. Spring Framework 6 与 Spring Security 6**

是什么：Boot 3.x 对应 Framework 6.x，Security 6 删除 `WebSecurityConfigurerAdapter`，改用 `SecurityFilterChain` Bean。

生活例子：门禁换代，旧遥控器全部作废。

代码里：`http.authorizeHttpRequests(a -> a.anyRequest().authenticated())`，旧写法 `authorizeRequests().antMatchers(...)` 已移除。

**5. AOT 与 Native Image**

是什么：AOT 在构建期完成 Bean 定义生成与条件评估；Native Image 更进一步，把可达字节码编译成本地可执行文件。

生活例子：餐厅把备菜挪到开门前，客人点单直接下锅。

代码里：`mvn -Pnative native:compile` 产物是 `target/demo`，启动通常在百毫秒级。

## 它是怎么工作的

1. 构建工具读取父 POM，把 Framework、Security、Tomcat、Jackson 版本收敛到 Boot 的 BOM。
2. 编译器检查 import，仍有 javax.servlet 且 classpath 无对应 jar 时立刻失败。
3. 启动时 `AutoConfigurationImportSelector` 读取 imports 文件，按条件注解决定装配哪些 Bean。
4. 条件不满足则整段跳过，表现为 Bean 缺失而不是启动失败。
5. 走 native 构建时，AOT 先生成 Bean 定义与 Hints，再交给 native-image 编译。
6. 运行期由 Micrometer 采集指标与 Trace，输出到 Prometheus 与 OTLP。

```
pom.xml + 源码
  ▼
依赖收敛（Boot BOM）
  ▼
javac 编译（javax 在此报错）
  ▼
打包 jar / AOT / native 编译
  ▼
启动：读取 AutoConfiguration.imports
  ▼
条件装配 → Bean 容器 → Security 链
```

## 完整示例一：最小可运行

```java
@SpringBootApplication
public class DemoApplication {
    public static void main(String[] args) {
        SpringApplication.run(DemoApplication.class, args);
    }
}

@RestController
class HelloController {
    @GetMapping("/hello")
    String hello(@RequestParam(defaultValue = "world") String name) {
        return "hello " + name;
    }
}
```

运行结果：

```
mvn spring-boot:run
curl http://localhost:8080/hello?name=boot
→ hello boot
```

逐段解释：`java.version` 决定编译目标，写 17 能跑但没有虚拟线程；`@SpringBootApplication` 触发自动配置扫描，内嵌 Tomcat 在 8080 启动，全程无需 XML。

## 完整示例二：真实项目场景

```java
@AutoConfiguration
@ConditionalOnClass(DemoClient.class)
@ConditionalOnProperty(prefix = "demo", name = "enabled", havingValue = "true")
@EnableConfigurationProperties(DemoProperties.class)
public class DemoAutoConfiguration {

    @Bean
    @ConditionalOnMissingBean
    DemoClient demoClient(DemoProperties properties) {
        return new DemoClient(properties.getEndpoint(), properties.getTimeout());
    }
}
```

```
src/main/resources/META-INF/spring/
  org.springframework.boot.autoconfigure.AutoConfiguration.imports
      com.example.autoconfig.DemoAutoConfiguration
```

与示例一的区别：示例一是应用自身，示例二是可复用 starter。真实项目最易漏的正是 resources 下那个 imports 文件，类写对了没登记等于没写；`@ConditionalOnMissingBean` 则允许业务方覆盖默认实现。

## 版本演进与差异对比

| 版本 | 发布时间 | 最低 Java | 关键变化 |
|---|---|---|---|
| 3.0 | 2022.11 | Java 17 | Jakarta 命名空间、AOT、Native |
| 3.1 | 2023.05 | Java 17 | Jakarta EE 10、SSL Bundles |
| 3.2 | 2023.11 | Java 17 | Java 21、虚拟线程、RestClient |
| 3.4 | 2024.11 | Java 17 | 结构化日志、MockBean 弃用 |
| 3.5 | 2025.05 | Java 17 | TaskExecutor 别名移除、可观测增强 |

旧写法（Boot 2.x）：

```java
import javax.servlet.http.HttpServletRequest;
import javax.validation.constraints.NotBlank;

@Configuration
public class OldConfig extends WebSecurityConfigurerAdapter {
    @Override
    protected void configure(HttpSecurity http) throws Exception {
        http.authorizeRequests().antMatchers("/api/**").authenticated();
    }
}
```

新写法（Boot 3.x）：

```java
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.constraints.NotBlank;

@Bean
SecurityFilterChain chain(HttpSecurity http) throws Exception {
    http.authorizeHttpRequests(a -> a.requestMatchers("/api/**").authenticated());
    return http.build();
}
```

本质差异：包名换了命名空间，安全配置从继承重写改为注册 Bean，可多条链并存并按 `@Order` 匹配。

## 常见误区与自测

**误区一：升级只是把版本号从 2.7 改成 3.5。**

错误理解：`<version>` 一改就能跑。

为什么错：javax 包、Security DSL、自动配置装载位置都会报错。

正确理解：版本号、包名、框架 API、配置四类改动一起做。

```java
import javax.persistence.Entity;   // 错误
import jakarta.persistence.Entity; // 正确
```

**误区二：编译通过就说明迁移完成。**

错误理解：mvn compile 成功即可上线。

为什么错：自动配置可能被条件跳过，只在运行期暴露空指针。

正确理解：查 `/actuator/conditions` 并做集成测试，确认 Bean 真的创建。

**误区三：Jakarta 迁移只需改自己的代码。**

错误理解：import 全换成 jakarta 就结束。

为什么错：第三方库若仍是 javax 版，类型对不上。

正确理解：升级依赖并用 `dependency:tree` 排查残留。

**误区四：Spring Cloud 版本可以随便选。**

错误理解：也是 3.x 就能搭配。

为什么错：Boot 与 Cloud 有严格兼容矩阵。

正确理解：先定 Boot 版本，再查兼容表选 Cloud。

## 自测/面试问题及简答

**Q1：为什么 Boot 3 必须迁到 jakarta 命名空间？**
A：Java EE 移交 Eclipse 基金会后更名 Jakarta EE，Oracle 保留 javax 商标，新规范只能用 jakarta。

**Q2：Boot 3.0 与 3.1 的 Jakarta EE 版本差别？**
A：3.0 是 Jakarta EE 9（Servlet 5.0），3.1 升到 EE 10（Servlet 6.0）。

**Q3：spring.factories 还能加载自动配置吗？**
A：不能，Boot 3 只读 AutoConfiguration.imports。

**Q4：升级后某些 Bean 为什么为 null？**
A：条件不满足导致自动配置被跳过，常见原因是缺 jakarta 版依赖。

**Q5：WebSecurityConfigurerAdapter 为什么被删除？**
A：继承式配置只能有一份，改为 Bean 注册后可多条链、可测试。

**Q6：AOT 和 Native Image 是一回事吗？**
A：不是。AOT 是构建期预处理，Native 才生成平台二进制。

**Q7：Micrometer Tracing 与 Sleuth 的关系？**
A：Sleuth 停止演进，Micrometer Tracing 接替，底层可接 OTel。

**Q8：如何快速定位 javax 残留？**
A：全仓搜索 `javax.`，再用 `dependency:tree` 查依赖库。

**Q9：Boot 2.7 在迁移中起什么作用？**
A：它兼容新旧自动配置格式，适合作为中间站先完成 Java 17 与依赖清理。

**Q10：升级到 3.5 后 taskExecutor 注入失败怎么办？**
A：改用 `applicationTaskExecutor`，或按类型加 `@Qualifier`。', version = version + 1 WHERE knowledge_point_id = 1552;

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：JVM 类加载与 JIT、反射与动态代理、Spring 容器启动流程、Maven profile 与插件执行阶段。

**概念地图**

```
Native Image 知识树
├── 构建期
│   ├── Spring AOT（process-aot）
│   │   ├── 生成 Bean 定义
│   │   ├── 条件评估
│   │   └── 生成 Runtime Hints
│   └── GraalVM native-image
│       ├── 封闭世界静态分析
│       └── 可达性分析
├── 运行期
│   ├── 本地可执行文件（ELF / Mach-O / PE）
│   ├── Serial GC 或 G1
│   └── 无 JIT、无动态类加载
├── 提示机制
│   ├── @RegisterReflectionForBinding
│   ├── RuntimeHintsRegistrar
│   └── reachability-metadata.json
└── 产物
    ├── 原生二进制
    └── Buildpacks 容器镜像
```

学完能做什么：独立把 Spring Boot Web 应用编译成原生可执行文件，能写出正确的 Runtime Hints，并解释启动快但吞吐不一定高的原因。

## 一句话理解

生活化类比：把现场现做的餐厅改成中央厨房预制，开门即出餐、后厨占地小，但菜单一改就得重新备货，临时加菜基本不可能。

技术定义：GraalVM Native Image 在构建期做封闭世界静态分析，把可达的字节码提前编译成平台本地可执行文件，运行时不再需要 JVM 与 JIT 编译器。

## 为什么需要它

JVM 应用启动要经历 JVM 初始化、类加载、Bean 创建、JIT 预热，冷启动常见是秒级；在 Serverless、Knative、快速弹性扩容场景里，这段时间直接体现为请求排队和成本。

不这样做会怎样：函数计算按毫秒计费，启动 3 秒意味着大量冷启动费用；K8s 扩容时新 Pod 要几十秒才就绪，流量高峰已经过去。Native Image 把启动压到百毫秒级、初始内存显著下降，代价是构建慢、动态能力受限。

## 核心概念逐个讲

**1. 封闭世界假设**

是什么：编译器要求所有运行时代码在构建期已知，不能运行时下载并加载新类。

生活例子：拍电影前剧本必须定稿，不能开拍后临时加一个没排练过的角色。

代码里：`Class.forName(className)` 中 className 来自数据库时，native 运行时大概率抛 ClassNotFoundException。

**2. Spring AOT**

是什么：`spring-boot-maven-plugin` 的 `process-aot` 目标在打包阶段运行应用上下文，生成更直接的 Bean 定义、代理类和 Runtime Hints 源码。

生活例子：把婚礼流程提前彩排一遍，当天照着流程单走。

代码里：`mvn -Pnative native:compile` 会先执行 process-aot，产物在 `target/spring-aot/main`。

**3. Runtime Hints**

是什么：告诉编译器「这个类会被反射调用」「这个资源要打进镜像」「这个接口要生成 JDK 代理」。

生活例子：给海关一份清单，写明哪些物品需要特殊申报。

代码里：`hints.reflection().registerType(Order.class, MemberCategory.INVOKE_DECLARED_METHODS);`。

**4. native profile 与构建插件**

是什么：Spring Initializr 生成的 native profile 同时配置 `native-maven-plugin` 和带 process-aot 执行的 boot 插件。

生活例子：换一条专用生产线，开关就是一个 profile。

代码里：`mvn -Pnative spring-boot:build-image` 会产出内含原生二进制的容器镜像。

**5. 运行期差异**

是什么：没有 JIT，代码在构建期就编译成机器码；GC 默认 Serial，可用参数切换 G1。

生活例子：预制菜没有现炒的锅气，但出餐稳定。

代码里：`-XX:+UseG1GC` 可在支持的发行版上启用 G1，需实测。

## 它是怎么工作的

1. 正常编译 Java 源码，得到 class 文件。
2. `process-aot` 在构建期启动应用上下文，评估自动配置条件并生成 Bean 定义源码。
3. 同时生成 Runtime Hints，包含反射、资源、代理、序列化元数据。
4. GraalVM 执行可达性分析，从入口方法出发标记所有可达类与方法。
5. 对不可达代码直接丢弃，生成镜像堆并静态初始化允许提前初始化的类。
6. native-image 输出平台相关的可执行文件。
7. 运行时直接映射镜像堆启动，不加载 JVM，不进行 JIT 编译。

```
源码 → class
  ▼
process-aot：上下文 + 条件 + Hints
  ▼
native-image：可达性分析
  ▼
不可达代码剔除 + 静态初始化
  ▼
本地可执行文件
  ▼
启动：映射镜像堆 → 直接运行
```

## 完整示例一：最小可运行

```bash
# 1. 用 GraalVM JDK 21 或 25（含 native-image）
java -version
native-image --version

# 2. 生成带 native profile 的项目，或手动添加 native-maven-plugin
mvn -Pnative native:compile

# 3. 运行产物
./target/demo
```

```xml
<plugin>
    <groupId>org.graalvm.buildtools</groupId>
    <artifactId>native-maven-plugin</artifactId>
</plugin>
<plugin>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-maven-plugin</artifactId>
    <executions>
        <execution>
            <id>process-aot</id>
            <goals><goal>process-aot</goal></goals>
        </execution>
    </executions>
</plugin>
```

运行结果：

```
Started DemoApplication in 0.084 seconds
```

逐段解释：native profile 的关键是 process-aot 必须先于 native-image 执行，否则镜像里没有生成的 Bean 定义；产物不是 jar，不能再用 `java -jar` 启动；首次构建往往需要几分钟并占用大量内存。

## 完整示例二：真实项目场景

```java
@Configuration
@ImportRuntimeHints(OrderHints.class)
public class NativeConfig {
}

class OrderHints implements RuntimeHintsRegistrar {
    @Override
    public void registerHints(RuntimeHints hints, ClassLoader classLoader) {
        hints.reflection().registerType(OrderRequest.class,
                MemberCategory.INVOKE_DECLARED_CONSTRUCTORS,
                MemberCategory.INVOKE_DECLARED_METHODS);
        hints.resources().registerPattern("mapper/*.xml");
        hints.proxies().registerJdkProxy(OrderApi.class);
    }
}
```

```bash
# CI 中一定要跑原生测试，而不是只跑 JVM 测试
mvn -PnativeTest test
```

与示例一的区别：示例一假设框架能自动推断所有动态访问；真实项目里 MyBatis 的 Mapper XML、自定义序列化器、动态代理都需要显式提示。`@RegisterReflectionForBinding` 适合 DTO 绑定，`RuntimeHintsRegistrar` 适合集中管理，而整包开放成员会显著增大二进制并削弱静态分析收益。

## 版本演进与差异对比

| 版本 | 发布时间 | 最低 Java | 关键变化 |
|---|---|---|---|
| Boot 3.0 | 2022.11 | Java 17 | 首次正式支持 Native Image 与 AOT |
| Boot 3.1 | 2023.05 | Java 17 | 更多自动配置的 hints 补齐 |
| Boot 3.2 | 2023.11 | Java 17 | 支持虚拟线程与 GraalVM 新版本 |
| Boot 3.3 | 2024.05 | Java 17 | CDS 与 native 构建体验改进 |
| Boot 3.4 | 2024.11 | Java 17 | 结构化日志等能力在 native 下可用 |
| Boot 3.5 | 2025.05 | Java 17 | 支持更新的 GraalVM 与 JDK 25 |

旧写法（JVM 运行）：

```bash
mvn package
java -jar target/demo.jar
```

新写法（Native）：

```bash
mvn -Pnative native:compile
./target/demo
```

本质差异：JVM 版本在运行期解释与编译字节码，能动态加载类；Native 在构建期就锁定全部可达代码，因此启动快、内存低，但灵活性和构建速度都让步。

## 常见误区与自测

**误区一：Native 一定比 JVM 快。**

错误理解：编译成机器码所以全面更快。

为什么错：没有 JIT 的长期画像优化，峰值吞吐可能更低。

正确理解：优势在冷启动与初始内存，稳态吞吐必须用同一负载压测对比。

**误区二：AOT 就等于 Native。**

错误理解：加了 process-aot 就会生成二进制。

为什么错：AOT 只是构建期预处理，产物仍可由 JVM 运行。

正确理解：AOT 是前置步骤，native-image 才生成可执行文件。

**误区三：加上 Runtime Hints 就万事大吉。**

错误理解：提示写全了就不会再报错。

为什么错：路径、泛型签名、序列化配置写错同样会失败。

正确理解：必须直接运行原生产物做集成测试，而不是只测 JVM。

**误区四：运行期还能热更新配置和类。**

错误理解：和 Spring Boot DevTools 一样支持热部署。

为什么错：原生镜像的类与字节码在构建期已固定。

正确理解：开发用 JVM，发布用不可变镜像加滚动升级。

## 自测/面试问题及简答

**Q1：Native Image 的封闭世界假设是什么意思？**
A：编译器要求所有运行时代码在构建期可达，运行期不能新增未分析的类。

**Q2：process-aot 做了什么？**
A：提前运行应用上下文，生成 Bean 定义、代理类和 Runtime Hints 源码。

**Q3：为什么反射需要额外提示？**
A：反射目标常来自字符串，静态分析无法推导，必须显式登记。

**Q4：三种常见 Hints 分别是什么？**
A：反射、资源、代理，另有序列化和 JNI 等扩展类型。

**Q5：Native 启动为什么快？**
A：无需 JVM 初始化、类加载与 JIT 预热，直接映射镜像堆执行机器码。

**Q6：Native 的 GC 和 JVM 一样吗？**
A：默认 Serial GC，部分发行版可用 G1，行为与调优参数都不同。

**Q7：构建为什么慢？**
A：要执行完整可达性分析和全量静态编译，CPU 与内存开销远高于打 jar。

**Q8：哪些能力在 Native 下明确受限？**
A：运行时类加载、JVM Agent、热部署、部分字节码增强。

**Q9：如何验证 Native 产物正确？**
A：运行 `mvn -PnativeTest test` 并做端到端接口测试。

**Q10：什么场景值得上 Native？**
A：Serverless、短生命周期任务、需要快速扩容的容器服务。', version = version + 1 WHERE knowledge_point_id = 1553;

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：线程与线程池、操作系统线程调度、Tomcat 请求处理模型、阻塞 IO 与上下文切换。

**概念地图**

```
虚拟线程知识树
├── 基础
│   ├── 平台线程：1:1 映射 OS 线程
│   ├── 虚拟线程：M:N 映射载体线程
│   └── 载体线程：由 ForkJoinPool 调度
├── API
│   ├── Thread.ofVirtual()
│   ├── Thread.startVirtualThread()
│   └── Executors.newVirtualThreadPerTaskExecutor()
├── Spring Boot
│   ├── spring.threads.virtual.enabled=true
│   ├── Tomcat VirtualThreadExecutor
│   └── @Async / @Scheduled 执行器
├── 风险
│   ├── Pinning：载体线程被钉住
│   ├── ThreadLocal 内存占用
│   └── 下游连接池瓶颈
└── 适用场景
    ├── 阻塞 IO 高并发
    └── 不适合 CPU 密集
```

学完能做什么：判断一个服务是否值得开启虚拟线程，并给 Tomcat、异步执行器和数据库连接池配出合理参数。

## 一句话理解

生活化类比：餐厅只有 4 个服务员（载体线程），客人点完菜就去看手机（阻塞挂起），服务员立刻招呼下一桌，而不是站着等厨房。

技术定义：JVM 在用户态调度的轻量线程，阻塞时自动卸载载体线程，唤醒后重新挂载，让少量平台线程支撑大量并发任务。

## 为什么需要它

每个请求占一个平台线程，默认栈约 1MB，一万并发就是可观的虚拟地址空间与内核调度压力；线程池调大上下文切换爆炸，调小吞吐上不去。

不这样做：为了扛并发只能改用 WebFlux 或 CompletableFuture 编排，代码可读性骤降，堆栈断裂，排查问题成本极高。虚拟线程让同步阻塞代码重新变得可扩展。

## 核心概念逐个讲

**1. 平台线程与虚拟线程**

是什么：平台线程 1:1 绑定 OS 线程；虚拟线程由 JVM 调度到载体线程，比例是 M:N。

生活例子：正式员工与外包团队，活干完就释放名额。

代码里：`Thread.ofVirtual().name("vt-", 0).start(task);`。

**2. 挂载与卸载**

是什么：虚拟线程遇到可挂起的阻塞（Socket IO、sleep、LockSupport.park）时，把栈帧搬到堆上并让出载体线程。

生活例子：取号后去逛街，叫号再回来。

代码里：JDK 21 的 `synchronized` 会钉住载体线程，JDK 24 的 JEP 491 已解决该问题。

**3. 三种创建方式**

是什么：`Thread.ofVirtual()`、`Thread.startVirtualThread()`、`Executors.newVirtualThreadPerTaskExecutor()`。

生活例子：临时工不需要固定工位。

代码里：虚拟线程不该池化，创建成本极低，用完即弃。

**4. Spring Boot 开关**

是什么：`spring.threads.virtual.enabled=true`，要求 Boot 3.2+ 且运行在 Java 21+。

生活例子：总闸一拉，全屋灯一次性换成 LED。

代码里：Boot 自动配置 Tomcat 的 `VirtualThreadExecutor`，并把 `applicationTaskExecutor` 换成虚拟线程执行器。

**5. Pinning 与资源边界**

是什么：`synchronized` 块、JNI 本地方法、类初始化期间，虚拟线程无法卸载，载体线程被占住。

生活例子：占着工位打长电话，别人没法用。

代码里：把长 IO 移出 `synchronized`，改用 `ReentrantLock`，或直接升级到 JDK 24+。

**6. 下游配比**

是什么：虚拟线程只降低线程成本，不增加数据库连接数，连接池要按数据库承载能力配置。

生活例子：停车场车位有限，来再多代客泊车也没用。

代码里：Hikari `maximum-pool-size: 20` 配合 `Semaphore` 限流。

## 它是怎么工作的

1. 请求到达，Tomcat 从虚拟线程执行器取一个虚拟线程处理。
2. 虚拟线程挂载到某个载体线程（ForkJoinPool worker）上运行。
3. 执行 JDBC 查询发生阻塞，JVM 把栈帧复制到堆，卸载并释放载体线程。
4. 载体线程转去执行其他虚拟线程。
5. IO 完成，调度器把虚拟线程重新挂载到空闲载体线程继续执行。
6. 请求结束，虚拟线程被回收，不再复用。

```
HTTP 请求
  ▼
Tomcat → 虚拟线程
  ▼
挂载到载体线程（ForkJoinPool）
  ▼
遇到阻塞 IO
  ├─ 可挂起 → 栈帧存入堆，释放载体线程
  │     ▼
  │   载体线程执行其他虚拟线程
  │     ▼
  │   IO 完成 → 重新挂载继续
  └─ synchronized / JNI → 钉住载体线程
  ▼
响应返回，虚拟线程回收
```

## 完整示例一：最小可运行

```java
public class VirtualDemo {
    public static void main(String[] args) throws Exception {
        try (var executor = Executors.newVirtualThreadPerTaskExecutor()) {
            for (int i = 0; i < 100_000; i++) {
                int id = i;
                executor.submit(() -> {
                    Thread.sleep(1000);
                    return id;
                });
            }
        }
        System.out.println("done");
    }
}
```

运行结果：

```
done        （约 1 秒，默认载体线程数等于 CPU 核数）
```

逐段解释：try-with-resources 关闭时 `close()` 会等待全部任务结束；`sleep` 是可挂起操作，十万个虚拟线程并不等于十万个 OS 线程；若换成 `newFixedThreadPool(200)`，同样任务要 500 秒量级。

## 完整示例二：真实项目场景

```yaml
spring:
  threads:
    virtual:
      enabled: true
  datasource:
    hikari:
      maximum-pool-size: 20
      connection-timeout: 3000
```

```java
@Service
public class InventoryClient {
    private final Semaphore permits = new Semaphore(50);
    private final RestClient restClient;

    public InventoryClient(RestClient.Builder builder) {
        this.restClient = builder.baseUrl("http://inventory").build();
    }

    public String query(String sku) throws InterruptedException {
        permits.acquire();
        try {
            return restClient.get().uri("/stock/{sku}", sku)
                    .retrieve().body(String.class);
        } finally {
            permits.release();
        }
    }
}
```

与示例一的区别：示例一只验证线程模型；生产必须同时限制数据库连接、下游 QPS 和超时，否则虚拟线程会把压力原样透传给依赖服务。开启虚拟线程后，`server.tomcat.threads.max` 不再是主要限流手段，真正决定吞吐的是连接池与下游容量。

## 版本演进与差异对比

| 版本 | 发布时间 | 最低 Java | 关键变化 |
|---|---|---|---|
| Java 21 | 2023.09 | 21 | JEP 444 虚拟线程正式转正 |
| Java 22 / 23 | 2024 | 21 | 调度与诊断改进，synchronized 仍会 pin |
| Java 24 | 2025.03 | 21 | JEP 491 解决 synchronized 钉住问题 |
| Java 25 | 2025.09 | 21 | ScopedValue 转正，结构化并发仍为预览 |
| Boot 3.2 | 2023.11 | 17 | 提供 spring.threads.virtual.enabled |
| Boot 3.4 / 3.5 | 2024.11 / 2025.05 | 17 | 执行器与可观测性继续适配 |

旧写法（固定线程池）：

```java
ExecutorService pool = Executors.newFixedThreadPool(200);
for (String url : urls) {
    pool.submit(() -> crawl(url));
}
```

新写法（每个任务一个虚拟线程）：

```java
try (var executor = Executors.newVirtualThreadPerTaskExecutor()) {
    for (String url : urls) {
        executor.submit(() -> crawl(url));
    }
}
```

本质差异：旧写法用固定线程数隐式限流，任务排队；新写法不再用线程数限流，必须显式用信号量或连接池保护下游。

## 常见误区与自测

**误区一：虚拟线程比平台线程跑得快。**

错误理解：单任务延迟会更低。

为什么错：它只降低调度与内存成本，CPU 计算能力不变。

正确理解：收益在阻塞 IO 的高并发场景，CPU 密集任务没有提升。

**误区二：new Thread() 创建的是虚拟线程。**

错误理解：Java 21 之后线程都变轻了。

为什么错：默认构造器仍创建平台线程。

正确理解：用 `Thread.ofVirtual()` 或虚拟线程执行器。

```java
new Thread(task);              // 平台线程
Thread.ofVirtual().start(task);
```

**误区三：开启开关就万事大吉。**

错误理解：改了 yml 吞吐就翻倍。

为什么错：数据库连接池、下游限流、synchronized 热点都会成为新瓶颈。

正确理解：先压测定位瓶颈，再逐层调整资源。

**误区四：虚拟线程应该放进线程池复用。**

错误理解：复用能省创建开销。

为什么错：创建成本极低，池化反而引入队列与状态管理问题。

正确理解：每任务一个虚拟线程，用信号量控制并发。

## 自测/面试问题及简答

**Q1：虚拟线程和平台线程的本质区别？**
A：平台线程 1:1 绑定 OS 线程，虚拟线程由 JVM 调度到载体线程，比例 M:N。

**Q2：什么是载体线程？**
A：真正执行虚拟线程的平台线程，默认来自 ForkJoinPool。

**Q3：卸载发生在什么时候？**
A：虚拟线程执行可挂起的阻塞操作时，栈帧移入堆并释放载体线程。

**Q4：Pinning 是什么？**
A：虚拟线程无法卸载、长期占住载体线程，常见于 synchronized 与 JNI。

**Q5：JDK 24 对 Pinning 做了什么？**
A：JEP 491 让 synchronized 不再钉住载体线程。

**Q6：Spring Boot 如何开启虚拟线程？**
A：配置 `spring.threads.virtual.enabled=true`，运行在 Java 21+。

**Q7：开启后哪些组件会变化？**
A：Tomcat 请求处理、applicationTaskExecutor、@Async 与 @Scheduled 执行器。

**Q8：为什么数据库连接池不能跟着放大？**
A：连接数受数据库承载能力限制，放大只会把等待转移到数据库侧。

**Q9：虚拟线程适合 CPU 密集任务吗？**
A：不适合，没有额外 CPU，反而增加调度开销。

**Q10：如何观测虚拟线程？**
A：用 JFR 的虚拟线程事件、`Thread.getAllStackTraces` 语义变化与 Micrometer 线程指标。', version = version + 1 WHERE knowledge_point_id = 1554;

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：SLF4J 门面与 Logback 实现的关系、日志级别、MDC（Mapped Diagnostic Context）、JSON 基本结构。

**概念地图**

```
结构化日志知识树
├── 日志分层
│   ├── SLF4J：门面 API
│   ├── Logback / Log4j2：实现
│   └── Encoder：决定最终字节
├── 内置格式（Boot 3.4+）
│   ├── ecs：Elastic Common Schema
│   ├── gelf：Graylog
│   └── logstash：Logstash JSON
├── 上下文
│   ├── MDC：线程级键值
│   ├── SLF4J 2 addKeyValue
│   └── traceId / spanId
└── 落地链路
    ├── 控制台与文件分流
    ├── Filebeat / Fluent Bit 采集
    └── Elasticsearch / Loki 检索
```

学完能做什么：把一堆文本日志改成可检索的 JSON，接上 ELK，并让 traceId 贯穿一次请求的所有日志。

## 一句话理解

生活化类比：快递面单从手写一段话改成固定格子，收件人、电话、重量各占一格，分拣机不用读整段字就能处理。

技术定义：把日志事件表示为字段集合（通常是 JSON），字段名与类型稳定，采集端按 schema 建索引，而不是靠正则猜语义。

## 为什么需要它

传统日志靠字符串拼接，格式随开发习惯漂移：有人写 `userId=123`，有人写 `user:123`，正则一改就全部失效；多行堆栈还会被采集器拆成多条。

不这样做：日志量到 TB 级后，解析规则维护成本极高，排查时无法按字段聚合，只能全文搜索，慢且不准；跨服务关联 traceId 也只能靠肉眼拼接。

## 核心概念逐个讲

**1. 结构化与非结构化**

是什么：非结构化是一整段文本，结构化是键值集合，每个字段可单独索引与聚合。

生活例子：一段散文对比一张表格。

代码里：`log.info("order created id={}", id)` 输出文本；结构化后 id 是独立字段。

**2. Boot 3.4 的内置格式**

是什么：`logging.structured.format.console` 与 `.file` 可分别设为 `ecs`、`gelf`、`logstash`，底层由 Logback 的编码器实现。

生活例子：同一条数据可以导出成三种报表模板。

代码里：`logging.structured.format.console=ecs`，控制台立刻变成一行一个 JSON。

**3. MDC 上下文**

是什么：线程级键值容器，日志实现会把其中所有条目附加到每条日志。

生活例子：进门发的临时胸牌，走到哪都带着。

代码里：`MDC.putCloseable("requestId", id)`，try-with-resources 结束自动清理。

**4. SLF4J 2 流式 API**

是什么：`log.atInfo().addKeyValue("orderId", id).log()`，不经过字符串拼接就能附加结构化字段。

生活例子：在面单上多贴一张标签，而不是把信息写进备注。

代码里：这是 SLF4J 2 的能力，不是 Boot 3.5 新发明的注解。

**5. 与链路追踪集成**

是什么：引入 Micrometer Tracing 后，当前 Span 的 traceId、spanId 会写入 MDC，再由 formatter 输出到 JSON 字段。

生活例子：同一次快递的所有中转记录共用一个运单号。

代码里：ECS 格式下对应 `trace.id` 与 `span.id`。

**6. 自定义 formatter**

是什么：内置格式不满足时，可实现 `StructuredLogFormatter` 并注册为 Bean，再通过配置引用。

生活例子：公司有统一的日志规范模板。

代码里：注意自定义 `logback-spring.xml` 若覆盖 encoder，内置结构化配置可能失效。

## 它是怎么工作的

1. 业务代码调用 SLF4J 记录事件，可携带参数与 MDC。
2. Logback 接收事件，交给配置好的编码器。
3. 结构化编码器把时间、级别、logger、线程、消息、MDC 组装成字段。
4. 序列化为一行 JSON 写入 stdout 或文件。
5. 采集器（Filebeat、Fluent Bit）读取并打上容器、主机等元数据。
6. 写入 Elasticsearch 或 Loki，按字段建索引。
7. Kibana 或 Grafana 按 traceId 串联整个请求。

```
业务代码 → SLF4J
  ▼
Logback + 结构化 Encoder
  ▼
一行 JSON → stdout / 文件
  ▼
Filebeat / Fluent Bit 采集
  ▼
Elasticsearch / Loki 索引
  ▼
按 traceId、level、service 检索
```

## 完整示例一：最小可运行

```yaml
logging:
  structured:
    format:
      console: ecs
```

```java
@RestController
class OrderController {
    private static final Logger log = LoggerFactory.getLogger(OrderController.class);

    @GetMapping("/orders/{id}")
    String get(@PathVariable String id) {
        MDC.put("orderId", id);
        log.info("query order");
        MDC.remove("orderId");
        return id;
    }
}
```

运行结果：

```
{"@timestamp":"2025-06-01T14:23:45.123+08:00","log.level":"INFO",
 "message":"query order","log.logger":"com.demo.OrderController",
 "process.thread.name":"http-nio-8080-exec-1","orderId":"A1001"}
```

逐段解释：只加一行配置，控制台输出就从文本变成 JSON；`orderId` 来自 MDC，会自动成为顶级字段；不同格式字段名不同，采集端要按实际 schema 建索引。

## 完整示例二：真实项目场景

```java
@Component
public class TraceMdcFilter extends OncePerRequestFilter {
    @Override
    protected void doFilterInternal(HttpServletRequest request,
            HttpServletResponse response, FilterChain chain)
            throws ServletException, IOException {
        String requestId = Optional.ofNullable(request.getHeader("X-Request-Id"))
                .orElse(UUID.randomUUID().toString().replace("-", ""));
        try (MDC.MDCCloseable a = MDC.putCloseable("requestId", requestId);
             MDC.MDCCloseable b = MDC.putCloseable("tenantId", request.getHeader("X-Tenant"))) {
            chain.doFilter(request, response);
        }
    }
}
```

```yaml
logging:
  structured:
    format:
      console: ecs
      file: logstash
  file:
    name: logs/app.json
```

与示例一的区别：示例一只验证格式；生产要统一 requestId 与租户字段、清理 MDC 避免线程复用串号、控制台与文件用不同格式分别对接本地排查和采集管道。异步任务与消息消费不会自动继承 MDC，需要显式传递上下文。

## 版本演进与差异对比

| 版本 | 发布时间 | 最低 Java | 关键变化 |
|---|---|---|---|
| Boot 3.3 及以前 | 2024.05 | Java 17 | 需自行编写 logback JSON encoder |
| Boot 3.4 | 2024.11 | Java 17 | 内置 ecs / gelf / logstash 格式 |
| Boot 3.5 | 2025.05 | Java 17 | 结构化日志细节完善，与可观测整合 |
| SLF4J 2.0 | 2022 | Java 8 | 提供 addKeyValue 流式 API |

旧写法（手动拼 JSON）：

```java
log.info("{\\"orderId\\":\\"" + id + "\\",\\"msg\\":\\"created\\"}");
```

新写法（MDC 加结构化格式）：

```java
try (var c = MDC.putCloseable("orderId", id)) {
    log.info("order created");
}
```

本质差异：旧写法把 JSON 当字符串拼进消息，转义与字段类型全靠人保证；新写法让编码器负责序列化，业务只提供字段。

## 常见误区与自测

**误区一：结构化日志就是把消息拼成 JSON。**

错误理解：在日志字符串里手写花括号。

为什么错：引号转义、日志注入、字段类型都会出错。

正确理解：用 MDC 或 addKeyValue 提供字段，由编码器序列化。

**误区二：开了配置所有字段都会自动出现。**

错误理解：不用改业务代码就能拿到订单号。

为什么错：编码器只能输出已知字段，业务字段要靠 MDC 或参数传入。

正确理解：先约定字段规范，再在入口统一注入。

**误区三：MDC 不需要手动清理。**

错误理解：线程结束自然会清空。

为什么错：Web 容器线程会被复用，残留字段会串到下一个请求。

正确理解：用 try-with-resources 或 finally 中 remove。

**误区四：结构化之后可以随便记敏感信息。**

错误理解：JSON 便于检索，多记点没关系。

为什么错：字段被索引后泄露面更大，密码、令牌会被长期保存。

正确理解：敏感字段脱敏或禁止记录，并设置索引保留周期。

## 自测/面试问题及简答

**Q1：结构化日志解决的核心问题？**
A：让日志字段可被机器稳定解析和索引，降低采集端正则维护成本。

**Q2：Boot 3.4 支持哪些内置格式？**
A：ECS、GELF、Logstash，可分别为 console 与 file 配置。

**Q3：MDC 的底层实现？**
A：线程级 ThreadLocal 映射，日志实现读取后附加到事件。

**Q4：为什么必须清理 MDC？**
A：线程池复用会导致上下文串号，产生错误关联。

**Q5：addKeyValue 属于哪个规范？**
A：SLF4J 2 的流式 API，不是某个 Boot 小版本的私有能力。

**Q6：traceId 如何进入日志？**
A：Micrometer Tracing 把当前 Span 信息写入 MDC，再由 formatter 输出。

**Q7：JSON 日志一定更占空间吗？**
A：通常更大，但比例取决于字段数量与编码，收益在解析可靠性。

**Q8：如何避免日志泄露敏感信息？**
A：字段级脱敏、禁止记录凭据、采集端过滤器加保留策略。

**Q9：异步任务如何传递 MDC？**
A：显式包装 Runnable 复制上下文，或用框架提供的上下文传播机制。

**Q10：自定义 logback-spring.xml 有什么风险？**
A：可能覆盖 Boot 默认 encoder，使内置结构化配置不生效。', version = version + 1 WHERE knowledge_point_id = 1555;

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：Spring 的 Environment 与属性源、`@Value` 注入、条件注解、starter 的基本结构。

**概念地图**

```
配置与自动配置知识树
├── 绑定
│   ├── JavaBean：setter 绑定
│   ├── record：构造器绑定
│   └── 宽松绑定：max-size → maxSize
├── 校验
│   ├── @Validated
│   ├── jakarta.validation 约束
│   └── 嵌套对象加 @Valid
├── 注册
│   ├── @Component
│   ├── @EnableConfigurationProperties
│   └── @ConfigurationPropertiesScan
├── 元数据
│   ├── spring-boot-configuration-processor
│   └── IDE 自动补全
└── 自动配置
    ├── @AutoConfiguration
    ├── AutoConfiguration.imports
    └── 条件注解
```

学完能做什么：写出类型安全、启动即校验的配置类，并把一组自动配置正确打包成 starter。

## 一句话理解

生活化类比：把散落在代码里的点单口头交代，改成一张固定格式的订单：字段固定、单位统一，填错立刻退回。

技术定义：用前缀把外部属性绑定到一个强类型对象，绑定过程完成类型转换、宽松名称匹配和约束校验，失败在启动期暴露。

## 为什么需要它

用 `@Value("${app.cache.ttl}")` 散落注入，配置项一多就无法统一校验，拼错 key 只有运行到那行才报错，IDE 也没有提示。

不这样做：配置对象没有单一入口，单位、默认值、必填项全靠注释维护；改一个配置要全局搜索，重构时更是灾难。

## 核心概念逐个讲

**1. record 构造器绑定**

是什么：record 只有一个构造器时，Spring 通过构造器绑定，无需 setter 和无参构造。

生活例子：按订单一次性配齐，不允许事后往里塞东西。

代码里：`public record CacheProperties(long ttl, int maxSize) {}` 配合 `@ConfigurationProperties`。

**2. @Validated 与约束**

是什么：在配置类上加 `@Validated`，字段或构造器参数上的 Jakarta 约束会在绑定后立即执行。

生活例子：入库前过一遍质检，不合格直接退回。

代码里：`@Min(1) long ttl` 绑定 0 时启动失败，错误信息包含属性名。

**3. 三种注册方式**

是什么：`@Component`、`@EnableConfigurationProperties(X.class)`、`@ConfigurationPropertiesScan`。

生活例子：员工可以自己报到，也可以由主管统一登记。

代码里：同一配置类只用一种方式，重复注册会产生两个 Bean。

**4. 宽松绑定与元数据**

是什么：`max-size`、`maxSize`、`MAX_SIZE` 都能绑到同一属性；`spring-boot-configuration-processor` 生成 metadata 供 IDE 提示。

生活例子：同一地址的几种写法都能送到。

代码里：构建时加 processor 依赖，IDE 才有类型与默认值提示。

**5. @AutoConfiguration 与 imports**

是什么：Boot 3 的自动配置类用 `@AutoConfiguration` 标注，并登记在 `META-INF/spring/org.springframework.boot.autoconfigure.AutoConfiguration.imports`。

生活例子：新员工手册统一放在新文件柜，旧柜子不再查阅。

代码里：`@AutoConfiguration` 替代 `@Configuration`，`@AutoConfigureAfter` 控制顺序。

**6. 3.5 的执行器名称变化**

是什么：Boot 3.5 移除自动配置执行器的旧别名 `taskExecutor`，只保留 `applicationTaskExecutor`。

生活例子：同一个人只保留一个工号，旧工号作废。

代码里：`@Resource(name = "taskExecutor")` 会注入失败。

## 它是怎么工作的

1. 启动时扫描或按显式注册找到 `@ConfigurationProperties` 类。
2. 为每个类注册一个 Bean 定义，并记录前缀。
3. `Binder` 从 Environment 中收集所有匹配前缀的属性。
4. 按目标类型做转换：Duration、DataSize、枚举、集合、嵌套对象。
5. 名称按宽松规则匹配，短横线与驼峰互为等价。
6. 绑定完成后执行 Jakarta 校验，失败抛 BindValidationException。
7. 通过的实例注册为单例 Bean，供其他组件注入。

```
扫描配置类
  ▼
注册 BeanDefinition（带 prefix）
  ▼
Binder 读取 Environment
  ▼
类型转换 + 宽松名称匹配
  ▼
@Validated 校验
  ├─ 失败 → 启动中止，报告属性名
  └─ 成功 → 注册单例
```

## 完整示例一：最小可运行

```java
@ConfigurationProperties(prefix = "app.cache")
@Validated
public record CacheProperties(
        @Min(1) long ttl,
        @Min(10) int maxSize,
        @NotNull Duration refreshInterval) {
}
```

```java
@SpringBootApplication
@ConfigurationPropertiesScan
public class App {
    public static void main(String[] args) {
        SpringApplication.run(App.class, args);
    }
}
```

```yaml
app:
  cache:
    ttl: 5000
    max-size: 1000
    refresh-interval: 30s
```

运行结果：正常启动，注入 `CacheProperties` 得到 ttl=5000、maxSize=1000、refreshInterval=PT30S；把 ttl 改成 0，启动直接失败并提示 `app.cache.ttl` 必须大于等于 1。

逐段解释：record 组件名就是属性名，`max-size` 通过宽松绑定映射到 `maxSize`；`Duration` 由 Spring 转换器解析，不带单位时可用 `@DurationUnit` 指定默认单位。

## 完整示例二：真实项目场景

```java
@AutoConfiguration
@ConditionalOnClass(DemoClient.class)
@EnableConfigurationProperties(DemoProperties.class)
public class DemoAutoConfiguration {

    @Bean
    @ConditionalOnMissingBean
    DemoClient demoClient(DemoProperties properties) {
        return new DemoClient(properties.endpoint(), properties.timeout());
    }
}
```

```
src/main/resources/META-INF/spring/
  org.springframework.boot.autoconfigure.AutoConfiguration.imports
      com.example.autoconfig.DemoAutoConfiguration
```

与示例一的区别：示例一是应用内配置，示例二是可被依赖的 starter。starter 必须同时提供 imports 文件、条件注解和默认值，缺一个就会出现「依赖加了但 Bean 不存在」的静默故障。

## 版本演进与差异对比

| 版本 | 发布时间 | 最低 Java | 关键变化 |
|---|---|---|---|
| Boot 2.2 | 2019.10 | Java 8 | 引入 @ConfigurationPropertiesScan |
| Boot 2.7 | 2022.05 | Java 8 | 支持 AutoConfiguration.imports |
| Boot 3.0 | 2022.11 | Java 17 | 校验注解迁到 jakarta.validation |
| Boot 3.4 | 2024.11 | Java 17 | Framework 6.2，支持 @Fallback Bean |
| Boot 3.5 | 2025.05 | Java 17 | 移除 taskExecutor 别名 |

旧写法（spring.factories）：

```
# META-INF/spring.factories
org.springframework.boot.autoconfigure.EnableAutoConfiguration=\\
com.example.autoconfig.DemoAutoConfiguration
```

新写法（imports 文件）：

```
com.example.autoconfig.DemoAutoConfiguration
```

本质差异：旧文件用键值对登记多个扩展点，新文件按扩展点分文件、每行一个类名，加载更快也更清晰；Boot 3 不再从旧键读取自动配置。

## 常见误区与自测

**误区一：record 配置类不用注册。**

错误理解：写了 `@ConfigurationProperties` 就会自动生效。

为什么错：没有 `@Component`、`@EnableConfigurationProperties` 或扫描，它只是普通类。

正确理解：三选一注册，并确认 Bean 真的在容器里。

**误区二：@Validated 加上就一定会校验。**

错误理解：注解写了就有保护。

为什么错：缺少 jakarta.validation 实现时约束不生效。

正确理解：确认 classpath 有 validation 依赖，并用错误配置验证启动失败。

**误区三：spring.factories 仍然能加载自动配置。**

错误理解：老文件保留着就兼容。

为什么错：Boot 3 只读 imports 文件。

正确理解：迁移到 imports，并删除失效的旧键。

**误区四：配置类可以同时用 @Component 和 @EnableConfigurationProperties。**

错误理解：多注册一次更保险。

为什么错：会产生两个同类型 Bean，注入时出现歧义。

正确理解：只用一种注册方式。

## 自测/面试问题及简答

**Q1：构造器绑定和 setter 绑定怎么选？**
A：优先 record 构造器绑定，不可变且启动即校验；需要动态修改时用 JavaBean。

**Q2：宽松绑定支持哪些写法？**
A：短横线、驼峰、下划线、大写环境变量形式都可映射到同一属性。

**Q3：@ConfigurationPropertiesScan 的作用？**
A：扫描指定包下的配置类并批量注册，省去逐个 Enable。

**Q4：校验失败发生在什么时候？**
A：绑定时，也就是应用启动阶段，而不是首次使用时。

**Q5：如何让 IDE 提示自定义配置？**
A：引入 spring-boot-configuration-processor，构建时生成 metadata。

**Q6：@AutoConfiguration 与 @Configuration 的区别？**
A：前者专用于自动配置，带顺序语义并被 imports 文件加载。

**Q7：条件注解的顺序为何重要？**
A：类级条件先评估，方法级条件后评估，顺序错误会导致 Bean 缺失。

**Q8：@Fallback 解决什么问题？**
A：当容器中已有同类型 Bean 时，标记者作为兜底候选而非默认首选。

**Q9：为什么升级 3.5 后注入执行器失败？**
A：旧别名 taskExecutor 被移除，只剩 applicationTaskExecutor。

**Q10：starter 最少需要哪些内容？**
A：依赖、自动配置类、imports 文件、配置元数据，以及与业务无关的默认值。', version = version + 1 WHERE knowledge_point_id = 1556;

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：HTTP 端点、健康检查、指标类型（Counter、Gauge、Timer）、Kubernetes 的 liveness 与 readiness 探针。

**概念地图**

```
可观测知识树
├── 指标
│   ├── MeterRegistry
│   ├── Counter / Gauge / Timer
│   └── Prometheus registry
├── 追踪
│   ├── Observation API
│   ├── Micrometer Tracing
│   └── OTLP / Zipkin exporter
├── 日志
│   ├── SLF4J + MDC
│   └── traceId 关联
├── Actuator
│   ├── 端点启用与暴露
│   ├── health 分组与 probe
│   └── 独立管理端口
└── 安全
    ├── 认证授权
    └── 最小暴露原则
```

学完能做什么：为一个服务配出可被 Prometheus 抓取、可被 Jaeger 查看、可被 K8s 探活的最小可观测方案。

## 一句话理解

生活化类比：汽车仪表盘，油量、水温、转速各一个表，司机不用打开引擎盖猜；仪表盘装得越多，越要防止副驾驶乱按。

技术定义：Actuator 提供开箱即用的运维端点，Micrometer 作为观测门面统一指标与追踪，二者通过 Observation 打通。

## 为什么需要它

没有指标时只能翻日志猜容量，故障复盘靠时间点对齐；自建监控又容易每个服务写一套埋点，命名和标签各不相同。

不这样做：容量评估没有数据支撑，接口变慢只能等用户投诉；链路断裂时无法判断是数据库、缓存还是下游服务。

## 核心概念逐个讲

**1. 启用与暴露是两件事**

是什么：端点要先在 classpath 与配置中启用，再通过 Web 或 JMX 暴露，两者缺一不可。

生活例子：房间灯装好了，还得打开总开关。

代码里：`management.endpoints.web.exposure.include=health,info,metrics,prometheus`。

**2. health 分组与 probe**

是什么：把多个 HealthIndicator 组合成 liveness、readiness 两个组，分别对应容器存活与就绪探针。

生活例子：体检报告分内科和外科，各自给结论。

代码里：`management.endpoint.health.group.readiness.include=readinessState,db`。

**3. Observation API**

是什么：一次埋点同时产出指标与 Span，`@Observed` 加切面即可覆盖方法。

生活例子：一次刷卡同时记账和开门。

代码里：注册 `ObservedAspect` 后，`@Observed(name = "order.query")` 自动生成 Timer 与 Span。

**4. Tracing 与导出器**

是什么：`micrometer-tracing-bridge-otel` 负责生成 Span，`opentelemetry-exporter-otlp` 负责上报到 OTLP 后端。

生活例子：快递单由网点生成，再由干线统一运走。

代码里：`management.tracing.sampling.probability=0.1` 控制采样率。

**5. Prometheus registry**

是什么：把 Micrometer 的点分指标名转换成下划线加后缀的 Prometheus 格式，并提供 `/actuator/prometheus` 抓取端点。

生活例子：中文菜单翻译成英文菜单，内容不变。

代码里：`http.server.requests` 变成 `http_server_requests_seconds_count`。

**6. 标签基数**

是什么：每个 tag 组合都是一条独立时间序列，无界取值会撑爆存储。

生活例子：给每个顾客单独开一本账，账本马上堆满仓库。

代码里：URI 要用模板 `/orders/{id}`，不要把真实 id 当 tag。

**7. 管理端口与安全**

是什么：可把 Actuator 放到独立端口，再叠加认证授权与网络策略。

生活例子：员工通道与客用通道分开。

代码里：`management.server.port=8081`，配合 Security 的独立过滤器链。

## 它是怎么工作的

1. 请求进入内嵌服务器，Observation 过滤器开启一个 Observation。
2. Observation 同时创建 Timer 与 Span，记录耗时、状态码、URI 模板。
3. 指标写入 MeterRegistry，Span 交给 Tracer。
4. Prometheus 定期抓取 `/actuator/prometheus`，把指标转成文本格式。
5. OTLP exporter 把 Span 异步批量上报到后端。
6. 健康检查在每次请求时聚合各 HealthIndicator 的状态。
7. K8s 按 readiness 决定是否转发流量，按 liveness 决定是否重启。

```
HTTP 请求
  ▼
Observation 过滤器
  ▼
Timer + Span
  ├─ MeterRegistry → /actuator/prometheus → Prometheus → Grafana
  └─ Tracer → OTLP exporter → Jaeger / Tempo
  ▼
health 聚合 → liveness / readiness → K8s
```

## 完整示例一：最小可运行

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

```yaml
management:
  endpoints:
    web:
      exposure:
        include: health,info,metrics,prometheus
```

运行结果：

```
curl localhost:8080/actuator/health
{"status":"UP"}

curl localhost:8080/actuator/prometheus | head
http_server_requests_seconds_count{method="GET",status="200",uri="/hello"} 3
jvm_memory_used_bytes{area="heap",id="G1 Eden Space"} 2.1E7
```

逐段解释：只加 starter，`/health` 默认就可用；`metrics` 和 `prometheus` 必须显式暴露，后者还需要 registry 依赖，缺依赖时端点根本不存在。

## 完整示例二：真实项目场景

```yaml
management:
  server:
    port: 8081
  endpoint:
    health:
      show-details: when_authorized
      probes:
        enabled: true
      group:
        readiness:
          include: readinessState,db
        liveness:
          include: livenessState
  endpoints:
    web:
      exposure:
        include: health,info,prometheus
  metrics:
    tags:
      application: ${spring.application.name}
  tracing:
    sampling:
      probability: 0.1
  otlp:
    tracing:
      endpoint: http://otel-collector:4318/v1/traces
```

与示例一的区别：示例一只验证端点能通；生产要拆管理端口、限制暴露列表、给 health 分组并接上 OTLP。`show-details: always` 会把数据库地址等细节暴露给任何人，生产应使用 `when_authorized`。

## 版本演进与差异对比

| 版本 | 发布时间 | 最低 Java | 关键变化 |
|---|---|---|---|
| Boot 2.x | 2018 起 | Java 8 | 依赖 Sleuth 做追踪，属性前缀为 management.metrics.export |
| Boot 3.0 | 2022.11 | Java 17 | Micrometer Observation 统一指标与追踪，Sleuth 移除 |
| Boot 3.1 | 2023.05 | Java 17 | SSL Bundles 用于安全抓取与上报 |
| Boot 3.2 | 2023.11 | Java 17 | 更好的 OTel 集成与虚拟线程指标 |
| Boot 3.4 / 3.5 | 2024.11 / 2025.05 | Java 17 | 可观测与结构化日志整合增强 |

旧写法（Boot 2.x）：

```yaml
management:
  metrics:
    export:
      prometheus:
        enabled: true
```

新写法（Boot 3.x）：

```yaml
management:
  prometheus:
    metrics:
      export:
        enabled: true
```

本质差异：属性前缀从 `management.metrics.export.*` 改为按 registry 分层命名，追踪从 Sleuth 换成 Micrometer Tracing，API 与依赖都要重写。

## 常见误区与自测

**误区一：生产环境直接 include 全部端点。**

错误理解：方便排障，全开省事。

为什么错：`/heapdump`、`/env` 会泄露敏感信息，还可能被打爆内存。

正确理解：按需最小暴露，敏感端点加认证与网络隔离。

**误区二：health 详情对所有人可见。**

错误理解：`show-details: always` 只是显示状态。

为什么错：会暴露数据库地址、磁盘路径等内部信息。

正确理解：用 `when_authorized`，并控制管理端口的访问来源。

**误区三：tag 可以随便加业务 id。**

错误理解：加 userId 方便定位问题。

为什么错：每个 id 都是一条时间序列，基数爆炸会拖垮 Prometheus。

正确理解：tag 只用有限枚举值，单请求关联交给 Trace。

**误区四：加了 Actuator 就有完整链路。**

错误理解：`/actuator` 一起就有 traceId。

为什么错：必须再加 bridge 与 exporter，否则只有本地 Span。

正确理解：补齐依赖并验证后端真的收到数据。

## 自测/面试问题及简答

**Q1：启用端点和暴露端点的区别？**
A：启用是创建端点实例，暴露是决定通过 Web 或 JMX 对外提供。

**Q2：liveness 与 readiness 的区别？**
A：前者判断进程是否要重启，后者判断是否可以把流量转进来。

**Q3：Micrometer 与 Prometheus 的关系？**
A：Micrometer 是门面，Prometheus registry 负责把指标转成抓取格式。

**Q4：为什么指标名会多出 seconds 和 count？**
A：Prometheus registry 按约定把 Timer 拆成 count、sum、bucket 等序列。

**Q5：Observation 相比手写 Counter 的优势？**
A：一次埋点同时产出指标与 Span，命名与标签保持一致。

**Q6：采样率怎么定？**
A：按流量与排障需求定，高流量服务通常 1% 到 10%，错误请求可强制采样。

**Q7：如何把日志与链路关联？**
A：把 traceId、spanId 写入 MDC，再由日志格式输出。

**Q8：/actuator/metrics 和 /actuator/prometheus 有什么不同？**
A：前者用于人工查询指标值，后者用于 Prometheus 周期性抓取。

**Q9：管理端口独立有什么好处？**
A：可与业务端口分离网络策略和认证，避免运维接口暴露在公网。

**Q10：Sleuth 迁移要注意什么？**
A：依赖换成 Micrometer Tracing，baggage 与 MDC 字段名需要重新核对。', version = version + 1 WHERE knowledge_point_id = 1557;

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：Spring Boot 的六个月发布节奏、语义化版本、BOM 依赖管理、一次完整升级的流程。

**概念地图**

```
3.4 / 3.5 变化速查
├── 3.4（2024.11）
│   ├── 内置结构化日志
│   ├── Framework 6.2 / Security 6.4
│   ├── @Fallback Bean
│   └── @MockBean 弃用
├── 3.5（2025.05）
│   ├── TaskExecutor 别名移除
│   ├── 结构化日志与可观测增强
│   ├── SSL 与服务连接改进
│   └── 依赖基线继续升级
├── 弃用项
│   ├── @MockBean → @MockitoBean
│   ├── AntPathRequestMatcher → PathPatternRequestMatcher
│   └── 旧执行器名称
└── 升级动作
    ├── 读发布说明
    ├── 收敛依赖
    └── 回归测试
```

学完能做什么：判断一次小版本升级会影响哪些代码，能提前改掉将被移除的用法，而不是等启动报错。

## 一句话理解

生活化类比：手机系统的大版本更新说明，写着新增了什么、哪些旧接口要下线，不看就升级往往在某个 App 上翻车。

技术定义：3.4 与 3.5 是 Spring Boot 3.x 的两个功能版本，前者引入结构化日志与 Framework 6.2 能力，后者移除旧执行器别名并继续升级依赖基线。

## 为什么需要它

Spring Boot 每半年一个功能版本，弃用项通常会保留一到两个版本后被删除。3.4 弃用的测试注解，在后续版本就可能直接消失。

不这样做：升级时一次性面对几十个编译错误与行为变化，排查成本高；更隐蔽的是运行期变化，例如执行器改名导致注入失败，编译阶段完全看不出来。

## 核心概念逐个讲

**1. 内置结构化日志（3.4）**

是什么：通过 `logging.structured.format.console` 与 `.file` 直接输出 ECS、GELF、Logstash 格式。

生活例子：不用自己买打印机，机器自带排版功能。

代码里：`logging.structured.format.console: ecs`，一行配置即可。

**2. @Fallback Bean（3.4）**

是什么：Framework 6.2 引入的注解，标记某个 Bean 只在没有其他同类型候选时才被选中。

生活例子：主备电源，主电源在线时备用不参与供电。

代码里：`@Bean @Fallback Client defaultClient()`，无需 `@Primary` 就能让位给业务自定义实现。

**3. 测试注解更名（3.4）**

是什么：`@MockBean`、`@SpyBean` 被弃用，改用 `@MockitoBean`、`@MockitoSpyBean`。

生活例子：工具换了名字和接口，旧型号还能用但不再供货。

代码里：`@MockitoBean private OrderRepository repository;`。

**4. 执行器别名移除（3.5）**

是什么：自动配置的执行器只保留 `applicationTaskExecutor`，旧名 `taskExecutor` 不再注册。

生活例子：工号合并，旧工号刷不开门。

代码里：`@Resource(name = "applicationTaskExecutor")`。

**5. SSL 与服务连接（3.5）**

是什么：SSL Bundle 可用于更多客户端与开发期服务连接，证书配置集中在一处。

生活例子：门禁卡统一换成一种制式，各道门都能刷。

代码里：`server.ssl.bundle: my-bundle`，证书细节写在 `spring.ssl.bundle` 下。

**6. 可观测与依赖基线**

是什么：Micrometer、Security、Framework 随版本升级，指标名称与默认行为可能微调。

生活例子：仪表盘换了新表盘，刻度含义基本不变但要重新校准。

代码里：升级后重新核对 `/actuator/prometheus` 的指标名与标签。

**7. 弃用项清单**

是什么：除测试注解外，Security 6.5 弃用 `AntPathRequestMatcher`，推荐 `PathPatternRequestMatcher`。

生活例子：老路牌逐步拆除，导航要更新。

代码里：`PathPatternRequestMatcher.withDefaults().matcher("/api/**")`。

## 它是怎么工作的

1. 阅读目标版本的发布说明与迁移指南，标出弃用项。
2. 先升级到当前小版本的最新补丁，减少无关噪声。
3. 升级 BOM 与父 POM，统一收敛第三方依赖。
4. 编译并修复 API 变化，例如测试注解与安全匹配器。
5. 启动应用，检查自动配置条件与 Bean 是否齐全。
6. 跑集成测试，重点覆盖安全、事务、异步与可观测。
7. 灰度发布后对比启动时间、错误率与 P99。

```
读发布说明
  ▼
升到最新补丁
  ▼
升级 BOM / 父 POM
  ▼
修编译错误（弃用 API）
  ▼
启动检查 Bean 与条件
  ▼
集成测试 + 灰度对比
```

## 完整示例一：最小可运行

```java
@Configuration
class ClientConfig {

    @Bean
    @Fallback
    Client defaultClient() {
        return new Client("default");
    }

    @Bean
    Client primaryClient() {
        return new Client("primary");
    }
}
```

```yaml
logging:
  structured:
    format:
      console: ecs
```

运行结果：注入 `Client` 得到的是 primary 实例；若删掉 `primaryClient`，则自动回落到 default。控制台日志变成一行一个 JSON。

逐段解释：`@Fallback` 让默认实现不参与优先竞争，避免为了兜底而给业务 Bean 加 `@Primary`；结构化日志只影响编码器，不影响日志级别与内容。

## 完整示例二：真实项目场景

```java
@Configuration
@EnableWebSecurity
public class SecurityConfig {

    @Bean
    SecurityFilterChain apiChain(HttpSecurity http) throws Exception {
        http.authorizeHttpRequests(a -> a
                .requestMatchers(PathPatternRequestMatcher.withDefaults()
                        .matcher("/api/**"))
                .authenticated());
        return http.build();
    }
}
```

```yaml
server:
  ssl:
    bundle: my-bundle
spring:
  ssl:
    bundle:
      pem:
        my-bundle:
          keystore:
            certificate: classpath:server.crt
            private-key: classpath:server.key
```

与示例一的区别：示例一只演示单个新特性；真实升级要同时处理安全匹配器弃用、证书集中配置与执行器改名。升级前应全局搜索 `@MockBean`、`AntPathRequestMatcher`、`taskExecutor` 三类关键字。

## 版本演进与差异对比

| 版本 | 发布时间 | 最低 Java | 关键变化 |
|---|---|---|---|
| 3.3 | 2024.05 | Java 17 | CDS 启动优化，Native 体验改进 |
| 3.4 | 2024.11 | Java 17 | 结构化日志、Framework 6.2、@Fallback、MockBean 弃用 |
| 3.5 | 2025.05 | Java 17 | 执行器别名移除、SSL 与可观测增强、Security 6.5 |

旧写法（3.4 之前）：

```java
@MockBean
private OrderRepository repository;

http.authorizeRequests().antMatchers("/api/**").authenticated();
```

新写法（3.4 / 3.5）：

```java
@MockitoBean
private OrderRepository repository;

http.authorizeHttpRequests(a -> a
        .requestMatchers(PathPatternRequestMatcher.withDefaults().matcher("/api/**"))
        .authenticated());
```

本质差异：旧 API 仍可能编译通过但已标记弃用，下一个大版本会删除；新 API 用路径模式匹配替代字符串前缀匹配，语义更明确。

## 常见误区与自测

**误区一：Spring AI 是 3.4 内置的能力。**

错误理解：升级 Boot 就自带 AI starter。

为什么错：Spring AI 是独立项目，通过自己的 BOM 管理版本。

正确理解：单独引入 spring-ai-bom 与对应模型 starter。

**误区二：@StreamListener 是 3.4 废弃的。**

错误理解：这是 Boot 的注解。

为什么错：它属于 Spring Cloud Stream 的旧编程模型。

正确理解：迁移到函数式 Consumer 与 Supplier。

**误区三：执行器按类型注入一定没问题。**

错误理解：不用管名字，类型对就行。

为什么错：容器里可能有多个 Executor 候选，产生歧义。

正确理解：用 `@Qualifier` 或 `applicationTaskExecutor` 明确指定。

**误区四：升级只要编译通过就行。**

错误理解：没有红色报错就是成功。

为什么错：行为变化、指标改名、自动配置跳过都不会编译报错。

正确理解：跑集成测试并检查实际端点与指标输出。

## 自测/面试问题及简答

**Q1：3.4 最重要的新特性是什么？**
A：内置结构化日志，控制台与文件可分别选择 ECS、GELF、Logstash。

**Q2：@Fallback 与 @Primary 的区别？**
A：@Primary 主动优先，@Fallback 只在没有其他候选时兜底。

**Q3：@MockBean 被什么替代？**
A：@MockitoBean，配合 Bean 覆盖机制使用。

**Q4：3.5 移除了哪个执行器别名？**
A：taskExecutor，只保留 applicationTaskExecutor。

**Q5：结构化日志是 3.5 才有的吗？**
A：不是，3.4 引入，3.5 继续完善。

**Q6：AntPathRequestMatcher 的替代品？**
A：PathPatternRequestMatcher，Security 6.5 起推荐。

**Q7：SSL Bundle 解决什么问题？**
A：把证书与私钥集中配置，供服务器和客户端统一引用。

**Q8：升级前应搜索哪些关键字？**
A：@MockBean、@SpyBean、AntPathRequestMatcher、taskExecutor、旧版 metrics 属性。

**Q9：为什么建议先升到最新补丁？**
A：减少补丁级问题干扰，让变更集中在功能版本差异上。

**Q10：如何验证升级没有行为回归？**
A：集成测试覆盖安全、事务、异步与可观测，再灰度对比关键指标。', version = version + 1 WHERE knowledge_point_id = 1558;
