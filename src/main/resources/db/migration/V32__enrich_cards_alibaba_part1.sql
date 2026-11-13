-- =====================================================================
-- V32: 阿里巴巴领域知识卡加厚（第一批，共 8 张）
-- 用途：V19 / V21 已插入的卡片正文过于精简（约 1000-2000 字符），
--       本脚本用 UPDATE 覆盖为统一的 10 章节长文模板，
--       每张卡正文 5000-6500 字符，保留原卡全部技术要点并大幅扩写。
-- 影响范围：仅 knowledge_card.content 与 version，不新增/删除知识点。
-- 执行前置：V19、V21 已成功执行（1501-1508 卡片已存在）。
-- 注意：正文为 MySQL 单引号字符串，内部单引号已用两个单引号转义，
--       反斜杠已双写，请勿用编辑器做全局替换。
-- =====================================================================

UPDATE knowledge_card SET content = '## 零基础导读

### 前置知识
需要 Java 后端基础（Spring Boot、Maven、HTTP）、分布式常识（RPC、注册中心、消息队列、缓存），以及对容器和 Kubernetes 的初步了解。缺哪块先补对应卡片，否则只能记住产品名。

**概念地图**
- 阿里巴巴商业版图
  - 消费电商（淘天）
    - 淘宝、天猫、闲鱼、1688
    - 阿里妈妈（广告）
  - 阿里云智能
    - IaaS：ECS、神龙、OSS
    - PaaS：ACK、PolarDB、Lindorm、Tair
    - MaaS：通义千问、百炼
  - 国际数字商业
    - 速卖通、Lazada、Trendyol、Daraz
  - 菜鸟与本地生活
    - 仓配网络、无人仓
    - 饿了么、高德、飞猪
  - 蚂蚁集团（关联公司）
    - 支付宝、OceanBase、蚂蚁链、TuGraph

### 学完能做什么
能把一个业务板块翻译成一组技术选型，面试时按场景讲取舍，而不是背产品清单。

## 一句话理解

**生活化类比**：阿里巴巴像一座自带发电厂、物流公司和银行的城市。商场负责卖货，发电厂给全城供电，物流负责送货，银行负责付钱；城市越大，越需要统一的水电煤标准，这套标准就是技术中台。

**技术定义**：阿里巴巴技术体系是以电商交易为核心、向外扩展到云计算、物流和金融科技的分布式平台，组织形态在 2023 年演变为「1+6+N」，技术形态从单体走向服务化、中台化、单元化，最终收敛到云原生加 AI 原生。

## 为什么需要它

### 出现背景
1999 年做 B2B，2003 年做淘宝，2004 年做支付宝，2009 年办第一届双 11 并成立阿里云。业务每扩张一次技术就重写一次，到 2015 年内部已有上千个应用和几十套用户中心。

### 不这样做会有什么痛点
1. **重复建设**：三条业务线各建一套会员体系，改一条规则要改三处。
2. **容量浪费**：各业务按自己峰值买机器，整体利用率不足 15%。
3. **创新变慢**：新业务要等中台排期，上线以季度计。

## 核心概念逐个讲

**1. 1+6+N 治理结构**
是什么：2023 年 3 月宣布的组织变革，「1」是控股集团，「6」是阿里云、淘天、本地生活、国际数字商业、菜鸟、大文娱，「N」是蚂蚁等独立公司。
生活例子：从集团统一发工资，变成六个子公司独立核算。
实际长什么样：共享云底座加业务自治，各集团可自选数据库和研发流程。

**2. 消费电商**
是什么：淘宝、天猫、闲鱼、1688 组成的交易场，核心是商品、交易、履约、营销四个中心。
生活例子：淘宝是自由市场，天猫是品牌专卖店，闲鱼是二手集市。
实际长什么样：详情页靠 OpenSearch 检索和推荐精排，下单走交易服务，库存在 Tair 预扣后落库。

**3. 阿里云**
是什么：IaaS 卖算力，PaaS 卖中间件和数据库，MaaS 卖模型服务。
生活例子：从自己盖房子变成租精装公寓，还附带物业和水电。
实际长什么样：创业公司用 ACK 起集群、PolarDB 存数据、RocketMQ 解耦，三个人撑起日订单十万级。

**4. 国际商业与菜鸟**
是什么：国际商业做多币种、跨境清关；菜鸟做仓配一体的物流网络。
生活例子：把商业街开到不同国家，还要自建送货系统。
实际长什么样：多 Region 部署加本地合规；菜鸟用运筹优化预测备货、规划路径。

**5. 本地生活与蚂蚁**
是什么：饿了么、高德做 LBS 调度；蚂蚁做支付、风控和数据库。
生活例子：点咖啡要找最近门店、最闲骑手、最不堵的路线，还要在 100ms 内完成风控。
实际长什么样：GeoHash 召回骑手，实时路况算 ETA；账务跑在 OceanBase 上。

**6. 技术栈映射**
是什么：业务形态决定技术选型，而不是反过来。
生活例子：卖生鲜要冷链车，卖衣服只要普通货车。
实际长什么样：RPC 用 Dubbo3，注册配置用 Nacos 2.x，限流用 Sentinel，消息用 RocketMQ 5.x，账务用 OceanBase 4.x，缓存用 Tair，宽表用 Lindorm，离线数仓用 MaxCompute，诊断用 Arthas，报表用 EasyExcel。

**7. 数据与 AI**
是什么：交易产生数据，数据反哺推荐、风控和运营，通义千问把 AI 能力平台化。
生活例子：顾客的每次浏览都在训练更懂他的导购。
实际长什么样：埋点经 Flink 实时聚合，落 MaxCompute 做离线训练，模型通过 PAI 部署为在线服务。

## 它是怎么工作的

以双 11 一次下单为例：

1. 用户打开 App，静态资源走 CDN，首屏推荐异步拉取。
2. 点击下单，请求经 SLB 和网关完成鉴权、限流。
3. 交易服务通过 Dubbo3 校验价格、核销优惠券。
4. 库存服务在 Tair 预扣，再异步落库。
5. 支付请求发往支付宝，风控后由 OceanBase 记账。
6. 支付成功发 RocketMQ 消息，履约、积分、数据各自消费。

```
用户 App
  → CDN（静态资源）
  → SLB / 网关（鉴权、限流）
  → 交易服务（Dubbo3）
      ├→ 商品服务（OpenSearch / Tair）
      ├→ 营销服务（规则引擎）
      └→ 库存服务（Tair 预扣 + MySQL）
  → 支付宝（风控 → 账务 → OceanBase）
  → RocketMQ（履约 / 积分 / 数据）
```

## 完整示例一：最小可运行

用 Java 21 的 enum 加 switch 模式匹配，把「板块 → 技术栈」建模成可查询的小程序，保存为 `Panorama.java` 后直接 `java Panorama.java`。

```java
import java.util.List;

enum Segment {
    ECOMMERCE("消费电商", List.of("Dubbo3", "RocketMQ 5.x", "Tair")),
    CLOUD("阿里云", List.of("ACK", "PolarDB", "Lindorm")),
    LOGISTICS("菜鸟", List.of("Greed Solver", "Minas")),
    FINTECH("蚂蚁", List.of("OceanBase 4.x", "TuGraph", "Seata"));

    final String cn;
    final List<String> stack;

    Segment(String cn, List<String> stack) {
        this.cn = cn;
        this.stack = stack;
    }
}

public class Panorama {
    static String describe(Segment s) {
        return switch (s) {
            case ECOMMERCE -> s.cn + " 关注亿级检索与交易一致性";
            case CLOUD -> s.cn + " 关注多租户隔离与弹性";
            case LOGISTICS -> s.cn + " 关注运筹优化与时空数据";
            case FINTECH -> s.cn + " 关注金融级强一致与低延迟风控";
        };
    }

    public static void main(String[] args) {
        for (Segment s : Segment.values()) {
            System.out.printf("%-9s | %s | %s%n", s.name(), describe(s), s.stack);
        }
    }
}
```

运行结果：

```
ECOMMERCE | 消费电商 关注亿级检索与交易一致性 | [Dubbo3, RocketMQ 5.x, Tair]
CLOUD     | 阿里云 关注多租户隔离与弹性 | [ACK, PolarDB, Lindorm]
LOGISTICS | 菜鸟 关注运筹优化与时空数据 | [Greed Solver, Minas]
FINTECH   | 蚂蚁 关注金融级强一致与低延迟风控 | [OceanBase 4.x, TuGraph, Seata]
```

逐段解释：enum 把板块与技术栈绑定，避免散落的 if-else；switch 模式匹配穷举所有枚举值，漏写分支编译期就报错。

## 完整示例二：真实项目场景

真实项目通过配置中心声明技术栈，下面是 Spring Boot 3.5.x 的生产级配置：

```yaml
spring:
  threads:
    virtual:
      enabled: true
  cloud:
    nacos:
      discovery:
        server-addr: nacos-headless:8848
        namespace: prod-trade
dubbo:
  protocol:
    name: tri
    port: 50051
  registry:
    address: nacos://nacos-headless:8848
  consumer:
    timeout: 800
    retries: 0

rocketmq:
  name-server: rmq-nameserver:9876
  producer:
    group: trade-producer
```

与示例一的区别：示例一只表达概念关系；示例二每行都对应真实中间件，参数带有故障语义——写接口 `retries: 0` 避免重复扣款，虚拟线程省掉线程池调优。

## 版本演进与差异对比

| 阶段 | 时间 | 关键变化 | 是否推荐 |
|---|---|---|---|
| 烟囱式单体 | 2003-2008 | 各业务独立建站，LAMP 加单体 Java | 否 |
| 服务化 | 2009-2014 | Dubbo 拆分、去 IOE、阿里云成立 | 部分有效 |
| 中台化 | 2015-2018 | 大中台小前台，公共能力复用 | 有条件推荐 |
| 单元化上云 | 2019-2022 | 异地多活、核心链路全上云 | 推荐 |
| 1+6+N 加 AI | 2023-2026 | 组织拆分、通义千问、AI 原生 | 当前主流 |

旧写法（Eureka 加 Spring Cloud Config）：

```yaml
eureka:
  client:
    service-url:
      defaultZone: http://peer1:8761/eureka/
spring:
  cloud:
    config:
      uri: http://config-server:8888
```

新写法（Nacos 2.x 一体化）：

```yaml
spring:
  cloud:
    nacos:
      discovery:
        server-addr: nacos:8848
      config:
        server-addr: nacos:8848
```

Eureka 只做注册发现且 2.x 已停止开发；Nacos 2.x 用 gRPC 长连接，推送快百倍，还合并了配置中心。

## 常见误区与自测

**误区一：用了 Spring Cloud Alibaba 就有全套中间件**
错误理解：引入一个 starter 就万事俱备。
为什么错：starter 只是客户端 SDK，服务端要单独部署。
正确理解：客户端与服务端是两回事，版本还要用 BOM 对齐。
错误写法：单独引入 starter 且不写版本。
正确写法：先 import BOM，再引入 starter。

**误区二：Dubbo3 只能用 ZooKeeper**
错误理解：Dubbo 是老框架，注册中心只有 ZK。
为什么错：Dubbo3 的注册中心是 SPI 可插拔，支持 Nacos、ZK、Consul。
正确理解：生产优先选高可用方案。
错误配置：`dubbo.registry.address=zookeeper://127.0.0.1:2181`。
正确配置：`dubbo.registry.address=nacos://nacos-headless:8848`。

**误区三：OceanBase 兼容 MySQL 就不用改代码**
错误理解：换个驱动就能迁移。
为什么错：JSON 函数、全文索引、自增列行为和跨分区事务延迟都有差异。
正确理解：先做 SQL 兼容扫描，再按分区键重构高频事务。
错误 SQL：依赖 JSON 函数过滤且不带分区键。
正确做法：把渠道等高频过滤字段抽成独立列并建本地索引。

**误区四：阿里内部就是开源版直接上生产**
错误理解：开源版什么样，内部就什么样。
为什么错：内部版本领先开源一到两个季度，还有未开源的灰度、压测和演练平台。
正确理解：开源版是能力下限，生产可用还要配套监控和容灾。
错误做法：只部署一个 NameServer 和一个 Broker。
正确做法：NameServer 至少两台，Broker 主从加同步刷盘。

## 自测/面试问题及简答

**Q1：为什么 2023 年要做 1+6+N？**
A：统一中台排期成为瓶颈，拆分让各集团对盈亏负责，技术上变成共享云底座加业务自治。

**Q2：淘宝和天猫是一套系统吗？**
A：前台两套入口，后台复用商品、交易、履约中心，这是中台思想的原型。

**Q3：为什么内部服务用 Dubbo3 而不是 REST？**
A：调用量大、延迟敏感，Triple 基于 HTTP/2 多路复用，序列化体积更小。

**Q4：OceanBase 和 PolarDB 怎么选？**
A：前者强在金融级强一致和多租户，后者强在云原生弹性，对外是竞品。

**Q5：Tair 和 Redis 是什么关系？**
A：Tair 兼容 Redis 协议，增加持久内存、多活和数据闪回，解决单机内存无法扩展的问题。

**Q6：MaxCompute 和 Hive 的区别？**
A：前者是全托管、存算分离的数仓，后者只是 SQL 解析层，依赖 HDFS 和外部引擎。

**Q7：为什么大促要做全链路压测？**
A：瓶颈常在下游，全链路压测用影子表隔离数据，能暴露调用链的容量短板。

**Q8：菜鸟的路径规划和最短路有什么不同？**
A：真实场景是多目标多约束的车辆路径问题，订单流式到达，必须在线求解。

**Q9：阿里为什么自研数据库？**
A：单机 MySQL 撑不住写入峰值，分库分表在事务、扩容和运维上代价极高。

**Q10：如何组织技术选型清单？**
A：按接入、服务、异步、存储、可观测五层组织，每层给主选、备选和降级方案。

', version = version + 1 WHERE knowledge_point_id = 1501;

UPDATE knowledge_card SET content = '## 零基础导读

### 前置知识
需要写过真实 Java 项目，熟悉集合、异常、线程池、JDBC 和基本 SQL 调优。如果只写过课堂作业，建议先补「Java 集合」「并发编程」「MySQL 索引」三张卡，否则规约条款只能死记。

**概念地图**
- 开发手册
  - 编程规约：命名、常量、集合、并发
  - 异常日志：异常处理、日志
  - 单元测试：AIR、断言
  - 安全规约：注入、脱敏
  - 数据库：建表、索引、SQL
  - 工程结构：分层、依赖

### 学完能做什么
能在 Review 中指出「Boolean 字段叫 isDeleted 会丢值」这类隐蔽问题，写出线程池、日期格式化、集合拷贝的正确姿势，并把规约落进 CI 门禁。

## 一句话理解

**生活化类比**：开发手册是程序员的交通规则。所有人遵守同一套规则，整体通行效率最高、事故最少；你不遵守也能开到家，但迟早出事，且出事时没人看得懂你的操作。

**技术定义**：《阿里巴巴 Java 开发手册》是按强制、推荐、参考三级组织的工程规范，覆盖编码、异常、日志、测试、安全和数据库，是国内互联网事实上的编码基线。

## 为什么需要它

### 出现背景
2016 年阿里内部已有上万名 Java 工程师、数千个应用。同一功能有人写 userList，有人写 user_list；有人用静态 SimpleDateFormat 在并发下偶发解析错误。团队把高频坑整理成条款，2017 年 2 月发布第一版。

### 不这样做会有什么痛点
1. **隐式 Bug**：静态 SimpleDateFormat 解析出错误日期，不报错、难复现。
2. **线上事故**：newFixedThreadPool 用无界队列，任务堆积到 OOM。
3. **协作成本**：命名风格不统一，新人要先读一周「私人缩写」。
4. **安全风险**：拼接 SQL 导致注入，日志明文手机号导致合规问题。

## 核心概念逐个讲

**1. 命名与常量**
是什么：类名 UpperCamelCase，方法和变量 lowerCamelCase，常量全大写下划线，包名全小写；long 字面量必须加 L。
生活例子：取名字要有规律，否则快递员不知道该喊谁。
实际长什么样：`MAX_RETRY_COUNT`、`AbstractUserService`、`3000L`，而不是散落各处的魔法值 3000。

**2. 集合处理**
是什么：Arrays.asList 返回定长视图，不能增删；subList 是原列表视图；HashMap 要按负载因子换算容量。
生活例子：Arrays.asList 像把照片装进相框，能看不能增减。
实际长什么样：`new ArrayList<>(Arrays.asList("a", "b"))`；`new HashMap<>((int) (size / 0.75f) + 1)`。

**3. 并发处理**
是什么：线程必须由线程池提供并显式指定队列和拒绝策略；SimpleDateFormat 线程不安全；ThreadLocal 用完必须 remove。
生活例子：线程池是出租车队，队列是候客区，候客区无限大就会把车站挤爆。
实际长什么样：`new ThreadPoolExecutor(8, 16, 60L, TimeUnit.SECONDS, new ArrayBlockingQueue<>(200), new ThreadPoolExecutor.CallerRunsPolicy())`。

**4. 日志规约**
是什么：用占位符而不是拼接；ERROR 必须带异常堆栈；循环里禁止刷同一条日志；敏感信息脱敏。
生活例子：日志是黑匣子，出事后要能还原现场，而不是只留一句「出错了」。
实际长什么样：`log.error("create order failed, userId={}", userId, e)`。

**5. 异常处理**
是什么：捕获后必须恢复、包装抛出或记录上报，三者必居其一；不要用异常做流程控制；finally 里不要 return。
生活例子：火灾报警器响了，不能把电池拔掉继续睡。
实际长什么样：业务异常统一继承 RuntimeException，全局异常处理器转换为错误码。

## 它是怎么工作的

规约要变成工程能力才有价值：

1. 编码：IDE 安装 Alibaba Java Coding Guidelines 插件，底层是 P3C 的 PMD 规则，实时标红。
2. 提交：pre-commit 跑格式化和增量检查，阻断明显违规。
3. 构建：maven-pmd-plugin 加载 P3C 规则，违规超阈值则构建失败。
4. 评审：人工看工具覆盖不到的部分，如领域命名和异常语义。
5. 运行：日志脱敏、全局异常处理由框架统一拦截。

```
编码 → IDE 提示 → pre-commit → CI 门禁 → Code Review → 日志审计
```

## 完整示例一：最小可运行

只用 JDK，覆盖四条最常被问到的规约，保存为 `RuleDemo.java` 后 `java RuleDemo.java` 运行。

```java
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.concurrent.ArrayBlockingQueue;
import java.util.concurrent.ThreadPoolExecutor;
import java.util.concurrent.TimeUnit;

public class RuleDemo {

    public static void main(String[] args) {
        List<String> fixed = Arrays.asList("a", "b");
        List<String> copy = new ArrayList<>(fixed);
        copy.add("c");
        System.out.println("copy = " + copy);

        DateTimeFormatter fmt = DateTimeFormatter.ofPattern("yyyy-MM-dd");
        System.out.println("today = " + LocalDate.now().format(fmt));

        ThreadPoolExecutor pool = new ThreadPoolExecutor(
                4, 8, 60L, TimeUnit.SECONDS,
                new ArrayBlockingQueue<>(100),
                new ThreadPoolExecutor.CallerRunsPolicy());
        pool.execute(() -> System.out.println("task in " + Thread.currentThread().getName()));
        pool.shutdown();
    }
}
```

运行结果：

```
copy = [a, b, c]
today = 2026-11-12
task in pool-1-thread-1
```

逐段解释：Arrays.asList 的结果必须包进新的 ArrayList 才能增删；DateTimeFormatter 不可变，可做静态常量复用；线程池用有界队列加 CallerRunsPolicy，队列满时由提交线程执行，形成背压。

## 完整示例二：真实项目场景

生产项目靠构建门禁，而不是自觉。Maven 接入 P3C 规则集：

```xml
<plugin>
  <groupId>org.apache.maven.plugins</groupId>
  <artifactId>maven-pmd-plugin</artifactId>
  <version>3.24.0</version>
  <configuration>
    <targetJdk>21</targetJdk>
    <rulesets>
      <ruleset>rulesets/java/ali-concurrent.xml</ruleset>
      <ruleset>rulesets/java/ali-set.xml</ruleset>
    </rulesets>
    <failOnViolation>true</failOnViolation>
  </configuration>
  <dependencies>
    <dependency>
      <groupId>com.alibaba.p3c</groupId>
      <artifactId>p3c-pmd</artifactId>
      <version>2.1.1</version>
    </dependency>
  </dependencies>
</plugin>
```

与示例一的区别：示例一验证单条规则的正确写法；示例二解决「几十人团队如何持续遵守」。关键是 failOnViolation 为 true，否则规则只是建议；日志规范也要通过统一配置强制执行。

## 版本演进与差异对比

| 版本 | 时间 | 关键变化 | 是否推荐 |
|---|---|---|---|
| 1.0.0 至华山版 | 2017-2019 | 确立三级约束，补充集合、并发、日志 | 仅历史 |
| 嵩山版至泰山版 | 2020-2022 | 增加安全、单测、异常日志、MySQL 索引 | 广泛引用 |
| 社区补充 | 2024-2026 | Sonar、Error Prone 覆盖新语法 | 推荐叠加 |

旧写法与新写法（日期格式化）：

```java
// 旧：静态 SimpleDateFormat，线程不安全
private static final SimpleDateFormat SDF = new SimpleDateFormat("yyyy-MM-dd");

// 新：DateTimeFormatter 不可变、线程安全
private static final DateTimeFormatter FMT = DateTimeFormatter.ofPattern("yyyy-MM-dd");
```

## 常见误区与自测

**误区一：强制规约违反就编译不过**
错误理解：手册写了强制，工具会自动拦住。
为什么错：P3C 只覆盖可静态判定的规则，命名语义、事务边界无法自动检查。
正确理解：强制项是 Review 打回依据，不是编译器行为。
错误做法：只在 README 贴手册链接。
正确做法：CI 门禁加 Review 清单。

**误区二：布尔字段用 isXxx 更直观**
错误理解：`private Boolean isDeleted` 可读性更好。
为什么错：getter 会变成 `getIsDeleted`，而 Jackson 等框架按 is 前缀推断属性名为 deleted，反序列化时字段静默丢失。
正确理解：字段用形容词，getter 用 isXxx。
错误代码：`private Boolean isDeleted; public Boolean getIsDeleted() {...}`
正确代码：`private Boolean deleted; public Boolean getDeleted() {...}`

**误区三：用了线程池就不会 OOM**
错误理解：线程池复用线程，内存肯定安全。
为什么错：newFixedThreadPool 用无界队列，任务无限堆积，堆内存迟早被撑爆。
正确理解：必须有界队列加拒绝策略，队列长度按下游能力估算。
错误代码：`Executors.newFixedThreadPool(10)`
正确代码：`new ThreadPoolExecutor(10, 20, 60L, TimeUnit.SECONDS, new ArrayBlockingQueue<>(500), new ThreadPoolExecutor.CallerRunsPolicy())`

**误区四：索引越多查询越快**
错误理解：每个条件都建索引，总有一款能用上。
为什么错：索引要随写入维护，写放大明显；索引过多还会让优化器选错执行计划。
正确理解：单表索引不超过 5 个，优先高区分度联合索引，遵循最左前缀。
错误代码：同时建 `idx_status` 和 `idx_status_user`。
正确代码：只保留 `idx_status_user`，单列索引已被覆盖。

## 自测/面试问题及简答

**Q1：为什么布尔字段不建议加 is 前缀？**
A：isXxx 是 getter 命名，字段叫 isDeleted 时 getter 变 getIsDeleted，序列化框架推断的属性名不一致，反序列化丢值。

**Q2：Arrays.asList 和 new ArrayList 包裹的区别？**
A：前者是定长视图，增删抛 UnsupportedOperationException；后者是真正的 ArrayList，可扩容。

**Q3：subList 为什么不能长期持有？**
A：它是原列表视图，原列表结构性修改后再操作子列表会抛 ConcurrentModificationException。

**Q4：Executors 工厂方法为什么被禁止？**
A：newFixedThreadPool 用无界队列，newCachedThreadPool 最大线程数是 Integer.MAX_VALUE，都可能无限创建导致 OOM。

**Q5：静态 SimpleDateFormat 为什么出错？**
A：内部用可变 Calendar 做解析中间态，多线程共享时中间值被覆盖，日期错乱且难复现。

**Q6：日志用占位符好在哪？**
A：级别未开启时不执行拼接，避免对象为 null 抛 NPE，也便于采集系统结构化解析。

**Q7：为什么 ERROR 必须带异常对象？**
A：带 e 会打印完整堆栈，能定位到行号；只拼 getMessage 会丢堆栈，线上没有排查价值。

**Q8：事务内为什么禁止 RPC？**
A：RPC 耗时不可控，会拉长持锁时间；RPC 成功但本地回滚还会造成不一致。

**Q9：AIR 原则指什么？**
A：Automatic 可自动执行，Independent 用例互不依赖，Repeatable 不依赖外部环境且结果一致。

**Q10：手册没覆盖 Java 21 语法怎么办？**
A：补充团队规则：record 用于不可变 DTO、switch 要求穷举、虚拟线程不配大线程池，并写进 Sonar 门禁。

', version = version + 1 WHERE knowledge_point_id = 1502;

UPDATE knowledge_card SET content = '## 零基础导读

### 前置知识
需要 Java 并发、Redis 与 Lua、消息队列模型、分库分表，以及 Kubernetes 的 Deployment 和 HPA。缺哪块先补对应卡片。

**概念地图**
- 双 11 高可用架构
  - 入口
    - CDN 与页面静态化
    - 风控与防刷
    - 网关限流、鉴权、灰度
  - 交易
    - 下单、库存、支付
    - 幂等与防超卖
  - 削峰
    - RocketMQ 排队
    - 延迟消息取消订单
  - 容灾
    - 分库分表
    - 单元化 LDC
    - 异地多活
  - 稳定性
    - 全链路压测
    - 混沌工程
    - 降级开关
    - 弹性伸缩

### 学完能做什么
能设计一个日订单百万级的大促方案：算容量水位、设计削峰比例、列降级清单、写出防超卖逻辑，并说明每个环节挂掉后的兜底路径。

## 一句话理解

**生活化类比**：双 11 是电商界的春运。平时一天发一万人，春运要发一百万，办法不是无限建车站，而是加开临客（扩容）、分批放行（削峰）、引导错峰（预约）并准备停运预案（降级）。

**技术定义**：双 11 高可用架构是一套稳定性工程体系，通过静态化、多级缓存、消息削峰、单元化、限流降级、弹性伸缩和混沌演练，在流量达到日常数十倍时保证核心交易链路可用。

## 为什么需要它

### 出现背景
2009 年第一届双 11 只有 27 个品牌、交易额 5200 万元，加机器就能撑住。到 2023 年，公开的支付峰值达到 1000 万 QPS、订单峰值 76 万 TPS。这个量级下，任何一个同步调用或没有超时的 HTTP 请求都会被放大成全站故障。

### 不这样做会有什么痛点
1. **超卖**：库存「先查再改」，并发下两个请求都读到 1，最终卖出两件。
2. **雪崩**：非核心接口变慢，线程池被占满，拖垮整个交易服务。
3. **击穿**：热点缓存过期瞬间，上万请求同时打到数据库。
4. **重复消费**：队列重投导致同一订单被创建两次，用户被扣两笔钱。

## 核心概念逐个讲

**1. 静态化与 CDN**
是什么：详情页、会场页提前渲染成 HTML 放 CDN，请求不经过后端。
生活例子：菜单提前印好发到每张餐桌，而不是客人点单时现写。
实际长什么样：会场页由渲染服务生成 HTML 推到 OSS，CDN 回源率控制在 5% 以内，静态请求占大促总请求 80% 以上。

**2. 多级缓存**
是什么：本地 Caffeine → 分布式 Tair/Redis → 数据库，逐级兜底。
生活例子：常用工具放手边，工具箱放客厅，仓库放郊区。
实际长什么样：热点商品先查 JVM 缓存，未命中查 Tair，仍未命中回源并回填；本地 TTL 设 1 到 3 秒，避免一致性太差。

**3. 秒杀削峰**
是什么：请求先写消息队列，后端按处理能力匀速消费，超量请求返回排队中。
生活例子：银行先取号，柜台按叫号办理，而不是所有人挤到窗口。
实际长什么样：RocketMQ 按商品 ID 做顺序消息，消费端单线程扣库存，积压时前端展示排队进度。

**4. 防超卖**
是什么：扣减必须原子，Redis Lua 预扣，数据库用条件更新兜底。
生活例子：仓库只有 10 件货，出库单必须一张一张核销。
实际长什么样：`UPDATE stock SET num = num - 1 WHERE sku_id = ? AND num >= 1`，影响行数为 0 说明预扣有误，触发回滚。

**5. 幂等**
是什么：同一请求执行多次，结果与执行一次相同。
生活例子：电梯按钮按三次，电梯只来一次。
实际长什么样：订单表用 user_id 加 biz_no 建唯一索引，重复插入捕获冲突并返回已有订单。

**6. 限流、熔断、降级**
是什么：限流控制入口速率，熔断在下游持续失败时快速失败，降级关闭非核心功能。
生活例子：匝道限流、事故封路、关掉服务区按摩椅省电。
实际长什么样：Sentinel 配 QPS 阈值和慢调用比例熔断，降级开关放 Nacos，一键关闭评价、足迹、推荐。

**7. 单元化与稳定性工程**
是什么：按 UID 哈希把流量和数据切到不同单元，单元内闭环；配合全链路压测、混沌演练和 HPA 弹性。
生活例子：全国分几个大区，每个大区有自己的仓库和客服。
实际长什么样：用户按 UID 路由到单元，订单、库存、优惠券同单元闭环；压测流量写影子表，低峰期随机杀 Pod 验证熔断。

## 它是怎么工作的

1. 用户点击商品，页面由 CDN 返回，价格和库存异步补齐。
2. 点击购买触发风控，验证码和设备指纹过滤脚本流量。
3. 网关按用户维度限流，超阈值快速失败。
4. 交易服务生成订单号，写入 RocketMQ。
5. 库存服务消费消息，Lua 原子扣减，成功后落库。
6. 支付回调广播事件，履约、积分、推送各自异步处理。

```
用户 → CDN（静态页）
  → 风控（验证码 / 设备指纹）
  → 网关（限流 / 鉴权）
  → 交易（校验 + 订单号）
  → RocketMQ（按商品 ID 分区）
  → 库存（Lua 扣减 → DB 条件更新）
  → 支付 → 事件总线（履约 / 积分 / 推送）
```

## 完整示例一：最小可运行

用 Java 21 虚拟线程模拟抢购，CAS 扣库存，Set 去重保证幂等。保存为 Seckill.java 后直接运行。

```java
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.Executors;
import java.util.concurrent.atomic.AtomicInteger;
import java.util.concurrent.atomic.LongAdder;

public class Seckill {
    static final AtomicInteger stock = new AtomicInteger(100);
    static final Set<String> ordered = ConcurrentHashMap.newKeySet();
    static final LongAdder success = new LongAdder();
    static final LongAdder rejected = new LongAdder();

    static void buy(String userId) {
        if (!ordered.add(userId)) {
            rejected.increment();
            return;
        }
        while (true) {
            int cur = stock.get();
            if (cur <= 0) {
                rejected.increment();
                return;
            }
            if (stock.compareAndSet(cur, cur - 1)) {
                success.increment();
                return;
            }
        }
    }

    public static void main(String[] args) throws Exception {
        try (var pool = Executors.newVirtualThreadPerTaskExecutor()) {
            for (int i = 0; i < 1000; i++) {
                String uid = "u" + (i % 200);
                pool.submit(() -> buy(uid));
            }
        }
        System.out.println("success = " + success.sum());
        System.out.println("rejected = " + rejected.sum());
        System.out.println("remain = " + stock.get());
    }
}
```

运行结果：

```
success = 100
rejected = 900
remain = 0
```

逐段解释：`ordered.add` 是原子操作，同一用户只成功一次；CAS 循环保证库存不会扣成负数；虚拟线程让 1000 个任务几乎零成本并发，但它只降低等待成本，不解决数据库压力。

## 完整示例二：真实项目场景

生产环境把扣减放到 Redis/Tair 的 Lua 脚本中保证原子性：

```lua
local stock = tonumber(redis.call("get", KEYS[1]))
if stock == nil then return -1 end
if stock < tonumber(ARGV[1]) then return 0 end
if redis.call("sismember", KEYS[1] .. ":users", ARGV[2]) == 1 then return 2 end
redis.call("decrby", KEYS[1], ARGV[1])
redis.call("sadd", KEYS[1] .. ":users", ARGV[2])
return 1
```

容量侧由 Kubernetes 1.30 以上的 HPA 按 QPS 自动扩缩副本，大促前预热到目标水位，避免冷启动。

与示例一的区别：示例一验证「并发扣减不超卖」；示例二把问题拆成三层——网关限流保护入口，Lua 保证原子与幂等，HPA 承接容量。只限流会浪费容量，只扩容会让数据库先挂。

## 版本演进与差异对比

| 阶段 | 时间 | 关键变化 | 是否推荐 |
|---|---|---|---|
| 单体加机器 | 2009-2010 | LAMP 与单体 Java，靠堆机器 | 否 |
| 服务化 | 2011-2015 | Dubbo 拆分、读写分离、CDN 预热 | 部分保留 |
| 单元化 | 2016-2019 | 同城到异地多活，按 UID 路由 | 推荐 |
| 全面上云 | 2020-2023 | 核心链路全上云，分钟级弹性 | 推荐 |
| 云原生加 AI | 2024-2026 | 秒级弹性、虚拟线程、容量预测 | 当前主流 |

旧写法（先查后改，必然超卖）：

```java
int stock = queryStock(skuId);
if (stock > 0) {
    updateStock(skuId, stock - 1);
}
```

新写法（Lua 原子扣减）：

```lua
local stock = tonumber(redis.call("get", KEYS[1]))
if stock and stock > 0 then
  redis.call("decr", KEYS[1])
  return 1
end
return 0
```

## 常见误区与自测

**误区一：机器够多就能扛住**
错误理解：容量问题就是钱的问题，扩容十倍就行。
为什么错：数据库连接数、Redis 单分片 QPS、MQ 单分区吞吐都有硬上限，加实例只会把压力更集中地打到单点。
正确理解：先静态化和缓存挡流量，再削峰，最后扩容。
错误做法：只给应用加副本，数据库仍是单主。
正确做法：应用扩容、缓存分片、队列削峰、分库分表同步推进。

**误区二：更新数据库再更新缓存就一致**
错误理解：写完库顺手写缓存，数据总是一致。
为什么错：并发写请求的「写库—写缓存」顺序可能交错，缓存留下旧值；写缓存失败还会造成长期脏数据。
正确理解：优先删除缓存，配合延迟双删或订阅 binlog 失效，并设 TTL 兜底。
错误代码：`repository.update(order); cache.put(id, order);`
正确代码：`repository.update(order); cache.delete(id);` 提交后再延迟删一次。

**误区三：降级方案等出事再决定**
错误理解：值班同学经验丰富，临时关几个功能就行。
为什么错：故障时最缺时间，容易误关核心链路，且没人知道开关在哪。
正确理解：开关提前配置、提前演练，明确谁有权按、影响什么。
错误做法：降级逻辑写死在代码里，改一次要发版。
正确做法：开关放 Nacos，支持按机房和用户比例灰度。

**误区四：MQ 削峰不需要幂等**
错误理解：消息只投一次，消费一次就够。
为什么错：RocketMQ 保证至少一次投递，网络抖动、重启、重平衡都会重复消费。
正确理解：消费端必须按业务唯一键幂等。
错误代码：`public void onMessage(Msg m) { orderService.create(m); }`
正确代码：先 `dedupRepository.tryLock(m.getBizNo())`，成功再创建。

## 自测/面试问题及简答

**Q1：双 11 峰值看哪些指标？**
A：支付 QPS、订单 TPS、详情页 PV。支付 QPS 最高，订单 TPS 受库存和数据库限制。

**Q2：秒杀为什么要用消息队列？**
A：把接收和处理解耦，消费端按数据库能力匀速拉取，超量请求排队或快速拒绝，避免线程池被打满。

**Q3：Redis 预扣后数据库怎么一致？**
A：数据库条件更新兜底，影响行数为 0 说明预扣有误，回滚 Redis 并告警；定时对账修复差异。

**Q4：单元化解决什么问题？**
A：缩小故障爆炸半径并降低跨机房延迟，代价是跨单元统计变复杂。

**Q5：全链路压测和普通压测的区别？**
A：全链路按真实比例构造流量、走完整调用链、用影子表隔离数据，能暴露下游依赖和锁竞争。

**Q6：缓存击穿、穿透、雪崩怎么防？**
A：击穿用互斥锁或逻辑过期，穿透用布隆过滤器或空值缓存，雪崩用随机 TTL、多级缓存和熔断。

**Q7：Sentinel 限流和熔断的区别？**
A：限流主动控制入口速率；熔断在下游慢调用或异常比例超阈值时快速失败，之后半开试探。

**Q8：为什么要容量预热？**
A：扩容要调度、拉镜像、启动 JVM、预热缓存和连接池，冷启动实例最初几十秒性能很差。

**Q9：虚拟线程能解决大促并发吗？**
A：只能降低线程等待成本，数据库连接池和下游处理能力仍是瓶颈，必须配合限流和连接池上限。

**Q10：值班手册应包含什么？**
A：容量水位、链路拓扑、降级清单、应急预案、回滚步骤、联系人和演练记录。

', version = version + 1 WHERE knowledge_point_id = 1503;

UPDATE knowledge_card SET content = '## 零基础导读

### 前置知识
需要数据库事务的 ACID、Spring 的 `@Transactional`、微服务拆分动机，以及 CAP 与 BASE。如果不清楚本地事务为什么跨服务失效，先看「数据库事务」和「微服务拆分」两张卡。

**概念地图**
- 分布式事务
  - 理论：ACID、CAP、BASE、刚性与柔性
  - 强一致：XA/2PC、3PC、全局锁
  - 柔性：TCC、Saga、AT、事务消息、本地消息表
  - 工程：幂等、空回滚、悬挂、对账
  - 产品：Seata、RocketMQ、蚂蚁 GTS

### 学完能做什么
能判断跨服务场景该用哪种事务模式，写出带幂等和空回滚防护的 TCC 接口，解释 AT 的 undo log 与全局锁的配合。

## 一句话理解

**生活化类比**：搬家要同时把沙发、冰箱、钢琴运到新家，三辆车都成功才算搬完。TCC 是每辆车先预约装卸时间，全部预约成功才真正搬，有一辆失败就取消所有预约；事务消息则是先公告计划，确认都出发再通知物业。

**技术定义**：分布式事务是一个业务操作跨越多个服务或数据源时，仍保证整体成功或整体失败（或最终一致）的技术方案，分为刚性事务和柔性事务。

## 为什么需要它

### 出现背景
单体应用里下单、扣库存、写订单都在同一个库，一个 `@Transactional` 就能保证原子性。微服务拆分后，订单库、库存库、账户库在不同数据库甚至不同机房。

### 不这样做会有什么痛点
1. **少卖与超卖**：库存扣了订单没生成，显示无货但实际有货。
2. **资金差错**：扣款成功但积分失败，用户投诉；反向则公司资损。
3. **状态不一致**：订单已支付但履约单未创建，仓库不知道该发货。
4. **人工对账**：没有自动补偿，只能 T+1 对账修单，量大时覆盖不了。

## 核心概念逐个讲

**1. CAP 与 BASE**
是什么：CAP 三者不可同时满足；BASE 是基本可用、软状态、最终一致。
生活例子：网络断了，只能在「能转账」和「账目绝对正确」之间取舍。
实际长什么样：交易系统选 AP，靠对账和补偿达到最终一致。

**2. XA 与 2PC**
是什么：协调者先问所有参与者能否提交，全部同意后再提交。
生活例子：婚礼前先问双方父母，全部同意才办酒席。
实际长什么样：prepare 阶段锁资源，协调者宕机会让参与者长时间挂起。

**3. TCC**
是什么：Try 预留、Confirm 确认、Cancel 释放，三个方法由业务实现。
生活例子：订酒店先冻结额度，入住扣款，取消解冻。
实际长什么样：账户表加 frozen 字段，Try 转账到冻结，Confirm 扣冻结，Cancel 退回。

**4. Saga**
是什么：长流程拆成一串本地事务，每个配补偿，失败时逆序补偿。
生活例子：旅行套餐订机票、酒店、租车，租车失败就退前两个。
实际长什么样：状态机驱动，每步记录状态，补偿失败要重试或人工介入。

**5. AT**
是什么：Seata 拦截 SQL，把前后镜像写进 undo_log，回滚时生成反向 SQL。
生活例子：每次改动拍照留底，出问题照照片还原。
实际长什么样：业务只加 `@GlobalTransactional`，提交前注册分支并申请全局锁。

**6. 事务消息与本地消息表**
是什么：事务消息先用半消息隐藏，本地事务成功后再提交，未知状态由 Broker 回查；本地消息表把业务和消息写在同一事务，再定时投递。
生活例子：先贴好快递单放驿站，确认发货才通知取件。
实际长什么样：订单落库后提交半消息，库存服务消费；本地消息表由定时任务扫表投递。

**7. 幂等、空回滚、悬挂**
是什么：幂等是重复执行结果不变；空回滚是 Cancel 先于 Try；悬挂是 Cancel 后 Try 才到，资源被永久冻结。
生活例子：退票请求先到、订票后到，不能先退一张不存在的票。
实际长什么样：事务控制表记录状态，Cancel 前判断 Try 是否存在，Try 前判断是否已 Cancel。

## 它是怎么工作的

以 Seata AT 下单扣库存为例：

1. 订单服务开启全局事务，TC 生成 XID 并通过 RPC 透传。
2. 订单服务本地插入，向 TC 注册分支拿到 branchId。
3. 库存服务识别 XID 加入同一事务，执行更新，Seata 拦截 SQL 并写 undo_log。
4. 本地提交前申请全局锁，锁住被修改的行。
5. 全部成功则通知提交、删 undo_log；任一失败则反向 SQL 回滚。

```
订单服务
  → TC 开启全局事务（XID）
  → 本地插入 + 注册分支
  → RPC 库存服务（透传 XID）
      → 注册分支 + 写 undo_log + 申请全局锁
  → 成功：提交并删 undo_log
  → 失败：反向 SQL 回滚
```

## 完整示例一：最小可运行

用纯 Java 模拟 TCC 的 Try、Confirm、Cancel。保存为 `TccDemo.java` 后 `java TccDemo.java`。

```java
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

public class TccDemo {

    // 数组第 0 位是可用余额，第 1 位是冻结金额
    static final Map<String, long[]> DB = new ConcurrentHashMap<>();

    static boolean tryFreeze(String id, long amount) {
        long[] a = DB.get(id);
        synchronized (a) {
            if (a[0] < amount) {
                return false;
            }
            a[0] -= amount;
            a[1] += amount;
            return true;
        }
    }

    static void confirm(String id, long amount) {
        long[] a = DB.get(id);
        synchronized (a) { a[1] -= amount; }
    }

    static void cancel(String id, long amount) {
        long[] a = DB.get(id);
        synchronized (a) { a[1] -= amount; a[0] += amount; }
    }

    public static void main(String[] args) {
        DB.put("A", new long[]{1000, 0});
        DB.put("B", new long[]{100, 0});

        boolean okA = tryFreeze("A", 300);
        boolean okB = tryFreeze("B", 300);
        if (okA && okB) {
            confirm("A", 300);
            confirm("B", 300);
            System.out.println("transfer success");
        } else {
            if (okA) cancel("A", 300);
            if (okB) cancel("B", 300);
            System.out.println("transfer failed, rolled back");
        }
        DB.forEach((k, v) -> System.out.printf("%s balance=%d frozen=%d%n", k, v[0], v[1]));
    }
}
```

运行结果：

```
transfer failed, rolled back
A balance=1000 frozen=0
B balance=100 frozen=0
```

逐段解释：Try 只冻结不动真实余额，保证可回滚；B 余额不足导致 Try 失败，A 的冻结被 Cancel 释放。

## 完整示例二：真实项目场景

Seata 2.x 与 Spring Boot 3.5.x 集成，配置已从 file.conf 收敛到 application.yml：

```yaml
seata:
  tx-service-group: trade_tx_group
  registry:
    type: nacos
    nacos:
      server-addr: nacos-headless:8848
      namespace: prod
```

业务侧只加一个注解，异常必须抛出才会回滚：

```java
@GlobalTransactional(timeoutMills = 30000, name = "create-order")
public void createOrder(CreateOrderCmd cmd) {
    orderRepository.insert(cmd.toOrder());
    inventoryClient.deduct(cmd.getSkuId(), cmd.getCount());
    accountClient.debit(cmd.getUserId(), cmd.getAmount());
}
```

与示例一的区别：示例一只演示 TCC 状态机；示例二展示真实工程——TC 独立部署并注册到 Nacos、分支通过 RPC 透传 XID 自动加入、异常必须外抛。超时 30 秒。

## 版本演进与差异对比

| 方案 | 时间 | 关键变化 | 是否推荐 |
|---|---|---|---|
| XA / 2PC | 1990s | 强一致、锁资源久、协调者单点 | 低并发场景 |
| TCC | 2013 前后 | 业务补偿、性能好、侵入大 | 资金核心链路 |
| Saga | 2015 前后 | 长流程友好、无隔离 | 跨公司长流程 |
| AT | Seata 1.x | 自动 undo log、业务零侵入 | 多数关系型场景 |
| 事务消息 | RocketMQ 4.x | 半消息加回查、最终一致 | 异步解耦 |
| Seata 2.x | 2023-2026 | TC 支持 Raft、适配 Spring Boot 3 | 当前主流 |

旧写法（1.x 的 registry.conf）：

```hocon
registry {
  type = "nacos"
  nacos { serverAddr = "127.0.0.1:8848" }
}
```

新写法（2.x 统一到 application.yml）：

```yaml
seata:
  registry:
    type: nacos
    nacos:
      server-addr: nacos:8848
```

## 常见误区与自测

**误区一：AT 零侵入，任何场景都能用**
错误理解：加个注解就万事大吉。
为什么错：AT 依赖 SQL 解析生成反向语句，批量多表更新和存储过程支持有限，全局锁在高并发下是瓶颈。
正确理解：AT 适合单表增删改，复杂场景用 TCC 或事务消息。
错误代码：`@GlobalTransactional` 包住批量多表更新。
正确代码：只包单表、可解析的更新。

**误区二：TCC 的 Cancel 不用幂等**
错误理解：Cancel 调用一次就回滚一次。
为什么错：网络重试和 TC 重复通知会让 Cancel 多次执行，重复解冻会把余额加多；Cancel 先到还会空回滚。
正确理解：Cancel 必须幂等并判断 Try 是否存在，Try 也要判断是否已 Cancel。
错误代码：`cancel` 直接 `frozen -= amount; balance += amount;`
正确代码：先查事务控制表，已处理直接返回，Try 不存在则标记空回滚。

**误区三：用了事务消息就自动幂等**
错误理解：消息只投一次，消费一次就够。
为什么错：RocketMQ 是至少一次投递，消费超时、重平衡、Broker 重投都会重复消费。
正确理解：消费端必须按业务唯一键幂等。
错误代码：直接 `inventoryService.deduct(...)`。
正确代码：先 `dedupService.firstTime(msgId)`，再扣减。

**误区四：全局事务超时越长越安全**
错误理解：超时越长，业务越不容易被误回滚。
为什么错：事务期间行锁和 undo log 一直被占用，超时越长，锁等待和回滚积压越严重。
正确理解：按 P99 耗时设定，通常 30 秒内，超时后由补偿和对账兜底。
错误做法：`timeoutMills = 600000`。
正确做法：`timeoutMills = 30000`。

## 自测/面试问题及简答

**Q1：为什么微服务下本地事务失效？**
A：本地事务只保证单个数据库连接的原子性，跨服务有多个资源管理器，`@Transactional` 管不到另一个服务。

**Q2：2PC 的 prepare 为什么要锁资源？**
A：保证提交前数据不被修改，代价是协调者故障时资源长时间无法释放。

**Q3：TCC 的 Try 为什么不能直接扣余额？**
A：Try 只是预留，业务可能失败，直接扣款会让用户看到错误余额。

**Q4：Saga 和 TCC 的核心区别？**
A：TCC 有资源预留、隔离性好但侵入大；Saga 无预留、靠补偿，适合长流程。

**Q5：AT 的全局锁和行锁有什么区别？**
A：行锁在本地事务提交即释放；全局锁由 TC 管理。

**Q6：事务消息的回查解决什么问题？**
A：解决本地事务成功但消息提交失败，或生产者宕机导致 Broker 不知道是否该投递的问题。

**Q7：空回滚和悬挂怎么防？**
A：用事务控制表记录状态，Cancel 前判断 Try 是否存在，Try 前判断是否已 Cancel，所有操作幂等。

**Q8：资金类业务为什么偏好 TCC？**
A：Try 明确冻结资源，Confirm 和 Cancel 语义清晰，便于对账审计；AT 依赖 SQL 解析，复杂账务风险高。

**Q9：对账系统的作用？**
A：柔性事务在极端故障下仍可能不一致，对账按业务主键比对流水，自动补单或冲正。

**Q10：跨境支付该怎么组合方案？**
A：核心账务用 TCC，跨机构通知用事务消息，清结算长流程用 Saga，全链路配对账。

', version = version + 1 WHERE knowledge_point_id = 1504;

UPDATE knowledge_card SET content = '## 零基础导读

### 前置知识
需要 Java 17 以上、Maven 或 Gradle、Spring Boot 基础，知道 RPC、消息队列、注册中心、限流熔断分别解决什么问题。没接触过中间件的，先看「微服务基础」和「消息队列入门」两张卡。

**概念地图**
- 阿里巴巴开源技术栈
  - 服务与通信
    - Apache Dubbo 3.x（RPC）
    - Nacos 2.x（注册与配置）
    - Sentinel（限流熔断）
    - Seata 2.x（分布式事务）
  - 消息与数据
    - Apache RocketMQ 5.x
    - Canal（增量订阅）
    - DataX（离线同步）
    - Flink（阿里贡献 Blink）
  - 数据库与连接池
    - Druid
    - OceanBase 开源版
    - PolarDB-X 开源版
  - 诊断与工具
    - Arthas
    - ChaosBlade
    - FastExcel（原 EasyExcel）
    - JetCache、TTL、COLA

### 学完能做什么
能说清每个组件替代了什么轮子、在链路中的位置、什么规模该用；能在 pom 里正确对齐 BOM，避免版本冲突。

## 一句话理解

**生活化类比**：阿里巴巴把内部用了十年的工具擦干净放到公共工具墙上，谁都能取。锤子、螺丝刀、电钻各有用途，但拿电钻拧小螺丝只会把板子打穿。

**技术定义**：阿里巴巴开源技术栈是围绕微服务、消息、数据同步、诊断治理形成的一组 Apache 顶级项目与社区项目，多数源于内部双 11 场景，特点是高吞吐、强一致和可运维。

## 为什么需要它

### 出现背景
2009 年去 IOE 后，阿里用开源软件替换商业中间件，但 MySQL 分库分表、服务治理、消息堆积等场景没有现成方案，内部自研后于 2011 年起陆续开源，RocketMQ、Dubbo 先后进入 Apache 基金会。

### 不这样做会有什么痛点
1. **重复造轮子**：每家公司都写一套注册中心和限流器，质量参差。
2. **黑盒风险**：商业中间件出问题只能等厂商，无法看源码定位。
3. **成本高**：按节点收费的授权模式在弹性扩缩容下费用失控。
4. **生态割裂**：自研组件没有社区，招不到会维护的人。

## 核心概念逐个讲

**1. Apache Dubbo 3.x**
是什么：Java RPC 框架，3.x 主打 Triple 协议（基于 HTTP/2）和应用级服务发现。
生活例子：给远程同事打电话，不用知道他在哪个工位，只要知道他的工号。
实际长什么样：接口加 `@DubboService` 暴露，消费方 `@DubboReference` 注入，注册中心用 Nacos。

**2. Nacos 2.x**
是什么：注册中心加配置中心，2.x 用 gRPC 长连接替代 HTTP 短轮询。
生活例子：公司通讯录加公告栏，人员变动和制度更新都从这里同步。
实际长什么样：`spring.cloud.nacos.discovery.server-addr` 与 `config.server-addr` 指向同一集群，支持命名空间隔离环境。

**3. Sentinel**
是什么：流量治理组件，提供限流、熔断、热点参数限流和系统自适应保护。
生活例子：地铁站限流栏杆，站台满了就分批放人，而不是让人挤上不去。
实际长什么样：QPS 阈值按资源名配置，规则可持久化到 Nacos，控制台实时看通过和拒绝数。

**4. Seata 2.x**
是什么：分布式事务框架，提供 AT、TCC、Saga、XA 四种模式。
生活例子：几个人凑钱吃饭，先各自确认能出多少，再统一买单。
实际长什么样：TC 独立部署，业务方加 `@GlobalTransactional`，AT 模式自动写 undo_log。

**5. Apache RocketMQ 5.x**
是什么：消息中间件，5.x 引入 Proxy 层，支持 gRPC 多语言客户端、定时与延迟消息、事务消息。
生活例子：快递驿站，寄件人放下就走，收件人按需来取。
实际长什么样：NameServer 集群加 Broker 主从，生产组发送，消费组按 Tag 过滤。

**6. 数据链路：Canal、DataX、Flink**
是什么：Canal 订阅 MySQL binlog 做增量，DataX 做异构离线同步，Flink 做流批一体计算。
生活例子：Canal 是抄表员，DataX 是搬家货车，Flink 是流水线加工厂。
实际长什么样：Canal 投递到 RocketMQ，Flink 消费后写 Tair 和 Lindorm，DataX 每天全量对账。

**7. 诊断与效率工具**
是什么：Arthas 在线诊断，ChaosBlade 注入故障，FastExcel 流式读写 Excel，JetCache 两级缓存，TTL 解决线程池变量传递，COLA 提供分层架构。
生活例子：Arthas 是听诊器，ChaosBlade 是消防演习，FastExcel 是流水线打包机。
实际长什么样：线上执行 `trace` 定位慢方法，压测时用 ChaosBlade 模拟下游超时，百万行报表边读边写。

## 它是怎么工作的

以一次下单请求串起开源组件：

1. 请求经网关进入，Sentinel 按 QPS 放行或拒绝。
2. 订单服务通过 Dubbo3 调用库存服务，注册信息来自 Nacos。
3. 库存扣减与订单落库由 Seata 全局事务保证一致。
4. 下单成功发 RocketMQ 消息，履约和积分异步消费。
5. Canal 把订单变更同步到检索集群，Flink 更新实时大屏。
6. 出现慢调用时 Arthas 挂载进程，ChaosBlade 演练下游故障。

```
用户请求
  → 网关（Sentinel 限流）
  → 订单服务（Dubbo3）
      → Nacos（服务发现）
      → 库存服务（Seata 全局事务）
  → RocketMQ（履约 / 积分）
  → Canal → 检索集群
  → Flink → Tair / Lindorm
```

## 完整示例一：最小可运行

下面用 30 行模拟 Sentinel 的滑动窗口限流，不依赖任何第三方包，保存为 `SentinelLite.java` 后直接运行。

```java
import java.util.ArrayDeque;
import java.util.Deque;

public class SentinelLite {
    static final int LIMIT = 3;
    static final long WINDOW_MS = 1000;
    static final Deque<Long> PASSED = new ArrayDeque<>();

    static synchronized boolean tryPass(long now) {
        while (!PASSED.isEmpty() && now - PASSED.peekFirst() >= WINDOW_MS) {
            PASSED.pollFirst();
        }
        if (PASSED.size() >= LIMIT) {
            return false;
        }
        PASSED.addLast(now);
        return true;
    }

    public static void main(String[] args) {
        for (int i = 0; i < 5; i++) {
            long now = i * 100L;
            System.out.printf("t=%dms pass=%s%n", now, tryPass(now));
        }
        System.out.printf("t=1100ms pass=%s%n", tryPass(1100));
    }
}
```

运行结果：

```
t=0ms pass=true
t=100ms pass=true
t=200ms pass=true
t=300ms pass=false
t=400ms pass=false
t=1100ms pass=true
```

逐段解释：队列保存窗口内通过的时间戳，进入前先剔除过期记录；达到阈值直接拒绝；1100ms 时 0ms 与 100ms 已滑出窗口，重新放行。

## 完整示例二：真实项目场景

生产项目先用 BOM 锁定版本，再引入 starter，避免 Dubbo、Nacos、Sentinel 各自带不同版本的依赖：

```yaml
dubbo:
  protocol:
    name: tri
    port: 50051
  registry:
    address: nacos://nacos-headless:8848
  consumer:
    timeout: 800
    retries: 0
spring:
  cloud:
    nacos:
      discovery:
        server-addr: nacos-headless:8848
      config:
        server-addr: nacos-headless:8848
    sentinel:
      transport:
        dashboard: sentinel-dashboard:8858
rocketmq:
  name-server: rmq-nameserver:9876
```

与示例一的区别：示例一用内存队列讲算法；示例二每个参数都对应生产语义——写接口 `retries: 0` 防重复扣款，Triple 协议走 HTTP/2 多路复用，Sentinel 规则可持久化到 Nacos。

## 版本演进与差异对比

| 组件 | 旧版本 | 当前版本 | 关键变化 |
|---|---|---|---|
| Dubbo | 2.7 | 3.3.x | Triple 协议、应用级服务发现 |
| RocketMQ | 4.x | 5.x | Proxy、gRPC 客户端、定时消息 |
| Nacos | 1.x | 2.x | gRPC 长连接、推送更快 |
| Seata | 1.x | 2.x | TC Raft、适配 Spring Boot 3 |

旧写法（Dubbo 2.7 XML 加 ZooKeeper）：

```xml
<dubbo:registry address="zookeeper://127.0.0.1:2181"/>
<dubbo:service interface="com.demo.UserService" ref="userService"/>
```

新写法（Dubbo 3.x 注解加 Nacos）：

```java
@DubboService
public class UserServiceImpl implements UserService {
}
```

XML 时代服务粒度是接口级，注册中心压力大；3.x 默认应用级发现，注册数据量下降一个数量级，配合 Nacos 2.x 长连接推送。

## 常见误区与自测

**误区一：开源组件版本越新越好**
错误理解：看到新版本就升级。
为什么错：Dubbo、Spring Cloud Alibaba、Spring Boot 三者有严格对应关系，跨版本混搭会出现类找不到或协议不兼容。
正确理解：先查官方版本说明，再用 BOM 锁定。
错误做法：`dubbo-spring-boot-starter` 不写版本。
正确做法：import BOM 后省略 starter 版本。

**误区二：Nacos 只是注册中心**
错误理解：和 Eureka 一样只做服务发现。
为什么错：Nacos 同时提供配置管理、命名空间、分组和灰度推送，2.x 还支持长连接。
正确理解：注册与配置可以共用一个集群，但要按命名空间隔离环境。
错误配置：所有环境共用 `public` 命名空间。
正确配置：`namespace: prod-trade`。

**误区三：用了 RocketMQ 事务消息就不会丢消息**
错误理解：事务消息保证消息一定被消费。
为什么错：事务消息只保证本地事务与发送的最终一致，消费端仍可能重复或失败。
正确理解：消费端必须幂等，并配置重试与死信队列。
错误代码：消费逻辑直接扣库存。
正确代码：按消息业务键去重后再扣减。

**误区四：Arthas 只能本地调试**
错误理解：线上不能用，怕拖垮进程。
为什么错：Arthas 通过 attach 挂载，`watch`、`trace`、`ognl` 都支持采样和条件过滤。
正确理解：生产可用，但要限制命令范围并记录审计。
错误做法：无条件下 `trace` 全量方法。
正确做法：加 `-n 5` 和条件表达式，采完立即 `stop`。

## 自测/面试问题及简答

**Q1：Dubbo3 为什么引入 Triple 协议？**
A：Triple 基于 HTTP/2，可穿透网关和 Service Mesh，支持多路复用与流式调用，同时兼容 gRPC。

**Q2：应用级服务发现解决了什么问题？**
A：接口级注册在服务多、实例多时数据量爆炸；应用级按应用注册，注册中心压力和推送延迟大幅下降。

**Q3：Nacos 2.x 为什么比 1.x 快？**
A：1.x 用 HTTP 短轮询加 UDP 推送，2.x 改用 gRPC 长连接，变更实时推送。

**Q4：Sentinel 和 Hystrix 的区别？**
A：Hystrix 以线程池隔离为主，已停止维护；Sentinel 用滑动窗口统计，支持限流、熔断、热点和系统自适应。

**Q5：Seata 的 AT 模式靠什么回滚？**
A：拦截 SQL 记录前后镜像到 undo_log，回滚时生成反向 SQL。

**Q6：RocketMQ 5.x 的 Proxy 层有什么用？**
A：把协议适配和存储解耦，支持 gRPC 多语言客户端，弹性扩缩容更简单。

**Q7：Canal 和 DataX 怎么配合？**
A：Canal 做增量订阅，DataX 做全量同步，先全量后增量，再用对账任务校验一致性。

**Q8：FastExcel 和 EasyExcel 是什么关系？**
A：FastExcel 是 EasyExcel 的社区延续，原项目 2024 年停止维护，API 基本兼容。

**Q9：什么场景不该用 Dubbo？**
A：对外开放、跨语言且调用量不大的场景，用 REST 或 gRPC 更简单，Dubbo 更适合内部高频调用。

**Q10：如何评估一个开源组件能否上生产？**
A：看社区活跃度、版本节奏、是否进入 Apache 基金会，以及能否自己兜底排障。

', version = version + 1 WHERE knowledge_point_id = 1505;

UPDATE knowledge_card SET content = '## 零基础导读

### 前置知识
需要 Spring Boot、微服务拆分、DDD 基础，理解「能力」和「业务」的区别，最好参与过一次多团队协作的项目。纯技术视角看中台会得出错误结论，因为它同时是组织问题。

**概念地图**
- 中台体系
  - 业务中台
    - 用户中心、商品中心、交易中心
    - 营销中心、履约中心
  - 数据中台
    - OneID、OneData、OneService
    - 指标平台、标签体系
  - 技术中台
    - 中间件、云原生底座
    - 研发效能、可观测
  - 组织中台
    - 共享服务部、SLA、内部结算
  - 方法论
    - DDD 限界上下文
    - 平台工程、能力度量

### 学完能做什么
能判断哪些能力值得沉淀、按什么边界拆分、如何用 SLA 和复用率证明价值，也能解释中台为什么会被拆。

## 一句话理解

**生活化类比**：中台像中央厨房。各门店不用自己买菜切菜，中央厨房统一采购、净菜、配送；但门店如果连口味都要中央厨房拍板，出新菜就会慢得离谱。

**技术定义**：中台是把多条业务线共用的业务能力、数据能力和技术能力沉淀为可复用服务，通过标准接口、SLA 和计量机制向前台交付的组织与技术共同体。

## 为什么需要它

### 出现背景
2015 年阿里提出「大中台、小前台」，把用户、商品、交易、营销等能力从淘宝天猫抽出来共享；2018 年数据中台成为热词；2021 年后因排期瓶颈开始拆中台；2023 年组织演变为「1+6+N」。

### 不这样做会有什么痛点
1. **重复建设**：三条业务线各做一套会员，规则改三次。
2. **口径不一**：同一个「活跃用户」在三个报表里有三个数。
3. **创新变慢**：新业务排队等中台排期，上线以季度计。
4. **成本失控**：每个业务按自己峰值买资源，整体利用率不足 15%。

## 核心概念逐个讲

**1. 业务中台**
是什么：把用户、商品、交易、营销、履约等通用业务能力做成共享服务，前台只做场景编排。
生活例子：中央厨房统一洗菜切菜，门店负责调味和摆盘。
实际长什么样：用户中心提供注册、认证、画像查询，电商和本地生活都通过 RPC 调用同一套接口。

**2. 数据中台**
是什么：把分散数据按统一模型加工成指标、标签和服务，核心是 OneID、OneData、OneService。
生活例子：全家共用一本账，谁都能查到同一个「本月支出」。
实际长什么样：埋点进 MaxCompute，Flink 实时清洗，指标平台对外提供统一口径的 API。

**3. 技术中台**
是什么：中间件、云原生底座、研发流水线和可观测能力的集合。
生活例子：写字楼统一提供水电、电梯和物业，公司不用自己盖电站。
实际长什么样：ACK 加 Nacos、RocketMQ、Sentinel，业务团队只写代码和声明式配置。

**4. 组织中台**
是什么：共享服务团队用 SLA、工单和内部结算向业务方交付能力。
生活例子：物业公司收了物业费就要保证电梯 99.9% 可用。
实际长什么样：能力有 owner、有版本、有可用性承诺，调用量按内部价结算。

**5. DDD 与中台边界**
是什么：用限界上下文划分领域边界，再决定哪些上下文沉淀为中台能力。
生活例子：先划清各家的院墙，再决定哪段路修成公共马路。
实际长什么样：商品上下文管 SPU 和 SKU，库存上下文管可售量，二者通过领域事件协作，而不是共用一个巨表。

**6. 中台与平台工程**
是什么：中台强调业务能力复用，平台工程强调把交付路径产品化，二者在 2024 年后逐渐融合。
生活例子：前者是共享菜谱，后者是共享厨房设备和出餐流程。
实际长什么样：能力以 starter 和二方库交付，配套脚手架、流水线和 SLO 看板。

## 它是怎么工作的

一个新业务接入中台的完整路径：

1. 业务建模，识别哪些能力是行业通用、哪些是场景特有。
2. 盘点现有能力，计算复用收益和改造成本。
3. 用 DDD 划定上下文，确定中台能力边界和版本策略。
4. 与中台团队签订 SLA、配额和降级方案。
5. 通过 api 包或 starter 接入，灰度发布并观察错误率。
6. 按调用量计量，季度复盘复用率和满意度，决定沉淀或下沉。

```
新业务
  → 业务建模（通用 / 特有）
  → 能力盘点（收益 vs 成本）
  → DDD 划边界
  → 签订 SLA / 配额 / 降级
  → api 包或 starter 接入
  → 灰度 → 计量 → 复盘
  → 继续沉淀 或 下沉回业务
```

## 完整示例一：最小可运行

用 30 行对比「各自建设」与「共享中台」的月度成本，保存为 `MiddlePlatformDemo.java` 后直接运行。

```java
import java.util.List;

public class MiddlePlatformDemo {
    record Biz(String name, long calls) {}

    static long siloCost(List<Biz> list) {
        return list.stream().mapToLong(b -> 200_000 + b.calls() / 1000 * 2).sum();
    }

    static long sharedCost(List<Biz> list) {
        long calls = list.stream().mapToLong(Biz::calls).sum();
        return 500_000 + calls / 1000 * 2;
    }

    public static void main(String[] args) {
        var list = List.of(
            new Biz("电商", 8_000_000),
            new Biz("本地生活", 3_000_000),
            new Biz("国际", 2_000_000));
        long silo = siloCost(list);
        long shared = sharedCost(list);
        System.out.printf("silo=%d shared=%d saved=%d%n", silo, shared, silo - shared);
        System.out.printf("reuse rate=%.1f%%%n", (silo - shared) * 100.0 / silo);
    }
}
```

运行结果：

```
silo=626000 shared=526000 saved=100000
reuse rate=16.0%
```

逐段解释：siloCost 给每条业务线算固定成本和按调用量计费；sharedCost 只收一份固定成本；输出显示共享后省 10 万，但复用率只有 16%，说明中台固定成本高，业务量不够时并不划算。

## 完整示例二：真实项目场景

生产中台能力通常以 starter 交付，业务方引入依赖即可获得客户端、默认配置和治理逻辑：

```java
@AutoConfiguration
@ConditionalOnClass(UserClient.class)
@EnableConfigurationProperties(UserCenterProperties.class)
public class UserCenterAutoConfiguration {

    @Bean
    @ConditionalOnMissingBean
    public UserClient userClient(UserCenterProperties props) {
        return new UserClient(props.getEndpoint(), props.getTimeout());
    }
}
```

```yaml
user-center:
  endpoint: user-center.prod:20880
  timeout: 300
  fallback: local-cache
```

与示例一的区别：示例一只算经济账；示例二把能力做成可插拔的二方库——业务方不关心连接和超时，升级 starter 即可获得新能力，同时保留本地缓存降级，中台故障不会拖垮前台。

## 版本演进与差异对比

| 阶段 | 时间 | 关键变化 | 结果 |
|---|---|---|---|
| 大中台 | 2015-2017 | 能力抽到共享事业部 | 复用提升，排期集中 |
| 数据中台 | 2018-2019 | 统一指标和标签 | 口径统一，建设过热 |
| 中台瓶颈 | 2020 | 前台创新受排期限制 | 开始反思 |
| 拆中台 | 2021-2022 | 能力下沉、业务自治 | 组织更灵活 |
| 1+6+N | 2023-2026 | 控股集团加六大业务集团 | 共享底座加业务自治 |

旧写法（业务直接依赖中台实现包）：

```xml
<dependency>
  <groupId>com.demo</groupId>
  <artifactId>user-center-all</artifactId>
  <version>2.3.0</version>
</dependency>
```

新写法（只依赖 api 包，实现通过 RPC 调用）：

```xml
<dependency>
  <groupId>com.demo</groupId>
  <artifactId>user-center-api</artifactId>
  <version>2.3.0</version>
</dependency>
```

依赖实现包会把中台的数据库和框架版本带进业务方，升级一次全站回归；只依赖 api 包，契约稳定，实现可独立演进。

## 常见误区与自测

**误区一：中台就是把微服务聚在一起**
错误理解：把用户、商品、交易服务放到一个部门就是中台。
为什么错：中台的核心是可复用能力和 SLA，不是部署位置；没有复用方和契约，只是换了个组织名字。
正确理解：先有多个业务方的共性需求，再有中台能力。
错误做法：把只服务一条业务线的服务挂牌为中台。
正确做法：统计调用方数量，至少两个业务线复用才沉淀。

**误区二：所有业务都必须接中台**
错误理解：不接中台就是重复建设。
为什么错：强推复用会让场景差异被硬塞进中台参数，接口越来越臃肿，创新被拖慢。
正确理解：通用能力复用，差异化能力留在前台。
错误设计：为每个业务在用户中心加 `bizType` 分支。
正确设计：通用认证留下，场景权益由前台编排。

**误区三：中台只做技术，不管组织**
错误理解：中台团队把接口发出去就完成任务。
为什么错：没有 SLA、配额和结算，中台既不对稳定性负责，也没有资源优先级。
正确理解：组织中台与技术中台必须同步建设。
错误做法：能力无 owner、无可用性指标。
正确做法：每个能力标明 owner、SLA 和调用配额。

**误区四：拆中台等于否定中台**
错误理解：1+6+N 说明中台失败了，应该全部推倒。
为什么错：拆掉的是过度集中的决策权，共用的云底座和中间件仍在复用。
正确理解：从「能力集中」转向「底座共享加业务自治」。
错误做法：六个集团各建一套中间件。
正确做法：共用云与中间件，业务能力各自演进。

## 自测/面试问题及简答

**Q1：中台和微服务的区别？**
A：微服务是架构风格，关注服务拆分与自治；中台是能力复用机制，关注多业务共享、SLA 和计量，两者可以叠加但不等价。

**Q2：什么能力适合沉淀到中台？**
A：多业务高频复用、规则相对稳定、复用收益大于协调成本的能力，例如认证、支付、商品基础模型。

**Q3：中台为什么容易变成瓶颈？**
A：需求集中到一个团队，排期按部门优先级分配，前台创新被迫等待；解法是能力下沉和平台化自助。

**Q4：数据中台的 OneID 解决什么问题？**
A：把同一用户在不同业务线的多个账号归一，支撑跨业务画像、推荐和风控。

**Q5：DDD 在中台建设中起什么作用？**
A：用限界上下文划清领域边界，避免把不相关模型塞进一个中心，边界清晰才谈得上复用。

**Q6：如何衡量中台价值？**
A：看复用率、接入成本、SLA 达成率、需求交付周期和单位调用成本，而不是看服务数量。

**Q7：中台能力为什么要版本化？**
A：多个业务方接入节奏不同，接口需要向后兼容，破坏性变更必须并行新版本再迁移。

**Q8：中台故障如何避免拖垮前台？**
A：消费方设置超时、熔断和本地缓存降级，中台按业务重要性分级限流。

**Q9：1+6+N 之后技术中台怎么变？**
A：从统一建设中台转为共享云底座，各集团自建业务能力，中间件和数据库仍统一采购与治理。

**Q10：小公司需要中台吗？**
A：通常不需要独立中台部门，但可以借鉴能力复用思想，用模块化和 starter 控制重复建设。

', version = version + 1 WHERE knowledge_point_id = 1506;

UPDATE knowledge_card SET content = '## 零基础导读

### 前置知识
需要关系型数据库基础（事务、隔离级别、索引、执行计划）、MySQL 常用语法，以及复制和主从切换的基本概念。没学过 LSM-Tree 不影响阅读，文中会解释。

**概念地图**
- OceanBase 4.x
  - 部署组件
    - OBServer（存储与计算）
    - OBProxy（路由）
    - OCP（运维平台）
  - 存储引擎
    - MemTable、SSTable
    - LSM-Tree、合并
  - 高可用
    - Paxos 多副本
    - 日志流、Leader 切换
  - 数据分布
    - 分区、Tablet
    - RootService
  - 多租户
    - 租户、资源单元、资源池
  - 事务
    - MVCC、GTS、两阶段提交
  - 兼容与迁移
    - MySQL 模式、Oracle 模式
    - OMS、OBLogProxy

### 学完能做什么
能画出 OceanBase 的写入链路，解释多数派提交、日志流和分区的关系，能判断一次迁移该先改哪里，而不是只会说「兼容 MySQL」。

## 一句话理解

**生活化类比**：OceanBase 像一栋共享办公楼。每家公司有独立门锁和水电表（租户），但共用电梯、消防和地基（存储与 Paxos 副本）；某层停电，整栋楼不会停摆。

**技术定义**：OceanBase 是原生分布式关系型数据库，采用 Shared-Nothing 架构，数据按分区打散，每个分区由 Paxos 维护多副本，单集群支持多租户和金融级强一致。

## 为什么需要它

### 出现背景
2009 年去 IOE，淘宝交易库写入触顶，分库分表的跨库事务和扩容成本极高。OceanBase 2010 年立项，2014 年支撑双 11，2021 年开源，现为 4.x。

### 不这样做会有什么痛点
1. **分库分表复杂**：路由、跨库 Join、分布式事务都要自己实现。
2. **扩容困难**：迁移数据要停写校验，低峰期也影响业务。
3. **容灾成本高**：主从复制 RPO 非零，切主可能丢数据。
4. **资源浪费**：每个业务独占实例，峰值后大量闲置。

## 核心概念逐个讲

**1. Paxos 多副本**
是什么：每个分区有多份副本，写入需多数派确认后才算成功。
生活例子：合同要三方签字，两方签了就算生效，一方缺席不影响。
实际长什么样：三副本分布在三个 Zone，挂一个 Zone 仍可写，RPO 为 0。

**2. LSM-Tree 存储**
是什么：写入先进 MemTable 和重做日志，写满后冻结并合并成 SSTable。
生活例子：当天流水先记便签，月底整理成账本。
实际长什么样：高频写入顺序写日志，后台合并消除重复版本。

**3. 分区与 Tablet**
是什么：大表按分区键切成 Tablet，它是 Paxos 复制单元，也是事务和负载均衡的最小单位。
生活例子：一本电话簿按姓氏拆成多册，每册独立复印三份。
实际长什么样：订单表按 user_id 哈希成 16 个分区，Leader 分散在不同 OBServer，OBProxy 按分区键路由。

**4. RootService 与 OBServer**
是什么：OBServer 是数据节点，RootService 负责调度、负载均衡和副本管理，通常由某个 OBServer 兼任。
生活例子：楼里每户自己过日子，物业统一安排维修和搬迁。
实际长什么样：扩容新机器后，RootService 自动迁移部分 Tablet 并补齐副本。

**5. 多租户与资源隔离**
是什么：一个集群可创建多个租户，每个租户像独立数据库，通过资源单元限制 CPU 和内存。
生活例子：一栋楼里的不同公司，各自有门禁和电表。
实际长什么样：交易租户 8 核 16G，报表租户 4 核 8G，互不抢占。

**6. GTS 与分布式事务**
是什么：全局时间戳服务给事务分配单调递增版本，跨分区事务用两阶段提交。
生活例子：全楼用同一个时钟，大家按同一顺序记录事件。
实际长什么样：本地事务拿快照版本，跨分区提交由协调者先写日志再提交。

**7. 兼容与迁移**
是什么：提供 MySQL 与 Oracle 兼容模式，配套 OMS 做全量加增量迁移，OBLogProxy 输出 binlog。
生活例子：新房保留旧家具的摆法，搬家后不用重新学走路。
实际长什么样：MySQL 应用改连接串即可跑，OMS 先全量后增量，再切换流量。

## 它是怎么工作的

以一笔订单写入为例：

1. 应用连接 OBProxy，SQL 带 user_id。
2. OBProxy 计算分区，定位到对应 Tablet 的 Leader。
3. Leader 写 MemTable 和重做日志，并并行发给两个 Follower。
4. 多数派持久化成功，Leader 返回提交成功。
5. MemTable 写满后冻结并后台合并成 SSTable；Leader 故障时 Paxos 选主，OBProxy 刷新路由。

```
应用
  → OBProxy（按分区键路由）
  → Tablet Leader（OBServer）
      ├→ MemTable + redo log
      ├→ Follower 副本（Paxos）
      └→ 多数派确认后返回
  → 后台合并（MemTable → SSTable）
  → Leader 故障：Paxos 选主 + 路由刷新
```

## 完整示例一：最小可运行

用 40 行模拟「三副本多数派写入加内存表刷盘」，保存为 `ObLite.java` 后直接运行。

```java
import java.util.List;

public class ObLite {
    static final List<String> REPLICAS = List.of("zone1", "zone2", "zone3");
    static final StringBuilder LEADER_LOG = new StringBuilder();
    static int memRows = 0;

    static boolean write(String row) {
        int ack = 0;
        for (String zone : REPLICAS) {
            if (zone.equals("zone3")) {
                System.out.println(zone + " offline, skip");
                continue;
            }
            ack++;
            System.out.println(zone + " append redo ok");
        }
        if (ack < 2) {
            return false;
        }
        LEADER_LOG.append(row).append(";");
        memRows++;
        return true;
    }

    static void minorFreeze() {
        System.out.println("memtable rows " + memRows + " -> sstable");
        memRows = 0;
    }

    public static void main(String[] args) {
        System.out.println("write1=" + write("order:1001"));
        System.out.println("write2=" + write("order:1002"));
        System.out.println("leader log=" + LEADER_LOG);
        minorFreeze();
        System.out.println("memtable rows=" + memRows);
    }
}
```

运行结果：

```
zone1 append redo ok
zone2 append redo ok
zone3 offline, skip
write1=true
zone1 append redo ok
zone2 append redo ok
zone3 offline, skip
write2=true
leader log=order:1001;order:1002;
memtable rows 2 -> sstable
memtable rows=0
```

逐段解释：zone3 离线但 zone1 与 zone2 满足多数派，写入仍成功；日志追加代表 redo 落盘；冻结后计数清零，模拟合并。

## 完整示例二：真实项目场景

生产接入通常只改连接串，指向 OBProxy 并使用租户账号，连接池参数按分区路由特性调整：

```yaml
spring:
  datasource:
    url: jdbc:mysql://obproxy:2883/trade?useSSL=false&rewriteBatchedStatements=true
    username: trade@trade_mysql
    password: ${DB_PASSWORD}
    hikari:
      maximum-pool-size: 32
      connection-timeout: 3000
```

建租户和分区表由 DBA 执行，关键是分区键与高频查询条件一致：

```sql
CREATE RESOURCE UNIT u_trade MAX_CPU 8, MEMORY_SIZE ''16G'';
CREATE TENANT trade_mysql RESOURCE_POOL_LIST = (''pool_trade''), PRIMARY_ZONE = ''zone1;zone2;zone3'';
CREATE TABLE orders (
  order_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  amount DECIMAL(12,2),
  PRIMARY KEY (order_id, user_id)
) PARTITION BY HASH(user_id) PARTITIONS 16;
```

与示例一的区别：示例一只演示多数派和内存表；示例二体现生产约束——账号带租户名、连接池不能过大、分区键要让订单查询落在单分区。

## 版本演进与差异对比

| 版本 | 时间 | 关键变化 | 适用场景 |
|---|---|---|---|
| 3.x | 2019-2021 | 分区级 Paxos、开源 | 通用分布式 |
| 4.x | 2022-2026 | 一体化架构、行列混存 | 当前主流 |

旧写法（应用层分库分表）：

```java
int shard = Math.floorMod(userId, 16);
DataSource ds = shardDataSources.get(shard);
```

新写法（数据库内分区）：

```sql
CREATE TABLE orders (
  order_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  PRIMARY KEY (order_id, user_id)
) PARTITION BY HASH(user_id) PARTITIONS 16;
```

应用分片要把路由、跨库事务、扩容全部自己实现；数据库分区由 RootService 统一调度，扩容时自动迁移 Tablet，业务代码不再感知分片。

## 常见误区与自测

**误区一：OceanBase 是 MySQL 的分支**
错误理解：兼容 MySQL 就是基于 MySQL 改的。
为什么错：OceanBase 是自研存储和事务引擎，只做协议与语法兼容，内部没有 InnoDB。
正确理解：兼容降低迁移成本，不代表实现相同。
错误做法：照搬 MySQL 参数。
正确做法：按租户资源和合并策略重新压测。

**误区二：三副本太浪费存储**
错误理解：一份数据存三份，成本是 MySQL 三倍。
为什么错：副本分摊读流量并承担容灾，高压缩比也降低单位成本。
正确理解：用副本换 RPO 为 0 和读扩展能力。
错误做法：为省钱只部署单副本。
正确做法：至少三副本分布在不同 Zone。

**误区三：分区键随便选**
错误理解：反正数据库会自动路由。
为什么错：分区键选错会导致跨分区事务、热点和全分区扫描。
正确理解：分区键要与高频查询一致，并保证数据均匀。
错误 SQL：按 `create_time` 分区却总按 `order_id` 查询。
正确做法：按 `user_id` 分区，主键带上 `user_id`。

**误区四：用了 OceanBase 就不用考虑大表**
错误理解：分布式数据库自动解决一切慢查询。
为什么错：单分区过大仍会触发合并慢、索引膨胀和迁移困难。
正确理解：分区数量和数据量要随业务增长规划。
错误做法：一张表只分 4 个分区还持续增长。
正确做法：按容量预估分区数，并监控单 Tablet 大小。

## 自测/面试问题及简答

**Q1：OceanBase 为什么能做到 RPO 为 0？**
A：写入需多数派副本持久化，切主时新 Leader 一定包含已提交日志。

**Q2：Paxos 和 Raft 的区别？**
A：两者都基于多数派，Raft 强 Leader 且易实现，Paxos 更通用；OceanBase 用 Paxos 做副本一致性。

**Q3：LSM-Tree 相比 B+ 树的取舍？**
A：LSM 顺序写吞吐高、压缩好，但读放大和合并开销大；B+ 树读稳定，随机写代价高。

**Q4：GTS 解决什么问题？**
A：为跨分区事务提供全局单调时间戳，保证快照一致和提交顺序。

**Q5：OBProxy 是单点吗？**
A：OBProxy 无状态，多实例部署在 SLB 后，故障时客户端重连即可。

**Q6：多租户如何隔离资源？**
A：用资源单元限定 CPU 和内存，租户不共享工作线程和内存池。

**Q7：日志流是什么？**
A：一组分区共享一套 Paxos 日志，减少副本和选举开销。

**Q8：合并会不会影响线上写入？**
A：合并是后台任务，增量合并加限流，不阻塞写入，但要关注 IO 与 CPU。

**Q9：跨分区事务性能如何？**
A：要走两阶段提交，延迟高于单分区，设计上应让事务落在单分区。

**Q10：OceanBase 和 PolarDB 怎么选？**
A：OceanBase 强在金融级多副本与多租户，PolarDB 强在云原生弹性，按容灾等级和运维能力选。

', version = version + 1 WHERE knowledge_point_id = 1507;

UPDATE knowledge_card SET content = '## 零基础导读

### 前置知识
需要 Java 与 Spring Boot 基础，了解倒排索引、TF-IDF、向量和余弦相似度，知道离线数仓与实时计算的分工。没接触过排序模型的，先理解「召回是海选，排序是决赛」。

**概念地图**
- 搜索与推荐
  - 搜索链路
    - 查询理解：分词、纠错、改写
    - 召回：倒排、向量、规则
    - 排序：粗排、精排
    - 业务规则：过滤、打散
  - 推荐链路
    - 多路召回
    - 粗排、精排、重排
  - 特征
    - 用户、物品、上下文
    - 实时特征、交叉特征
  - 模型
    - LR、GBDT、DIN、DIEN
    - 多目标、生成式推荐
  - 工程
    - OpenSearch、Tair、Flink
    - MaxCompute、PAI
  - 评估
    - AUC、GAUC、CTR、GMV
    - AB 实验

### 学完能做什么
能画出搜索和推荐的完整链路，解释每一层为什么存在、耗时预算怎么分配，能设计一次 AB 实验并判断指标是否可信。

## 一句话理解

**生活化类比**：搜索是顾客拿着清单问店员「有没有冬季外套」，推荐是店员看你逛了很久，主动递上一件搭配的围巾。前者要准确，后者要懂你。

**技术定义**：搜索是在用户显式查询下，从海量商品中完成查询理解、召回、排序和展示的检索系统；推荐是在无显式查询时，根据用户行为和物品特征预测偏好并排序的系统。

## 为什么需要它

### 出现背景
淘宝商品从百万级增长到十亿级，数据库 LIKE 查询在 2010 年前后彻底失效；用户又说不清自己想要什么，纯搜索无法覆盖闲逛场景，于是搜索与推荐逐渐共用召回、特征和排序底座。

### 不这样做会有什么痛点
1. **找不到**：关键词匹配不到同义词，冬季外套搜不到羽绒服。
2. **排不准**：只按销量排序，用户点进去就跳出。
3. **长尾浪费**：头部商品占满流量，新品没有曝光机会。
4. **体验下降**：重复推荐、标题党、已购商品反复出现。

## 核心概念逐个讲

**1. 倒排索引与 BM25**
是什么：倒排索引记录每个词出现在哪些文档，BM25 按词频、逆文档频率和文档长度打分。
生活例子：书末的索引页，按关键词直接翻到相关章节。
实际长什么样：OpenSearch 中 title 字段建倒排，查询「冬季 外套」按 BM25 返回相关性排序。

**2. 查询理解**
是什么：对用户输入做分词、纠错、同义词扩展、类目预测和意图识别。
生活例子：把「东天外套」自动纠正为「冬天外套」，并补上「羽绒服」。
实际长什么样：查询日志进模型，输出改写后的词序列和类目偏好，供召回使用。

**3. 多路召回**
是什么：同时用倒排、向量、图、规则等多条通路各取 TopK，再合并去重。
生活例子：招聘时同时看简历库、内推、猎头和竞品名单。
实际长什么样：倒排取 300 个、向量取 200 个、店铺关注取 100 个，合并后送粗排。

**4. 粗排、精排、重排**
是什么：粗排用轻量模型从千级压到百级，精排用复杂模型精细打分，重排处理多样性和业务规则。
生活例子：海选、复赛、决赛，越往后评委越专业，人数越少。
实际长什么样：粗排双塔算内积，精排 DIN 上百特征，重排做类目打散和广告插入。

**5. 特征实时化**
是什么：把点击、加购、库存等特征在秒级写入在线存储，供排序实时读取。
生活例子：顾客刚拿起商品，导购立刻知道他对什么感兴趣。
实际长什么样：Flink 消费行为流，聚合后写 Tair，排序服务按 userId 批量取特征。

**6. 向量召回与 ANN**
是什么：把查询和商品编码成向量，用 HNSW 或 IVF 近邻检索找语义相近的商品。
生活例子：不靠关键词，靠「感觉像」找同款。
实际长什么样：双塔模型离线产出商品向量，在线用查询向量做 ANN 检索。

**7. 冷启动与探索**
是什么：新用户、新商品没有行为数据，需要靠画像、内容相似和探索流量获取反馈。
生活例子：新店员先按顾客穿着推荐，再根据反应调整。
实际长什么样：新品给固定曝光池，用 Thompson 采样平衡探索与利用。

**8. 评估与 AB**
是什么：离线看 AUC、GAUC、Recall，在线看 CTR、CVR、GMV 和停留时长，用 AB 实验验证因果。
生活例子：模拟考分数高不代表高考考得好，最终要真考一次。
实际长什么样：分桶按 userId 哈希，实验组和对照组同时跑两周，看置信区间。

## 它是怎么工作的

以一次搜索请求为例：

1. 用户输入关键词，查询理解做纠错、分词和类目预测。
2. 倒排召回和向量召回并行执行，各自返回 TopK。
3. 结果合并去重，按业务规则过滤下架和无库存商品。
4. 粗排模型打分，截断到 200 个。
5. 精排读取实时特征，输出 CTR 和 CVR 预估。
6. 重排做多样性打散和广告插入，返回首屏。

```
用户查询
  → 查询理解（纠错 / 分词 / 类目）
  → 多路召回（倒排 + 向量 + 规则）
  → 合并去重 / 过滤
  → 粗排（千 → 百）
  → 精排（实时特征 + DIN）
  → 重排（打散 / 广告 / 多样性）
  → 首屏展示
```

## 完整示例一：最小可运行

用 40 行实现 BM25 打分，不依赖第三方库，保存为 `Bm25Lite.java` 后直接运行。

```java
import java.util.Arrays;

public class Bm25Lite {
    static final String[][] DOCS = {
        {"冬季", "加厚", "外套"},
        {"夏季", "薄款", "外套"},
        {"冬季", "通勤", "羽绒服"}
    };
    static final double K1 = 1.2;
    static final double B = 0.75;

    static double idf(String term) {
        int df = 0;
        for (String[] d : DOCS) {
            if (Arrays.asList(d).contains(term)) {
                df++;
            }
        }
        return Math.log(1 + (DOCS.length - df + 0.5) / (df + 0.5));
    }

    static double score(String[] doc, String[] query, double avgdl) {
        double s = 0;
        for (String q : query) {
            long tf = Arrays.stream(doc).filter(q::equals).count();
            if (tf == 0) {
                continue;
            }
            double denom = tf + K1 * (1 - B + B * doc.length / avgdl);
            s += idf(q) * tf * (K1 + 1) / denom;
        }
        return s;
    }

    public static void main(String[] args) {
        double avgdl = Arrays.stream(DOCS).mapToInt(d -> d.length).average().orElse(1);
        String[] query = {"冬季", "外套"};
        for (int i = 0; i < DOCS.length; i++) {
            System.out.printf("d%d=%.2f%n", i + 1, score(DOCS[i], query, avgdl));
        }
    }
}
```

运行结果：

```
d1=0.94
d2=0.47
d3=0.47
```

逐段解释：idf 衡量词的区分度，「冬季」和「外套」各命中两篇文档，权重相同；d1 两个词都命中所以得分翻倍；d2 和 d3 各命中一个词，得分并列。

## 完整示例二：真实项目场景

生产搜索服务会并行跑多路召回，并给每路设置独立超时，避免某一路拖垮整条链路：

```java
public List<Item> search(Query q) {
    var pool = Executors.newVirtualThreadPerTaskExecutor();
    List<CompletableFuture<List<Item>>> tasks = List.of(
        CompletableFuture.supplyAsync(() -> inverted.recall(q), pool),
        CompletableFuture.supplyAsync(() -> vector.recall(q.getEmbedding(), 200), pool),
        CompletableFuture.supplyAsync(() -> rule.recall(q), pool)
    );
    return tasks.stream()
        .map(f -> f.orTimeout(120, TimeUnit.MILLISECONDS).exceptionally(e -> List.of()))
        .flatMap(f -> f.join().stream())
        .collect(Collectors.toMap(Item::id, x -> x, (a, b) -> a))
        .values().stream()
        .limit(500)
        .toList();
}
```

```yaml
search:
  recall:
    inverted-timeout-ms: 80
    vector-timeout-ms: 120
    merged-top-k: 500
  rank:
    model: din-v2
    timeout-ms: 150
```

与示例一的区别：示例一离线算相关性；示例二是在线工程——虚拟线程并发、每路独立超时、异常降级为空列表、按 id 去重合并，任何一路变慢都不会拖垮首屏。

## 版本演进与差异对比

| 阶段 | 时间 | 搜索 | 推荐 |
|---|---|---|---|
| 数据库检索 | 2010 前 | SQL LIKE | 人工运营位 |
| 倒排与规则 | 2012-2015 | 倒排加 BM25 | LR 加人工特征 |
| 深度学习 | 2016-2020 | 语义召回 | GBDT、DIN、DIEN |
| 多目标与向量 | 2021-2024 | 向量召回加多目标 | 多目标融合、图召回 |
| 生成式 | 2025-2026 | 生成式查询理解 | RecGPT、MUSE |

旧写法（数据库模糊匹配）：

```sql
SELECT * FROM item WHERE title LIKE ''%外套%'' LIMIT 100;
```

新写法（OpenSearch 相关性查询）：

```json
{"query": {"match": {"title": "冬季 外套"}}, "size": 100}
```

LIKE 无法分词、不能算相关性、全表扫描；倒排索引支持分词、BM25 排序和过滤聚合，是搜索的起点。

## 常见误区与自测

**误区一：召回越多越好**
错误理解：把 TopK 开到几千，效果一定更好。
为什么错：召回多会推高粗排耗时和噪声，尾部的低质结果还会干扰排序模型。
正确理解：按耗时预算和离线 Recall 曲线选拐点。
错误配置：`merged-top-k: 5000`。
正确配置：`merged-top-k: 500` 并按 P99 压测。

**误区二：离线 AUC 涨了线上一定涨**
错误理解：模型指标提升就能全量。
为什么错：离线数据有曝光偏差，线上还有位置、时效和生态约束。
正确理解：离线筛选加 AB 实验双重验证。
错误做法：AUC 涨 0.5% 直接全量。
正确做法：先 5% 流量 AB，观察 CTR 和 GMV 置信区间。

**误区三：向量召回会取代倒排**
错误理解：语义检索更先进，倒排可以下线。
为什么错：向量擅长语义泛化，但对品牌型号、精确编码和过滤条件不如倒排。
正确理解：多路召回互补，按查询意图动态加权。
错误做法：只保留向量一路。
正确做法：倒排加向量双路，合并去重。

**误区四：冷启动靠热门榜单就行**
错误理解：新品没数据就挂热销榜。
为什么错：热门集中在头部，新品永远拿不到反馈，长尾加速萎缩。
正确理解：给新品固定探索流量并快速回收反馈。
错误做法：新品曝光占比 0。
正确做法：5% 探索流量加 Thompson 采样。

## 自测/面试问题及简答

**Q1：搜索和推荐的核心区别？**
A：搜索有显式查询，重点是相关性；推荐无显式查询，重点是偏好预测，但两者共用召回、特征和排序底座。

**Q2：为什么需要多路召回？**
A：单一路径覆盖率有限，倒排保精确、向量保语义、规则保业务，合并后 Recall 更高。

**Q3：粗排和精排为什么分开？**
A：精排模型复杂、耗时长，先用轻量粗排把千级压到百级，才能在预算内跑完。

**Q4：AUC 和 GAUC 的区别？**
A：AUC 衡量全局排序能力，GAUC 按用户分组加权，更贴近每人只看自己列表的场景。

**Q5：特征为什么要实时？**
A：用户兴趣和库存变化快，离线特征有天级延迟，实时特征能显著提升 CTR。

**Q6：ANN 检索为什么不用精确最近邻？**
A：亿级向量精确计算太慢，HNSW、IVF 用少量精度换数量级的速度提升。

**Q7：冷启动怎么处理？**
A：用内容画像、类目先验和探索流量获取初始反馈，再用 bandit 动态调整。

**Q8：重排主要解决什么？**
A：解决精排只看单点收益导致的重复和同质化，做多样性、打散和业务规则。

**Q9：生成式推荐改变了什么？**
A：从「召回加排序」转向直接生成物品序列，但仍需约束、评估和线上兜底。

**Q10：如何做搜索链路的容量评估？**
A：按峰值 QPS 乘每层放大系数估算，逐层压测 P99，并给每路召回设超时和降级。

', version = version + 1 WHERE knowledge_point_id = 1508;
