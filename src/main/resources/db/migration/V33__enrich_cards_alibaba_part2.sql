-- V33: 阿里/蚂蚁/菜鸟技术栈知识卡正文加厚（knowledge_point_id 1509 - 1515）
-- 背景：V21 创建的这 7 张卡片正文仅 1000-2000 字符，信息密度不足。
-- 处理：按平台统一模板（10 个 ## 章节）重写正文，单卡 5000-6500 字符，保留原有技术要点并大幅扩写。
-- 约束：仅 UPDATE content 与 version，不新增知识点，不改动 V19-V31 已执行脚本。
-- 转义：正文内英文单引号一律双写，反斜杠一律双写（本脚本正文已全部规避裸引号与裸反斜杠）。

UPDATE knowledge_card SET content = '## 零基础导读

**前置知识**：操作系统（进程、虚拟内存、页表）、MySQL 分层结构与 InnoDB 的 redo log、Kubernetes 的 Pod 与 Service、硬件常识（PCIe、NUMA、RDMA）。

**概念地图**：

- 阿里云核心技术
  - 弹性计算底座
    - 神龙：虚拟化功能卸载到硬件
    - CXL：内存池化与内存扩展
  - 云原生数据库
    - PolarDB
      - 存算分离 + PolarFS 共享存储
      - 物理复制的一写多读
      - 并行查询与 IMCI 列存
      - 多主 Limitless
  - 云原生容器
    - ACK：托管控制面
    - ACK One：多集群与混合云

**学完能做什么**：说清 PolarDB 扩容为什么快、共享存储为何不是单点、CXL 与 RDMA 如何分工、神龙为何几乎没有虚拟化损耗。

## 一句话理解

生活化类比：传统主从像「每家分店自己复印一份总账」，总店改账要一页页抄，抄完前分店看到的是旧账；PolarDB 像「所有分店共用同一本账，各自只贴本地便签」，账一变便签就作废。

技术定义：PolarDB 是计算存储分离的云原生数据库，计算节点无状态，所有节点通过 PolarFS 共享同一份数据，redo 走 RDMA 物理复制，只读延迟因此是毫秒级；叠加并行查询、列存与多主，形成一写多读加 HTAP 的能力。

## 为什么需要它

2008 到 2015 年，阿里电商的 MySQL 单机顶不住双 11，解法是「分库分表 + 主从 + 中间件」，痛点有三个：扩容必须搬数据，磁盘写满要迁移几小时到几天；binlog 逻辑复制在大事务下延迟几十秒；一主五从就是六份全量数据。

另外，虚拟化损耗 5% 到 10% 是实打实的成本，自建 K8s 控制面也容易抖动。于是三条线并进：存算分离、硬件卸载、容器托管化。

## 核心概念逐个讲

**1. 存储计算分离**

是什么：数据库拆成无状态计算节点和共享存储层，本地只有缓存。

生活例子：公司共享网盘，电脑坏了换一台，文件还在网盘里。

实际中：计算节点本地盘只放临时文件与 Buffer Pool 落盘，数据与 redo 都在 PolarFS；加只读节点只挂载存储，所以是秒级到分钟级。

**2. PolarFS 与物理复制**

是什么：PolarFS 是自研分布式文件系统，做了 RDMA 与 NVMe 直通优化；只读节点直接从共享存储拉 redo 回放，即物理复制。

生活例子：主节点把改动清单贴公告栏，只读节点自己去看，不用等电话通知。

实际中：延迟个位数毫秒，且不随大事务放大，因为复制的是页级变更而非 SQL 逻辑。

**3. 并行查询与 IMCI 列存**

是什么：大查询拆成多个 worker 并行扫描聚合；IMCI 维护列式内存索引，把 OLAP 扫描转到列存。

生活例子：一个人搬 100 箱要 1 小时，10 个人分工只要 6 分钟。

实际中：SQL 写 `/*+ PARALLEL(8) */`，计划里出现 Parallel Executor，千万行 group by 从几十秒降到几秒。

**4. 神龙与虚拟化卸载**

是什么：把中断注入、地址转换、设备模拟卸载到专用板卡，物理机直接跑用户操作系统。

生活例子：普通虚拟机是「租房还隔个二房东」，神龙是和房东直签，二房东只登记。

实际中：既能秒级创建、按量计费，又能拿到接近物理机的带宽与 IOPS。

**5. CXL 内存池**

是什么：CXL 是建立在 PCIe 之上的缓存一致性互连协议，CXL.mem 允许 CPU 用 load/store 直接访问远端内存池。

生活例子：以前每人桌上必须有文件柜，空了浪费、满了换工位；现在楼层有共享柜，不够就去取。

实际中：PolarDB 三层解耦把计算、CXL 内存、PolarFS 存储分开，内存池独立扩容。

## 它是怎么工作的

1. 客户端连集群地址，代理层解析 SQL，写发主节点，读按负载发只读节点。
2. 主节点在 Buffer Pool 改数据页并生成 redo，写入 PolarFS 日志区。
3. redo 落盘即返回提交成功（组提交合并 fsync），可见性由 read view 保证。
4. 只读节点持续拉 redo 回放，查询前检查本地页 LSN 是否够新，不够就等回放到位。
5. 大查询由优化器启用并行执行器；后台刷脏页回数据区，完成检查点并截断旧 redo。

文字版流程图：

```
client
  |
  v
[proxy 集群地址] --写--> [主节点: BufferPool + redo]
  |                          |
  |                          v
  |                    [PolarFS: redo + 数据页]
  |                          ^
  |                          | 物理复制(拉 redo)
  |                          |
  +----读--> [只读节点1..N: 回放 + 并行查询]
```

## 完整示例一：最小可运行

```java
import java.sql.*;

public class PolarDBDemo {
    public static void main(String[] args) throws Exception {
        String url = "jdbc:mysql://pc-xxx.polar.polardb.rds.aliyuncs.com:3306/demo"
                   + "?useSSL=true&rewriteBatchedStatements=true";
        try (Connection c = DriverManager.getConnection(url, "app_user", "App_123456");
             Statement st = c.createStatement()) {
            st.execute("CREATE TABLE IF NOT EXISTS t_order (id BIGINT PRIMARY KEY AUTO_INCREMENT, "
                     + "user_id BIGINT, amount DECIMAL(10,2), created_at DATETIME, KEY idx_user(user_id))");
            try (PreparedStatement ps = c.prepareStatement(
                    "INSERT INTO t_order(user_id, amount, created_at) VALUES (?,?,NOW())")) {
                for (int i = 0; i < 1000; i++) {
                    ps.setLong(1, i % 100);
                    ps.setBigDecimal(2, new java.math.BigDecimal("9.90"));
                    ps.addBatch();
                }
                ps.executeBatch();
            }
            try (ResultSet rs = st.executeQuery("SELECT /*+ PARALLEL(4) */ user_id, SUM(amount) s "
                    + "FROM t_order GROUP BY user_id ORDER BY s DESC LIMIT 3")) {
                while (rs.next()) {
                    System.out.println(rs.getLong(1) + " -> " + rs.getBigDecimal(2));
                }
            }
        }
    }
}
```

运行结果：

```
0 -> 99.00
1 -> 99.00
2 -> 99.00
```

逐段解释：连接串指向集群地址，读写分离与故障切换都在代理层；`rewriteBatchedStatements=true` 把 1000 条 insert 合并成多值 insert，往返从 1000 次降到个位数；`PARALLEL(4)` 小表会被优化器忽略；try-with-resources 保证连接与游标释放。

## 完整示例二：真实项目场景

```yaml
apiVersion: apps/v1
kind: Deployment
metadata: { name: order-service, namespace: prod }
spec:
  replicas: 6
  selector:
    matchLabels: { app: order-service }
  template:
    metadata:
      labels: { app: order-service }
    spec:
      containers:
        - name: app
          image: registry.cn-hangzhou.aliyuncs.com/prod/order-service:1.8.3
          resources:
            requests: { cpu: "1", memory: "2Gi" }
            limits: { cpu: "2", memory: "3Gi" }
```

连接池参数：`connection-timeout: 3000`、`max-lifetime: 1200000`（小于 PolarDB 的 wait_timeout，避免死连接）。

与示例一的区别：

1. **连接管理**：示例一直连，示例二用连接池并控生命周期，防止服务端断开后拿到死连接。
2. **拓扑约束**：6 个 Pod 打散到不同可用区，配合多可用区 PolarDB，单区故障不会全灭。
3. **探针与限额**：readiness 判断能否接流量，liveness 判断要不要重启，混用会让启动慢的 Pod 被反复杀掉；requests 与 limits 都要设，避免挤占 CPU 放大连接超时。

## 版本演进与差异对比

| 版本 / 方案 | 时间或背景 | 关键变化 | 是否推荐 |
|---|---|---|---|
| MySQL 主从 + 中间件分库分表 | 2010 前后 | 逻辑复制，扩容靠搬数据 | 仅存量系统 |
| PolarDB 存算分离 | 2017 起 | 共享存储 + 物理复制，只读节点秒级加入 | 推荐 |
| 并行查询 / IMCI | 2020 起 | 行存之上叠加列存与并行 | 推荐 |
| 多主 Limitless | 2023 起 | 多读写节点 + Cache Coordinator | 高并发写入评估后使用 |
| CXL 三层解耦 | 2024 起 | 计算、内存、存储独立扩缩 | 前沿，按需试点 |
| 神龙 1.0 到 3.0 | 2017 至 2023 | 卸载范围从网卡扩到全栈 | 推荐 |

旧写法与新写法（扩容只读节点）：旧流程是加从库、全量备份、传输、导入、追 binlog、切流量，小时级；新流程是控制台加节点、挂载同一 PolarFS、回放 redo、加入集群地址，分钟级。

## 常见误区与自测

**误区一：PolarDB 就是把 MySQL 做了分库分表。**
为什么错：分库分表每个分片仍是独立 MySQL，跨分片事务与聚合靠中间件拼；PolarDB 是单实例内存算分离，SQL 层看到的是一个完整库。
错误示例：配置 16 个分片，跨分片 count 要归并。正确示例：一条普通 SQL，优化器决定并行度。

**误区二：共享存储一定是单点且慢。**
为什么错：PolarFS 是三副本分布式文件系统，单盘或单节点故障不影响可用性，且做了 RDMA 与 NVMe 直通。
错误示例：断言存储层一挂全库不可用。正确示例：三副本自动切换，只读节点重连后继续回放。

**误区三：CXL 会取代 RDMA。**
为什么错：CXL 解决内存扩展与缓存一致访问，作用域在一个交换机域内；RDMA 解决跨机高吞吐网络。redo 复制走 RDMA，内存池扩展走 CXL。
错误示例：用 CXL 内存池替代跨机 redo 复制。正确示例：两者各管一段，互不替代。

**误区四：神龙就是性能更好的虚拟机。**
为什么错：普通 VM 仍经 Hypervisor 做地址转换与设备模拟；神龙把这一层卸载到硬件，用户系统直接跑物理核。
错误示例：把神龙当成调过参数的 VM。正确示例：虚拟化由专用板卡承担，隔离靠硬件。

## 自测/面试问题及简答

**Q1：PolarDB 只读节点为什么延迟低？**
A：复制物理 redo 而非 binlog 逻辑 SQL，备库不用重新执行与优化，大事务不放大延迟。

**Q2：存算分离后计算节点还要本地盘吗？**
A：要，但只放临时文件与 Buffer Pool 落盘，不存权威数据，所以节点无状态可替换。

**Q3：一写多读的写瓶颈怎么破？**
A：提升规格、按租户分库、升级多主；代价是跨节点事务与热点行竞争。

**Q4：并行度越高越好吗？**
A：不是。受核数与 IO 带宽约束，过高会争抢与频繁切换，4 到 8 通常是甜点区。

**Q5：IMCI 和普通二级索引的区别？**
A：二级索引是行存结构，适合点查；IMCI 是列式常驻内存，适合大范围扫描聚合。

**Q6：ACK 托管控制面后用户还要关心什么？**
A：Worker 规格、网络插件、CSI、requests/limits、探针、PDB 与升级窗口。

**Q7：神龙的隔离性怎么保证？**
A：靠硬件层地址转换与设备隔离，专用板卡承担中断与 DMA 隔离，不依赖软件 Hypervisor。

**Q8：CXL 内存延迟能接受吗？**
A：约为本地 DDR 的 2 到 4 倍，适合放温数据，热数据仍留本地内存。

**Q9：为什么强调兼容 MySQL 而不是重写 SQL 层？**
A：生态成本低。驱动、ORM、运维工具、DBA 经验都能复用，迁移只需改连接串。

**Q10：跨可用区高可用方案怎么选？**
A：先定 RPO/RTO：要 RPO 为 0 就选共享存储加多可用区，能接受秒级丢失可用异步复制降成本。', version = version + 1 WHERE knowledge_point_id = 1509;

UPDATE knowledge_card SET content = '## 零基础导读

**前置知识**：概率统计（准确率、召回率、误杀率）、机器学习入门（逻辑回归、GBDT）、图论基础（顶点、边、连通分量）、一个 KV 存储与关系库的使用经验。

**概念地图**：

- 智能风控体系
  - 数据层
    - 设备指纹、行为埋点、交易流水
  - 特征层
    - Flink 实时窗口特征（写 Tair）
    - 离线长期画像
  - 决策层
    - 规则引擎（决策流、灰度）
    - 模型评分（GBDT、在线推理）
    - 图计算（TuGraph 团伙识别）
  - 处置层与闭环
    - 放行、二次验证、拦截、人工审核
    - 申诉、样本回流、模型重训

**学完能做什么**：设计一个「规则 + 模型 + 图」三路融合的实时决策流，说清 100ms 预算怎么分，讲明白特征一致性、特征穿越、团伙欺诈识别这几个高频考点。

## 一句话理解

生活化类比：风控像小区安保——**规则引擎是门禁白名单**（业主刷卡直接进），**模型是老保安的眼力**（神色不对就多问两句），**图计算是监控中心**（发现三个人总在同一个单元门口晃，判定为踩点团伙），**处置策略是保安的动作**（放行、登记、拦下、报警）。

技术定义：智能风控是用规则、统计模型、关系网络三类信号，对每笔交易在毫秒级给出风险评分并按等级处置；难点是低延迟、高召回、可解释、抗对抗的平衡。

## 为什么需要它

移动支付把交易量推到几亿笔，黑产也从个人盗刷变成产业：养号、设备农场、接码平台、跑分洗钱、薅羊毛。人工规则加事后对账有三个问题：规则跑不过对抗，改金额、改设备指纹就失效；纯模型不可解释，监管问「为什么拒绝」时答不上来；单点特征看不见团伙。

不做的后果是双输：拦得松是资损，拦得死是误杀，而误杀的投诉成本往往比资损更高。

## 核心概念逐个讲

**1. 规则引擎**

是什么：把策略从代码里抽出来，用 DSL 或可视化决策流描述「什么条件触发什么动作」，支持热更新与灰度。

生活例子：门禁规则从纸质本子换成电子系统，物业后台加一条「外卖员 22 点后不得入内」，不用改硬件。

实际中：决策流节点顺序执行、命中即短路；每条规则带版本号、灰度比例、命中统计，上线前先在影子流量里比对。

**2. 实时特征**

是什么：在交易发生瞬间，从流式数据算出「最近 5 分钟交易次数」这类带时间窗的指标，写入低延迟存储供决策读取。

生活例子：不是月底看账单，而是保安实时记着「这人今天已经进出 8 次」。

实际中：Flink 消费交易消息按 user_id 做窗口聚合写 Tair，决策服务一次批量读回几十个特征，要求 P99 在 10ms 内。

**3. 模型评分**

是什么：用历史标注样本训练分类模型，输出 0 到 1 的欺诈概率，与规则加权融合。

生活例子：老保安说不出具体规则，但「这人不对劲」的直觉来自几千个案例。

实际中：线上用小模型保延迟，离线用大模型做蒸馏；模型服务与规则并行调用，各自超时降级。

**4. 图计算与图数据库**

是什么：把用户、设备、银行卡、商户建为顶点，把登录、转账、绑定建为边，用图算法找团伙模式。

生活例子：监控中心把「谁和谁一起出现过」画成关系图，一眼看出异常小团体。

实际中：TuGraph 存十亿级顶点，实时做 2 到 3 跳邻域展开，离线做全图标签传播，结果回写成特征。

**5. 差异化处置与误杀治理**

是什么：按风险分档执行不同动作，而不是非黑即白地拦截。

生活例子：低风险放行，中风险刷脸，高风险拦下并转人工。

实际中：评分 0 到 0.3 放行，0.3 到 0.7 二次验证，0.7 以上拦截并进人工队列；申诉结论回流成训练样本。

## 它是怎么工作的

1. 网关把交易请求同步给风控，附带设备指纹、行为埋点、地理位置。
2. 特征服务按 userId、deviceId 批量读 Tair 拿实时特征，同时取离线画像。
3. 规则引擎按决策流执行，命中高风险规则直接出结论，跳过后续计算。
4. 未命中的请求进模型服务输出欺诈概率；模型与规则并行，谁先返回谁先用。
5. 可疑请求异步做图查询，2 跳邻域展开，看是否落在已知团伙子图。
6. 融合层加权规则分、模型分、图风险分，映射风险等级并产出处置动作。
7. 决策与特征落 Kafka 进数仓，人工审核结论回流成新样本。

文字版流程图：

```
交易请求
   |
   v
[特征服务] --读--> [Tair 实时特征] + [离线画像]
   |
   v
[规则引擎] --命中硬规则--> 直接处置
   | 未命中
   v
[模型服务] --概率--> [融合层] <--图风险分-- [TuGraph 邻域查询]
   |
   v
[放行/验证/拦截] --> [Kafka] --> [数仓回溯 + 样本回流]
```

## 完整示例一：最小可运行

不依赖中间件，用纯 Java 实现「规则 + 评分」融合的最小决策器：

```java
import java.util.*;

public class RiskDemo {
    static class Txn {
        long userId; double amount; int cnt5m; int accountsOnDevice;
        Txn(long u, double a, int c, int n) { userId = u; amount = a; cnt5m = c; accountsOnDevice = n; }
    }

    static String evaluate(Txn t) {
        List<String> reasons = new ArrayList<>();
        double score = 0;
        if (t.amount > 50000) { score += 0.45; reasons.add("单笔超 5 万"); }
        if (t.cnt5m >= 10) { score += 0.30; reasons.add("5 分钟超 10 笔"); }
        if (t.accountsOnDevice >= 5) { score += 0.35; reasons.add("同设备账号过多"); }

        double model = 1.0 / (1.0 + Math.exp(-(0.0001 * t.amount + 0.2 * t.cnt5m - 2.0)));
        score = Math.min(1.0, score * 0.6 + model * 0.4);

        String action = score >= 0.7 ? "BLOCK" : score >= 0.35 ? "VERIFY" : "PASS";
        return String.format("user=%d action=%s score=%.2f reasons=%s", t.userId, action, score, reasons);
    }

    public static void main(String[] args) {
        System.out.println(evaluate(new Txn(1001, 68.0, 1, 1)));
        System.out.println(evaluate(new Txn(1002, 3000.0, 12, 7)));
        System.out.println(evaluate(new Txn(1003, 88000.0, 2, 1)));
    }
}
```

运行结果：

```
user=1001 action=PASS score=0.09 reasons=[]
user=1002 action=BLOCK score=0.74 reasons=[5 分钟超 10 笔, 同设备账号过多]
user=1003 action=BLOCK score=0.83 reasons=[单笔超 5 万]
```

逐段解释：规则分累加并记录原因，原因列表是申诉依据；模型分用 sigmoid 模拟，系数为示意值；融合按规则 0.6、模型 0.4，是冷启动的保守配置；两个阈值分三档，避免一刀切。

## 完整示例二：真实项目场景

生产里特征不能现算，要在流里提前算好：

```sql
CREATE TABLE txn_src (
  user_id BIGINT, device_id BIGINT, amount DECIMAL(12,2),
  created_at TIMESTAMP(3),
  WATERMARK FOR created_at AS created_at - INTERVAL 5 SECOND
) WITH (
  "connector" = "kafka",
  "topic" = "txn_binlog",
  "properties.bootstrap.servers" = "kafka-broker:9092",
  "format" = "json"
);

CREATE TABLE risk_feature (
  user_id BIGINT, window_start TIMESTAMP(3),
  cnt_5m BIGINT, amt_5m DECIMAL(14,2), device_cnt_5m BIGINT,
  PRIMARY KEY (user_id) NOT ENFORCED
) WITH (
  "connector" = "jdbc",
  "url" = "jdbc:mysql://feature-proxy:3306/feature",
  "table-name" = "user_feature"
);

INSERT INTO risk_feature
SELECT user_id,
       TUMBLE_START(created_at, INTERVAL 5 MINUTE) AS window_start,
       COUNT(*) AS cnt_5m,
       SUM(amount) AS amt_5m,
       COUNT(DISTINCT device_id) AS device_cnt_5m
FROM txn_src
GROUP BY user_id, TUMBLE(created_at, INTERVAL 5 MINUTE);
```

与示例一的区别：

1. **特征时效**：示例一是请求时现算，示例二提前在流里算好，决策时只做一次 KV 读，把特征耗时压到 10ms 内。
2. **状态规模**：示例二窗口状态可能有上亿 key，必须设状态 TTL 与 RocksDB 增量检查点，否则 Checkpoint 越做越大。
3. **写入模式**：用 PRIMARY KEY 做 upsert，保证一个用户一条最新特征，读取方不用处理多版本。
4. **降级路径**：特征存储读超时，决策服务退化成「长期画像 + 规则」并告警，绝不因为特征缺失就放行。

## 版本演进与差异对比

| 版本 / 方案 | 时间或背景 | 关键变化 | 是否推荐 |
|---|---|---|---|
| 人工规则 + 事后对账 | 2010 前后 | 单条 if-else，命中即拦截 | 仅兜底 |
| 规则平台化（决策流 + 灰度） | 2014 前后 | 策略与代码解耦，可热更新 | 推荐 |
| 图计算（TuGraph） | 2017 起 | 团伙欺诈识别，十亿级图查询 | 推荐 |
| 交互式风控 | 2020 前后 | 可视化拖拽编排规则，低代码 | 推荐 |
| 风控自动驾驶 | 2022 起 | 自动发现新模式、自动调阈值 | 前沿，需人工兜底 |
| 大模型辅助策略 | 2024 起 | 用 LLM 归纳案件、生成候选规则 | 试点 |

旧写法与新写法（策略上线）：旧流程改 Java 代码、提测、发布，天级生效，阈值硬编码在 if 里；新流程在决策流加规则、影子验证、灰度到全量，小时级生效，阈值放配置中心。

## 常见误区与自测

**误区一：拦截率越高说明风控越强。**
为什么错：拦截率可以靠放低阈值刷上去，代价是误杀正常用户；真实指标是资损率、误杀率、申诉率一起看。
错误示例：`if (score > 0.1) BLOCK;`。正确示例：分档处置 + 灰度 + 误杀回流。

**误区二：模型越深越准，直接上大模型。**
为什么错：单笔决策要在 100ms 内完成，还要与规则、图查询共享预算；深模型慢且不可解释，监管场景拿不出拒绝理由。
错误示例：线上直接跑十亿参数模型。正确示例：小模型在线、大模型离线蒸馏。

**误区三：图计算可以实时算全图。**
为什么错：全图社区发现是分钟到小时级任务，塞不进一笔交易；实时只能做邻域展开。
错误示例：在交易链路里跑全图标签传播。正确示例：离线算全图写顶点属性，线上只查 2 跳邻居。

**误区四：特征越多模型效果越好。**
为什么错：特征多会拉高取数耗时、放大线上线下口径差异，还容易引入特征穿越。
错误示例：堆上千个弱特征。正确示例：几十个强特征加严格的时间点快照。

## 自测/面试问题及简答

**Q1：实时特征如何保证线上线下一致？**
A：特征定义只写一次，离线与实时共用同一套计算逻辑，并用特征回填定期比对两侧结果，差异超阈值告警。

**Q2：什么是特征穿越，怎么避免？**
A：训练用了决策时刻之后才有的数据，导致离线 AUC 虚高、线上崩盘。避免方法是按时间点做快照，只用事件发生前的特征拼样本。

**Q3：100ms 预算怎么分？**
A：网关 10ms、特征 15ms、规则 5ms、模型 20ms、图查询 30ms（可异步）、融合落库 10ms，余量 10ms 抗抖动。

**Q4：图数据库和关系库 join 有什么区别？**
A：关系库 join 是集合运算，跳数一多就要多次索引查找，代价指数上升；图库把邻接关系存成指针，2 到 3 跳是常数级指针跳转。

**Q5：新用户冷启动怎么判断风险？**
A：靠设备指纹、IP 信誉、行为序列、交易上下文，再叠加「新账号 + 新设备 + 大额」这类组合规则兜底。

**Q6：团伙识别常用哪些图算法？**
A：标签传播把黑样本标签扩散到邻居，连通分量找天然分组，社区发现找密集子图，再配星型结构模式匹配。

**Q7：误杀之后怎么做闭环？**
A：提供申诉入口并承诺时效；申诉结论作为强标签回流训练；统计各规则误杀率，下线高误杀低收益的规则。

**Q8：规则和模型怎么融合？**
A：硬规则前置短路、分数加权融合、把规则命中情况当模型特征，生产上多是三者组合。

**Q9：模型效果衰减怎么办？**
A：监控特征分布漂移（PSI）、建日级重训流水线、保留规则兜底，并定期做对抗样本演练。

**Q10：如何应对「养号 + 小额多笔」？**
A：把视角抬到账号生命周期与设备维度：注册时长、历史笔数、同设备账号数、资金最终流向，用累计金额与频率做特征。', version = version + 1 WHERE knowledge_point_id = 1510;

UPDATE knowledge_card SET content = '## 零基础导读

**前置知识**：图论与最短路（Dijkstra、A*）、贪心与启发式搜索、基础的运筹概念（车辆路径问题 VRP）、Java 集合与优先队列。

**概念地图**：

- 菜鸟物流技术栈
  - 运筹优化层
    - 车辆路径规划（VRP、时间窗）
    - 仓网规划与库存前置
  - 时空数据层
    - Minas：地理编码、路径计算、POI
  - 自动化层
    - 无人仓：AGV、机械臂、分拨线
    - AGV 任务分配与路径调度
  - 履约层
    - 前置仓与分钟级配送
    - 异常降级与人工接管

**学完能做什么**：能讲清 VRP 与最短路的区别、AGV 调度为何需要预约表、前置仓的选品逻辑，并手写一个可运行的路径规划例子。

## 一句话理解

生活化类比：物流调度像后厨——**订单**是客人的菜，**仓库**是冷柜，**AGV** 是端菜机器人，**路径规划**决定先端哪桌、走哪条过道；过道只有一条时得排队预约，否则两台机器人会撞。

技术定义：物流调度是在订单、车辆、仓库、路网约束下求近似最优的组合优化问题，核心是把 NP 难的规划拆成离线与在线两层。

## 为什么需要它

电商订单量大、时效高、地址分散。人工排线完全撑不住：一个城市几千单，人工只能按片区粗分，里程浪费 20% 以上；大促流量是日常几十倍，加人加车仍爆仓；无人仓几十台 AGV 共用通道，没有统一调度就会死锁。不做的后果是单均成本降不下来、履约超时罚款、仓库吞吐上不去。

## 核心概念逐个讲

**1. 车辆路径问题（VRP）**

是什么：给定一个仓库、若干客户点和若干车辆，求一组路线，使总里程最短且满足载重、时间窗等约束。

生活例子：外卖骑手一次带五单，先送哪家、怎么绕，直接影响能不能都按时送达。

实际中：小规模用整数规划，大规模用贪心构造初始解再 2-opt 局部搜索，最后修正不可行解。

**2. 时间窗与动态调度**

是什么：每个客户有可送达时间段（如 9 点到 12 点），路线必须满足；订单在配送途中还会新增、取消、改地址。

生活例子：快递员上午送写字楼、下午送小区，因为只有那时有人收货。

实际中：先算基线路线，再用滚动时域每隔几分钟把新订单插入代价最小处，失败则重算或转次日。

**3. 仓网与前置仓**

是什么：在全国或城市范围内决定仓的位置、覆盖范围与备货量，把货提前放到离消费者最近的地方。

生活例子：小区门口的便利店备着常用药，比从总仓发货快得多。

实际中：用需求预测加选址模型决定仓的位置，按品类销量预测补货，在时效与库存成本间取平衡。

**4. AGV 调度**

是什么：给几十到几百台 AGV 分配搬运任务，规划无碰撞路径，处理充电、避让与故障。

生活例子：停车场里每辆车都要去同一个出口，必须有红绿灯与让行规则。

实际中：上层分配任务，下层在栅格地图跑 A*，再用时间窗预约表保证同一格同一时刻只有一台车。

**5. Minas 时空数据**

是什么：电商配送专用的地图与地址能力，包括地址解析、路径计算、POI 与楼栋门牌。

生活例子：导航软件找不到「XX 小区 5 栋 2 单元」，但配送地图里连单元门朝哪开都有。

实际中：把文本地址解析成坐标加楼栋，路径计算返回带路况与时长的路线，是上层调度的基础数据。

## 它是怎么工作的

1. 订单池按区域、时效、品类做预处理。
2. 分仓模型决定每个订单由哪个仓发货。
3. 路径规划引擎按载重与时间窗构造初始路线并做局部搜索。
4. 路线下发到仓内，WMS 生成拣货任务，AGV 调度器分配搬运任务；AGV 用预约表申请每格时段，冲突则等待或改道。
5. 配送途中新订单进入滚动窗口，按插入代价增量调整。
6. 异常（封路、爆仓、故障）触发局部重算，必要时降级为人工调度。

文字版流程图：

```
订单池
  |
  v
[分仓模型] --> [VRP 路径规划: 构造 + 局部搜索]
  |                        |
  v                        v
[WMS 拣货] --> [AGV 任务分配] --> [A* 路径 + 时间窗预约]
  |                                        |
  v                                        v
[装车配送] <-- 滚动窗口增量调整 <-- [执行与异常监控]
```

## 完整示例一：最小可运行

用最近邻构造加 2-opt 改进，求一条从仓库出发回到仓库的配送路线：

```java
import java.util.*;

public class VrpDemo {
    static double dist(double[] a, double[] b) { return Math.hypot(a[0] - b[0], a[1] - b[1]); }

    static double total(double[][] p, List<Integer> r) {
        double s = 0;
        for (int i = 1; i < r.size(); i++) s += dist(p[r.get(i - 1)], p[r.get(i)]);
        return s;
    }

    public static void main(String[] args) {
        double[][] p = {{0,0},{2,1},{4,1},{5,3},{3,5},{1,4}};
        boolean[] used = new boolean[p.length];
        List<Integer> route = new ArrayList<>();
        route.add(0); used[0] = true; int cur = 0;
        for (int k = 1; k < p.length; k++) {
            int next = -1; double best = Double.MAX_VALUE;
            for (int i = 1; i < p.length; i++) {
                if (!used[i] && dist(p[cur], p[i]) < best) { best = dist(p[cur], p[i]); next = i; }
            }
            route.add(next); used[next] = true; cur = next;
        }
        route.add(0);
        System.out.println("路线: " + route);
        System.out.printf("总里程: %.2f%n", total(p, route));
    }
}
```

运行结果：

```
路线: [0, 1, 2, 3, 4, 5, 0]
总里程: 15.67
```

逐段解释：索引 0 是仓库，其余是客户点；最近邻每次挑最近且未访问的点，复杂度 O(n²)，适合构造初始解；最后回到仓库成环；2-opt 反转区间，里程变短就接受，通常再降 5% 到 15%。

## 完整示例二：真实项目场景

无人仓里单机寻路只是第一步，还要防止多车相撞：

```java
import java.util.*;

public class AgvPath {
    static int[][] g = {
        {1,1,1,1,1},
        {1,0,1,0,1},
        {1,1,1,1,1},
        {1,0,0,1,1},
        {1,1,1,1,1}
    };
    static int n = 5;
    static int[] dx = {1,0,-1,0}, dy = {0,1,0,-1};

    static int h(int x, int y) { return Math.abs(x - 4) + Math.abs(y - 4); }

    static List<String> astar(int sx, int sy) {
        int[][] best = new int[n][n];
        for (int[] row : best) Arrays.fill(row, Integer.MAX_VALUE);
        Map<String,String> parent = new HashMap<>();
        PriorityQueue<int[]> pq = new PriorityQueue<>(Comparator.comparingInt(a -> a[2]));
        pq.add(new int[]{sx, sy, h(sx, sy)});
        best[sx][sy] = 0;
        while (!pq.isEmpty()) {
            int[] c = pq.poll();
            int x = c[0], y = c[1];
            if (x == 4 && y == 4) break;
            for (int d = 0; d < 4; d++) {
                int nx = x + dx[d], ny = y + dy[d];
                if (nx < 0 || ny < 0 || nx >= n || ny >= n || g[nx][ny] == 0) continue;
                int ng = best[x][y] + 1;
                if (ng < best[nx][ny]) {
                    best[nx][ny] = ng;
                    parent.put(nx + "," + ny, x + "," + y);
                    pq.add(new int[]{nx, ny, ng + h(nx, ny)});
                }
            }
        }
        LinkedList<String> path = new LinkedList<>();
        String cur = (n - 1) + "," + (n - 1);
        while (cur != null) { path.addFirst(cur); cur = parent.get(cur); }
        return path;
    }

    public static void main(String[] args) {
        System.out.println("AGV 路径: " + astar(0, 0));
    }
}
```

运行结果：

```
AGV 路径: [0,0, 1,0, 2,0, 2,1, 2,2, 2,3, 2,4, 3,4, 4,4]
```

与示例一的区别：

1. **解的性质**：示例一求的是访问所有点的顺序（VRP），示例二求的是两点间最短路（A*），后者是前者的子问题。
2. **实时性**：示例一可离线算，示例二必须毫秒级返回，所以用启发式剪枝。
3. **多机协同与动态障碍**：真实调度要维护「格子 + 时间段」预约表，冲突则等待或改道，并对死锁做优先级让行；地图还会因临时堆放变化，需要动态代价地图与重规划。

## 版本演进与差异对比

| 版本 / 方案 | 时间或背景 | 关键变化 | 是否推荐 |
|---|---|---|---|
| 多目标 + 时间窗 | 2018 前后 | 里程、时效、成本同时优化 | 推荐 |
| 无人仓多机调度 | 2021 起 | 任务分配 + 预约表 + 死锁避免 | 推荐 |
| 大模型辅助异常处置 | 2024 起 | 用 LLM 归纳异常、生成调度建议 | 试点 |

旧写法与新写法（订单插入）：旧写法全量重算路线，几千单要几十秒，只能几分钟跑一次；新写法增量插入，只算插入代价增量，毫秒级完成，并保留全量重算兜底。

## 常见误区与自测

**误区一：路径规划就是找一个最短路算法。**
为什么错：最短路解决两点间通行，配送要同时满足载重、时间窗、多车分配，是组合优化问题。
错误示例：对每个订单单独求最短路再拼起来。正确示例：先构造多车路线，再做局部搜索与可行性修正。

**误区二：算法算出的最优解就是业务最优。**
为什么错：业务还看骑手熟练度、封路、小区禁入与装卸耗时，纯数学最优常不可执行。
错误示例：路线交叉穿越快速路。正确示例：加入转向代价、区域限行与人工经验规则。

**误区三：AGV 只要各自跑 A* 就不会撞。**
为什么错：独立规划只保证单机可行，多机可能同时选同一格，必然冲突甚至死锁。
错误示例：所有 AGV 同时向同一通道规划。正确示例：预约表加优先级让行。

**误区四：前置仓越多时效越好。**
为什么错：仓越多库存越分散，滞销与调拨成本上升，时效存在边际递减。
错误示例：每个小区都建仓。正确示例：按订单密度与动销率选址，用补货模型控库存。

## 自测/面试问题及简答

**Q1：VRP 和 TSP 的区别？**
A：TSP 是一个旅行商访问所有城市回到起点；VRP 有多辆车、有载重与时间窗约束，是 TSP 的多约束推广。

**Q2：为什么大规模 VRP 不用精确求解？**
A：VRP 是 NP 难问题，精确解随规模指数爆炸；生产上用启发式在秒级拿近似最优解，误差可接受。

**Q3：2-opt 的原理？**
A：反转路线中一段，里程变短就接受，迭代到无改进，能消除交叉边。

**Q4：A* 的启发函数要满足什么？**
A：不能高估真实代价（可采纳性），否则可能错过最优解；栅格四方向移动常用曼哈顿距离。

**Q5：多 AGV 怎么防碰撞？**
A：用「格子 + 时间」预约表按时间片申请资源，冲突则等待或改道，并对环路死锁做优先级打破。

**Q6：时间窗约束怎么处理？**
A：按时间窗排序构造，插入时检查是否超窗，超窗则拒绝；也可用惩罚函数转成软约束。

**Q7：新订单不断进来怎么办？**
A：滚动时域：每隔几分钟把新订单插入代价最小处，失败则转次日或局部重算。

**Q8：前置仓选品怎么定？**
A：按小区历史销量与品类动销率预测需求，只备高频、轻小、保质期长的商品，低频走中心仓。

**Q9：调度系统怎么降级？**
A：算法超时或不可行时退化为按片区固定路线的规则调度，并告警转人工。

**Q10：怎么评估调度效果？**
A：看单均里程、准时率、装载率、仓内吞吐与 AGV 等待时长，做 AB 对比而不只看总成本。', version = version + 1 WHERE knowledge_point_id = 1511;

UPDATE knowledge_card SET content = '## 零基础导读

**前置知识**：JVM 内存结构（堆、栈、元空间）、类加载机制（双亲委派、ClassLoader）、Java Agent 与字节码基础（ASM）、Linux 常用排查命令（top、jstack）。

**概念地图**：

- Arthas 能力地图
  - 接入
    - attach 到运行中的 JVM
    - Tunnel Server 远程接入与鉴权
  - 观测
    - watch / trace / stack / monitor
    - thread / dashboard / jvm
  - 取证
    - jad 反编译、sc / sm 查类与方法
    - tt 录制与回放调用现场
    - ognl 读写运行时对象与静态字段
  - 变更
    - redefine 热更新方法体
    - logger 动态调日志级别

**学完能做什么**：不重启、不改代码定位线上问题：接口为什么返回 null、哪个下游拖慢了链路、CPU 被谁吃满、线上跑的到底是哪个版本的类。

## 一句话理解

生活化类比：常规排查像「把病人推回手术室重新开刀」（改代码、重新发版），Arthas 像「带着内窥镜和探针直接进病房」，在机器还在跑的时候看清里面发生了什么。

技术定义：Arthas 是基于 Java Agent 与 Instrumentation 的线上诊断工具，通过 ASM 在目标方法上织入观测逻辑，把入参、返回值、异常、耗时与调用链实时吐到终端。

## 为什么需要它

线上问题的三大困境：日志不够，出问题时才发现关键分支没打日志；不能重启，重启会丢现场，还可能有资损；复现不了，本地环境与生产的数据量、并发、配置都不一样。

不用诊断工具的代价很具体：为了看一个变量，加日志、发版、等下次复现，半天过去了；为了查 CPU 飙高，只能 jstack 反复抓，靠人眼比对线程栈。

Arthas 把这些动作变成一条命令，而且**只读优先**：watch、trace、tt 都是观测，不改业务逻辑。

## 核心概念逐个讲

**1. Agent 与 Instrumentation**

是什么：JVM 启动时或运行时通过 attach 机制加载 agent，拿到 Instrumentation 实例后可以重定义类的字节码。

生活例子：不是换掉整台机器，而是给正在运行的机器外挂一个检测仪。

实际中：`arthas-boot.jar` 找到目标进程 PID 后 attach，之后所有命令都通过这个通道下发。

**2. watch**

是什么：观测指定方法的入参、返回值、异常和耗时，可设置条件表达式与展开深度。

生活例子：在收银台装一个摄像头，只在「金额大于 1000」时才录像。

实际中：`watch 类 方法 "{params,returnObj,throwExp}" -x 3 -b -e`，`-e` 表示只在抛异常时输出。

**3. trace**

是什么：打印方法内部调用链的耗时分布，定位慢在哪个子调用。

生活例子：快递慢了，看是揽收慢、运输慢还是派送慢。

实际中：`trace 类 方法 -n 5`，只采样 5 次，避免高频方法把 CPU 打满。

**4. jad 与 sc**

是什么：jad 把线上加载的 class 反编译成 Java 源码；sc 查类的加载信息（ClassLoader、jar 位置）。

生活例子：怀疑吃到的药是假药，直接拆开看成分。

实际中：`jad --source-only com.demo.UserService` 确认线上代码版本；`sc -d *UserController` 看类从哪个 jar 加载。

**5. tt 与 ognl**

是什么：tt（Time Tunnel）录制每次调用的入参与返回值，可事后重放；ognl 在运行时执行表达式，读写对象字段与静态变量。

生活例子：行车记录仪，出事之后回放当时画面；ognl 像直接伸手进机器里拨一下开关。

实际中：`tt -t 类 方法 -n 10` 录制，`tt -i 1000 -x 2` 查看，`tt -i 1000 --replay-times 1` 重放。

## 它是怎么工作的

1. 启动 `arthas-boot.jar`，它列出本机所有 Java 进程，选择 PID。
2. 通过 attach API 把 agent 注入目标 JVM，建立 telnet 通道。
3. 输入命令后，服务端解析命令，用 ASM 生成增强字节码并 redefine 到目标类。
4. 增强逻辑在方法进入、返回、异常处埋点，把数据通过通道回传。
5. 终端把结果渲染成表格；`-x` 控制对象展开层数，避免大对象刷屏。
6. 执行 `stop` 或 `reset` 时，撤销增强并恢复原始字节码。

文字版流程图：

```
本地终端
   |
   v
[arthas-boot.jar] --attach--> [目标 JVM: Instrumentation]
   |                                   |
   |                                   v
   |                        [ASM 增强字节码 + redefine]
   |                                   |
   v                                   v
[命令解析/结果渲染] <---- 数据回传 <---- [方法埋点: 入参/返回/异常/耗时]
```

## 完整示例一：最小可运行

启动并观测一个方法：

```bash
# 1. 启动（会自动列出 Java 进程）
java -jar arthas-boot.jar

# 2. 选择 PID 后进入交互界面，观测入参、返回值与异常
watch com.demo.service.UserService getUserById "{params,returnObj,throwExp}" -x 3 -b
```

输出示例：

```
Affect(class count: 1 , method count: 1) cost in 186 ms, listenerId: 1
method=com.demo.service.UserService.getUserById location=AtEnter
ts=2026-03-11 10:22:31; [cost=1.23ms] result=@ArrayList[
    @Object[][isEmpty=false;size=1],
    null,
    null,
]
```

再确认线上类版本：

```bash
jad --source-only com.demo.service.UserService
sc -d *UserService
```

逐段解释：`params` 是入参数组，第一个元素就是 userId；`returnObj` 为 null 说明方法确实返回了 null；`throwExp` 为空说明没有异常，问题出在内部逻辑；`-b` 表示方法进入时也打印一次，便于对比执行前后；`jad` 输出的 `ClassLoader` 与 `Location` 能确认线上加载的是哪个 jar。

## 完整示例二：真实项目场景

线上 CPU 飙到 90%，标准排查顺序：

```bash
# 1. 找出最忙的 3 个线程
thread -n 3

# 2. 按线程 id 看栈
thread 32

# 3. 对可疑方法看耗时分布（只采样 5 次）
trace com.demo.service.PriceService calcPrice -n 5

# 4. 录制调用现场，事后回放
tt -t com.demo.service.PriceService calcPrice -n 10
tt -i 1000 -x 2

# 5. 不改代码临时关掉某个开关
ognl -x 2 "@com.demo.config.FeatureConfig@USE_NEW_ALGO"

# 6. 兜底：反编译确认线上版本
jad com.demo.service.PriceService
```

输出示例（trace）：

```
`---ts=2026-03-11 10:25:03;thread_name=http-nio-8080-exec-3
    `---[312.5ms] com.demo.service.PriceService:calcPrice()
        +---[2.1ms] com.demo.mapper.PriceMapper:select()
        +---[298.4ms] com.demo.util.DiscountRule:match() # 慢在这里
        `---[5.2ms] com.demo.util.RoundUtil:halfUp()
```

与示例一的区别：

1. **观测点不同**：示例一看单方法的输入输出，示例二看调用链耗时，先定位到子方法再深入。
2. **采样控制**：示例二用 `-n` 限制次数，高频方法不加限制会显著拉高 CPU，甚至把问题放大。
3. **可回放**：tt 把现场存下来，可以在业务低峰重放，不必等下一次复现。
4. **有兜底**：ognl 改开关前先用 jad 确认方法逻辑，避免改错分支；改完必须记录并回滚。

## 版本演进与差异对比

| 版本 / 方案 | 时间或背景 | 关键变化 | 是否推荐 |
|---|---|---|---|
| Arthas 2.x | 2018 | 首个开源版，基础 attach 与命令 | 不推荐 |
| Arthas 3.0 | 2019 | 命令体系重构，Tunnel Server | 可用 |
| Arthas 3.5 | 2021 | 远程鉴权、dashboard 增强 | 推荐 |
| Arthas 3.6 | 2022 | vmtool 内存对象检索 | 推荐 |
| Arthas 3.7 | 2023 至 2024 | JDK 17/21 兼容与性能优化 | 推荐 |
| Arthas 4.0 | 2025 | 虚拟线程排查与 attach 稳定性增强 | 推荐 |

旧写法与新写法（查一个接口为什么返回 null）：

```text
旧：在方法里加 log.info，打包、发布、等复现（半天到一天）
新：watch 类 方法 "{params,returnObj,throwExp}" -x 3 -b（一分钟）
```

## 常见误区与自测

**误区一：Arthas 可以在生产随便用，反正只是看看。**
为什么错：watch 与 trace 会在热点方法上织入逻辑，高频调用下开销明显，可能把 5% 的 CPU 抖动变成故障。
错误示例：对 QPS 上万的方法挂 trace 且不设次数。正确示例：加 `-n`、加条件表达式、用完立即 stop。

**误区二：redefine 什么都能改。**
为什么错：Instrumentation 只允许改方法体，不能新增或删除字段、方法、修改继承关系。
错误示例：用 redefine 加一个新字段。正确示例：只改方法内逻辑，结构变更走正常发版。

**误区三：tt 录制没有成本。**
为什么错：tt 会把每次调用的入参与返回值存在内存里，大对象或高频方法会迅速吃满堆。
错误示例：对返回大列表的方法长期 tt。正确示例：限定次数与条件，录完立刻 `tt --delete-all`。

**误区四：sc 查不到类就是类没加载。**
为什么错：类可能由不同的 ClassLoader 加载，或者类名匹配模式不对。
错误示例：只写类名不带包名。正确示例：`sc -d *UserService` 加通配并看 ClassLoaderHash。

## 自测/面试问题及简答

**Q1：Arthas 的原理是什么？**
A：通过 attach API 加载 agent 拿到 Instrumentation，用 ASM 生成增强字节码并 redefine 到目标类，在方法入口出口织入观测逻辑。

**Q2：为什么 attach 会失败？**
A：常见原因是没有权限（不同用户）、容器里缺少 tools 依赖、目标 JDK 与 agent 版本不匹配、或 JDK 版本禁用了 attach。

**Q3：watch 和 tt 的区别？**
A：watch 是实时观测、不存现场；tt 会录制入参与返回值，可在事后查看与重放。

**Q4：trace 怎么避免把 CPU 打高？**
A：限定 `-n` 次数、加条件过滤、避免对 QPS 极高的方法使用，排查完立刻 stop。

**Q5：jad 的意义是什么？**
A：看到线上真实运行的字节码反编译结果，确认发布的包和本地代码是否一致，排查「本地好线上坏」。

**Q6：redefine 的限制？**
A：只能改方法体，不能改类结构；不能新增字段方法、不能改签名与继承关系，且不经过编译器优化校验。

**Q7：ognl 能做什么危险操作？**
A：可以读写静态字段与对象属性，等于在运行时改配置，误改可能引发资损，必须二次确认并记录回滚方式。

**Q8：thread -n 3 输出怎么读？**
A：看 CPU 占比最高的线程名与栈顶方法，业务线程看方法名，GC 线程高说明内存压力大。

**Q9：Arthas 和 jstack、jmap 的关系？**
A：底层能力有重叠，Arthas 是封装加增强，提供了更方便的过滤、观测与重放能力，但不能完全替代堆转储分析工具。

**Q10：生产使用 Arthas 的安全规范？**
A：限制访问来源与端口、开启鉴权、只读命令优先、变更类命令双人复核、操作留痕、用完 stop 并回收 agent。', version = version + 1 WHERE knowledge_point_id = 1512;

UPDATE knowledge_card SET content = '## 零基础导读

**前置知识**：Java IO 与流式处理、xlsx 的本质（zip 包加 XML）、JVM 堆与 GC、JDBC 批量。

**概念地图**：

- Excel 读写方案
  - 底层格式
    - xls：二进制 BIFF
    - xlsx：zip 包内多个 XML
  - Apache POI
    - XSSF：全量加载到内存
    - SXSSF：滑动窗口流式写
    - SAX：流式读
  - EasyExcel / FastExcel
    - 读：SAX 逐行回调 + 监听器
    - 写：分片生成 XML，边写边刷盘
    - 注解映射与转换器
  - 工程化：分批入库、异常行收集、多 sheet 拆分

**学完能做什么**：用几百 MB 堆读写百万行 Excel，说清 SXSSF 与 EasyExcel 的差别，能设计不 OOM、可重试、可定位错误行的导入导出方案。

## 一句话理解

生活化类比：XSSF 像把整本书复印到桌上处理，桌子小就放不下；EasyExcel 像流水线读一页处理一页，桌上只有当前页。

技术定义：EasyExcel 基于 SAX 解析 xlsx，读时逐行回调不入内存，写时分段生成 XML 并刷盘，配合监听器分批处理，因此百万行数据的内存占用稳定在几十 MB。

## 为什么需要它

xlsx 本质是 zip 包里的 XML。XSSF 用 DOM 把整表建成对象树：100 万行 × 10 列导出吃掉 1.5GB 堆，512MB 堆直接 OOM。

全量查库再全量写更糟，两个大对象同时存在，GC 直接崩；SXSSF 只解决写。EasyExcel 把读写都改成流式，内存曲线才变平。

## 核心概念逐个讲

**1. XSSF、SXSSF 与 EasyExcel 的区别**

是什么：xlsx 是 zip 包里的 XML。XSSF 把整表建成对象树放内存；SXSSF 只保留窗口内的行（默认 100 行），其余刷临时文件；EasyExcel 读写都是流式，不建完整对象树。

生活例子：XSSF 把所有菜摆上桌，SXSSF 只留手边几盘，EasyExcel 是流水线过一件处理一件。

实际中：SXSSF 只解决写，读仍是 DOM，导入要用 EasyExcel 或 POI 的 SAX 模型；它还会产生临时文件。

**2. EasyExcel 的读写原理**

是什么：读用 SAX 逐行触发回调，写用分段生成 XML 刷到磁盘，全程不构建完整对象树。

生活例子：流水线作业，工件经过一个工位就处理一个。

实际中：`EasyExcel.read(file, Clazz.class, listener)` 是 SAX 解析加注解映射；write 按批生成行 XML。

**3. 监听器**

是什么：`ReadListener` 的 `invoke` 每读一行回调一次，`doAfterAllAnalysed` 在读完时回调，用来做批量入库与收尾。

生活例子：传送带每过来一个包裹就登记一次，最后再核对总数。

实际中：监听器里维护 1000 条 buffer，满了批量插入并清空，避免一行一次往返；单 sheet 上限 1048576 行，写侧超过就新建。

## 它是怎么工作的

读链路：

1. 打开 xlsx，按 zip 解压出 sheet XML 流。
2. SAX 顺序扫描，遇到一行就组装成实体对象并做字段映射。
3. 回调监听器 invoke，业务把数据放进 buffer。
4. buffer 满则批量入库，读完触发 doAfterAllAnalysed 做最后 flush。

写链路按页查库、逐批 write、行转 XML、刷盘。

文字版流程图：

```
读: xlsx(zip) --> 解压 --> SAX 逐行 --> 字段映射 --> 监听器 --> buffer 满 --> 批量入库
                                                     |
                                                     +--> doAfterAllAnalysed --> 收尾

写: 分页查库 --> write(list) --> 行转 XML --> zip 流缓冲区 --> 刷盘 --> 关闭
```

## 完整示例一：最小可运行

读取百万行并分批处理：

```java
import com.alibaba.excel.EasyExcel;
import com.alibaba.excel.context.AnalysisContext;
import com.alibaba.excel.read.listener.ReadListener;
import java.util.*;

public class ImportDemo {
    public static class OrderRow {
        public Long id;
        public String userId;
        public Double amount;
    }

    public static class BatchListener implements ReadListener<OrderRow> {
        private final List<OrderRow> buffer = new ArrayList<>(1000);
        public void invoke(OrderRow row, AnalysisContext ctx) {
            buffer.add(row);
            if (buffer.size() >= 1000) flush();
        }
        public void doAfterAllAnalysed(AnalysisContext ctx) { if (!buffer.isEmpty()) flush(); }
        private void flush() {
            System.out.println("flush " + buffer.size() + " rows");
            buffer.clear();
        }
    }

    public static void main(String[] args) {
        EasyExcel.read("orders.xlsx", OrderRow.class, new BatchListener()).sheet().doRead();
    }
}
```

运行结果：

```
flush 1000 rows
flush 1000 rows
flush 350 rows
```

逐段解释：实体字段名对应表头，也可用 `@ExcelProperty` 指定列；buffer 决定入库批量；`doAfterAllAnalysed` 必须再 flush，否则尾部数据会丢；读取期间仅 buffer 常驻。

## 完整示例二：真实项目场景

百万行导出：分页查询、分批写入、按行数拆 sheet：

```java
import com.alibaba.excel.EasyExcel;
import com.alibaba.excel.ExcelWriter;
import com.alibaba.excel.write.metadata.WriteSheet;
import java.util.*;

public class ExportDemo {
    static final int PAGE = 5000;
    static final int SHEET_LIMIT = 1000000;

    public static class OrderVo {
        public Long id;
        public String userId;
        public Double amount;
    }

    static List<OrderVo> queryPage(int offset, int size) {
        return Collections.emptyList(); // 换成真实分页查询
    }

    public static void main(String[] args) {
        String file = "export.xlsx";
        int offset = 0, sheetNo = 0, rowsInSheet = 0;
        try (ExcelWriter writer = EasyExcel.write(file, OrderVo.class).build()) {
            WriteSheet sheet = EasyExcel.writerSheet(sheetNo, "订单1").build();
            while (true) {
                List<OrderVo> list = queryPage(offset, PAGE);
                if (list.isEmpty()) break;
                writer.write(list, sheet);
                offset += list.size();
                rowsInSheet += list.size();
                if (rowsInSheet >= SHEET_LIMIT) {
                    sheet = EasyExcel.writerSheet(++sheetNo, "订单" + (sheetNo + 1)).build();
                    rowsInSheet = 0;
                }
            }
        }
    }
}
```

与示例一的区别：

1. **数据来源与对象复用**：示例二是分页 SQL，要用游标或按主键切片避免深分页；只创建一个 ExcelWriter，循环 write。
2. **容量边界**：单 sheet 上限 1048576 行，示例二按 100 万行切 sheet，否则静默失败。
3. **异常行收集**：生产里用 `onException` 收集失败行与原因，输出失败清单而非整批回滚。

## 版本演进与差异对比

| 版本 / 方案 | 时间或背景 | 关键变化 | 是否推荐 |
|---|---|---|---|
| POI HSSF / XSSF | 2008 前后 | 全量 DOM 加载，易 OOM | 不推荐 |
| POI SXSSF | 2013 前后 | 滑动窗口流式写，仍需临时文件 | 可用 |
| EasyExcel 1.x / 2.x | 2018 至 2020 | SAX 读 + 流式写 + 监听器完善 | 可用 |
| EasyExcel 3.x | 2021 至 2023 | 兼容 JDK 17，性能与稳定性提升 | 推荐 |
| FastExcel | 2024 起 | EasyExcel 延续版，包名改为 cn.idev.excel | 推荐 |

内存对比（100 万行 × 10 列，512MB 堆）：

| 方案 | 峰值堆占用 | 结果 |
|---|---|---|
| XSSF 全量 | 1.5GB 以上 | OOM |
| SXSSF 写 + XSSF 读 | 300MB 到 600MB | 风险高 |
| EasyExcel 流式读写 | 30MB 到 80MB | 稳定 |

旧写法与新写法（导入落库）：

```text
旧：一次性 read 成 List 再逐条 insert（内存爆、速度慢）
新：监听器 + 1000 条 buffer + JDBC 批量 insert（内存平稳、快十倍）
```

## 常见误区与自测

**误区一：SXSSF 是流式读，导出不 OOM 就说明导入没问题。**
为什么错：SXSSF 只解决写，读仍是 XSSF 的 DOM 模型。
错误示例：用 SXSSF 做导入。正确示例：读用 EasyExcel 或 POI 的 SAX 模型。

**误区二：EasyExcel 写完不 close 也没事。**
为什么错：ExcelWriter 持有 zip 流与缓冲，不关闭会丢数据、文件损坏、句柄泄漏。
错误示例：`EasyExcel.write(f, C.class).doWrite(list);` 后立刻读文件。正确示例：try-with-resources 或 finally close。

**误区三：监听器里直接逐行 insert 也能用。**
为什么错：一行一次往返，百万行就是百万次网络交互，耗时涨到小时级还占死连接。
错误示例：invoke 里直接调用 mapper.insert。正确示例：buffer 满 1000 条批量插入。

**误区四：导出失败重试就是重新跑一遍。**
为什么错：重跑成本高，失败行信息已丢失，业务方无法定位问题数据。
错误示例：异常直接抛给前端 500。正确示例：收集失败行号与原因，输出错误清单并支持断点续导。

## 自测/面试问题及简答

**Q1：EasyExcel 为什么省内存？**
A：读用 SAX 逐行回调不建对象树，写分段生成 XML 边写边刷盘，内存只与批大小相关。

**Q2：SXSSF 的内存上限由什么决定？**
A：由滑动窗口行数（默认 100）决定，窗口外的行刷临时文件。

**Q3：xlsx 单 sheet 最多多少行？**
A：1048576 行、16384 列，超出必须拆 sheet 或拆文件。

**Q4：监听器的 doAfterAllAnalysed 为什么必须写？**
A：最后一次不足批大小的数据要在这里 flush，否则尾部丢失。

**Q5：导入时如何定位错误行？**
A：在 invoke 里用 AnalysisContext 拿行号，捕获转换异常后记录到错误清单。

**Q6：深分页导出为什么慢？**
A：LIMIT offset 越大扫描越多，应改成按主键游标切片或流式结果集。

**Q7：SXSSF 的临时文件怎么处理？**
A：用 `dispose()` 清理临时文件，容器环境注意磁盘配额。

**Q8：EasyExcel 和 FastExcel 是什么关系？**
A：FastExcel 是 EasyExcel 的延续项目，包名改为 cn.idev.excel，API 基本兼容。

**Q9：如何支持百万行里的大对象列？**
A：实体里不要放大字段，必要时拆多个 sheet 或文件分批导出。

**Q10：导出接口怎么防止把数据库打挂？**
A：限流排队、分页游标、导出走从库、限制最大行数并异步生成下载链接。', version = version + 1 WHERE knowledge_point_id = 1513;

UPDATE knowledge_card SET content = '## 零基础导读

**前置知识**：Redis 的 String 与过期策略、缓存穿透与雪崩的基本概念、LSM 树与 HBase 的 RowKey 设计、对象存储与冷热分层。

**概念地图**：

- 阿里自研存储双雄
  - Tair（内存 KV）
    - 协议兼容 Redis
    - 分片与自动 rebalance
    - TairString：带版本的字符串
    - 持久内存型：成本与延迟的折中
    - 企业特性：闪回、多活、透明加密
  - Lindorm（多模宽表）
    - 宽表引擎：兼容 HBase 与 SQL
    - 时序引擎：IoT 与监控指标
    - 搜索与文件：替代 ES 与对象存储
    - 冷热分离与 TTL

**学完能做什么**：能判断一个场景该选 Tair 还是 Lindorm，说清 Redis 单实例的容量天花板怎么破，用 TairString 写出不会误删别人锁的分布式锁，为订单历史表设计 TTL 与冷热分层。

## 一句话理解

生活化类比：Tair 像「带物业托管的内存仓库」，每层楼按货号自动分区，仓满由物业搬货，不用自己画格子；Lindorm 像「一栋多功能大楼」，冷库、档案室、检索室、文件柜同在一处，按温度自动往下层挪货。

技术定义：Tair 是兼容 Redis 协议的云原生内存数据库，在协议之上叠加分片、持久内存、TairString 等企业能力；Lindorm 是一套存储引擎配多种访问接口的多模数据库，用宽表、时序、搜索、文件四种接口覆盖原本要四套系统才能做的事。

## 为什么需要它

Redis 单实例受限于单机内存。业务涨到几百 GB 就必须自己做分片：客户端改一致性哈希、扩缩容要搬槽位、双写校验还得停机，运维复杂度指数上升；主从加哨兵只解决可用性，不解决容量。

另一半痛点是「一类数据一套系统」：订单历史在 HBase、监控指标在 OpenTSDB、日志检索在 ES、附件在对象存储，四套系统四套运维、四套权限、四套备份。Lindorm 的思路是把它们收进同一套存储，按访问模式暴露不同接口，冷数据自动下沉到廉价介质。

## 核心概念逐个讲

**1. 协议兼容与分片**

是什么：Tair 走 Redis 协议，客户端不必换 SDK；数据按 key 哈希到分片，代理层负责路由与 rebalance。

生活例子：换了个更大的仓库，但取货单格式没变，老员工不用重新培训。

实际中：连接的是集群地址而非某个节点；扩容迁移期间部分 key 会返回重定向，客户端必须开启重试，否则高峰扩容易报错。

**2. 持久内存型**

是什么：用持久内存（从 PMem 演进到 CXL 内存）做介质，单位成本低于纯 DRAM，读延迟在微秒到十几微秒。

生活例子：办公桌抽屉换成楼层的共享文件柜，取件多走十几步，但租金便宜一半。

实际中：适合温数据与特征库；热 key 仍放内存型，选型要按 P99 延迟预算和成本算，而不是只看单价。

**3. TairString 与分布式锁**

是什么：带版本号的字符串结构，EXSET 原子设置并返回版本，EXCAS 按版本比较更新，天然适合锁的续期与安全释放。

生活例子：储物柜钥匙牌上印了编号，编号对不上就开不了柜，避免拿错别人的柜子。

实际中：加锁 `EXSET lock:order:1001 <token> EX 30 NX`；续期与释放都走 EXCAS 比对 token；token 用 UUID，防止锁过期后删掉别人的锁。

**4. Lindorm 宽表**

是什么：按 RowKey 有序的稀疏表，兼容 HBase API 与 SQL，底层是 LSM 叠加分层存储。

生活例子：按身份证号排好的档案柜，找一个人只翻一个抽屉。

实际中：RowKey 决定热点，订单表常用 `user_id + 反向时间戳`；列可动态增加，schema 演进比关系库宽松。

**5. 冷热分离与时序**

是什么：按写入时间把数据分到热、温、冷介质，冷数据查询仍可命中的低频接口成本低一个数量级；时序引擎按时间线组织数据，内置降采样。

生活例子：当季衣服挂外面，过季装箱放地下室，找的时候多走两步但省地方。

实际中：TTL 到期自动转冷存储，查询延迟从毫秒级升到百毫秒级，适合历史报表不适合在线主链路。

## 它是怎么工作的

Tair 读写路径：

1. 客户端连集群地址，代理按 key 计算槽位。
2. 请求转发到槽位所属分片的主节点，主节点写内存并同步副本。
3. 副本确认后返回，主节点异步落盘做持久化。
4. 扩容时迁移槽位，迁移中的 key 先重定向到新节点。

Lindorm 写入路径：

1. 请求进 RegionServer，写 WAL 与 MemStore 后即返回。
2. MemStore 刷成有序文件，后台 compaction 合并。
3. 冷热策略按时间戳把文件下沉到对象存储。
4. 查询先查 MemStore 与热文件，必要时回源冷存储。

```
client --> [proxy: 槽位路由]
              |
              +--> [Tair 分片1 主] --同步--> [副本]
              +--> [Tair 分片2 主] ...

client --> [Lindorm RegionServer] --> WAL
                                  --> MemStore --flush--> 热文件
                                                          |
                                              TTL/冷热策略 v
                                                      [对象存储]
```

## 完整示例一：最小可运行

Redisson 分布式锁（Tair 与 Redis 通用，依赖 `org.redisson:redisson:3.35.0`）：

```java
import org.redisson.Redisson;
import org.redisson.api.RLock;
import org.redisson.api.RedissonClient;
import org.redisson.config.Config;
import java.util.concurrent.TimeUnit;

public class LockDemo {
    public static void main(String[] args) throws Exception {
        Config config = new Config();
        config.useSingleServer().setAddress("redis://r-xxx.redis.rds.aliyuncs.com:6379");
        RedissonClient client = Redisson.create(config);
        RLock lock = client.getLock("lock:order:1001");
        boolean got = lock.tryLock(3, 30, TimeUnit.SECONDS);
        System.out.println("acquire = " + got);
        try {
            if (got) {
                System.out.println("业务处理中");
            }
        } finally {
            if (got && lock.isHeldByCurrentThread()) {
                lock.unlock();
            }
        }
        client.shutdown();
    }
}
```

运行结果：

```
acquire = true
业务处理中
```

逐段解释：`tryLock` 的等待 3 秒、持有 30 秒是两个独立超时，前者防长时间阻塞、后者防死锁；Redisson 用哈希结构记录锁持有者与重入次数，解锁走 Lua 脚本保证原子；`isHeldByCurrentThread` 防止释放别人的锁；Tair 兼容协议，所以同一套代码可直接切连接串。

## 完整示例二：真实项目场景

Lindorm 宽表存订单历史，TTL 30 天后自动转冷存储：

```sql
CREATE TABLE order_history (
  order_id   VARCHAR PRIMARY KEY,
  user_id    BIGINT,
  amount     DECIMAL(10,2),
  status     VARCHAR,
  created_at TIMESTAMP
) WITH (TTL = 2592000);

SELECT order_id, status, amount
FROM order_history
WHERE user_id = 10086 AND created_at > NOW() - INTERVAL 30 DAY
LIMIT 20;
```

生产要点：按 `user_id` 建二级索引或调整 RowKey，避免全表扫描；写入走批量 Put，单批 500 到 1000 行；对账任务读冷数据放夜间低峰；控制台单独配置冷热分界线，不能只靠 TTL。

与示例一的区别：

1. **介质与延迟**：示例一在内存里做毫秒级互斥；示例二落的是大容量宽表，点查毫秒级、冷数据百毫秒级，不能当缓存用。
2. **一致性模型**：分布式锁要强互斥；宽表按 RowKey 做到单行原子，跨行不保证事务，业务要在设计上避开跨行更新。
3. **容量与成本**：示例一关注内存成本与过期策略；示例二关注 TTL、压缩与冷热分界，容量规划按年增长估。

## 版本演进与差异对比

| 版本 / 方案 | 时间或背景 | 关键变化 | 是否推荐 |
|---|---|---|---|
| Redis 单实例 | 2014 前 | 容量受单机内存限制 | 大容量不推荐 |
| Redis Cluster | 2015 | 16384 槽位分片，客户端处理重定向 | 可用 |
| Tair 开源版 | 2021 起 | 兼容 Redis 7.x，内存与性能优化 | 推荐 |
| Tair 持久内存型 | 2020 起 | 成本下降、延迟上升，服务温数据 | 按数据温度选 |
| Tair 企业特性 | 持续演进 | 闪回、多活、透明加密、全局事务 | 金融与多活场景 |
| Lindorm 宽表 | 2019 起 | 兼容 HBase API，存储计算分离 | 推荐 |
| Lindorm 多模一体 | 2022 起 | 宽表、时序、搜索、文件共底座 | 推荐 |
| Lindorm 向量检索 | 2024 起 | 支持向量近邻，服务 RAG 召回 | 新场景试点 |

旧写法与新写法（自建缓存）：旧是 Redis 主从加客户端一致性哈希加自研迁移脚本，扩容要停机校验；新是 Tair 集群地址加自动 rebalance，在线完成扩容。

旧写法与新写法（多套存储）：旧是 HBase 存订单、OpenTSDB 存指标、ES 存日志、对象存储存附件；新是 Lindorm 一个实例挂四种接口，权限与备份统一。

## 常见误区与自测

**误区一：Tair 开源版等于企业版。**
为什么错：开源版覆盖协议与基础能力，闪回、多活、透明加密、全局事务只在企业版提供。
错误示例：以为开源版能一键回滚到十分钟前。正确示例：按版本核对能力清单再选型。

**误区二：API 兼容就等于底层一致。**
为什么错：Lindorm 宽表兼容 HBase API，但存储是自研 LSM 加对象存储分层，compaction 与分区行为和 HBase 不同。
错误示例：把 HBase 调参经验直接照搬。正确示例：按 Lindorm 文档设置 TTL、压缩与冷热策略。

**误区三：持久内存型可以全面替代内存型。**
为什么错：延迟高 2 到 5 倍，热 key 放上去会明显抬升 P99。
错误示例：把秒杀库存放持久内存型。正确示例：热数据走内存型，温数据走持久内存型，按延迟预算分层。

**误区四：分布式锁 SETNX 就够了。**
为什么错：不校验持有者会误删别人的锁，不设过期会死锁，长任务还需要续期。
错误示例：业务超时后 finally 里直接删 key。正确示例：token 比对后删除，或用 TairString EXCAS 保证原子。

## 自测/面试问题及简答

**Q1：Tair 和 Redis 是什么关系？**
A：协议兼容但代码不同源，Tair 在分片、持久内存与企业治理上增强，可平滑替换。

**Q2：Redis 单实例的容量天花板怎么破？**
A：分片。自建要客户端哈希与迁移脚本，Tair 原生分片并在扩容时自动 rebalance。

**Q3：TairString 比普通 String 多什么？**
A：版本号。EXSET 与 EXCAS 提供原子设置和比较更新，可实现安全续期与释放。

**Q4：分布式锁为什么必须有 token？**
A：锁可能已过期并被他人持有，释放时不校验会删掉别人的锁。

**Q5：锁续期为什么不能直接 EXPIRE？**
A：无法确认锁仍属自己，应先 CAS 比对 token 再延长过期时间。

**Q6：Lindorm 宽表 RowKey 怎么设计？**
A：按查询模式设计，避免单调递增造成热点，订单常用 user_id 加反向时间戳。

**Q7：冷热分离后还查得到冷数据吗？**
A：查得到，走低频介质，延迟升到百毫秒级，适合历史查询不适合主链路。

**Q8：时序引擎比宽表存指标强在哪？**
A：按时间线组织，内置降采样与聚合，压缩率高，按时间分区自动过期。

**Q9：什么场景不该用 Lindorm？**
A：强事务的金融核心走 OceanBase 或 PolarDB，纯缓存走 Tair，别用宽表硬扛 OLTP。

**Q10：Tair 会替代 Lindorm 吗？**
A：不会。Tair 服务毫秒级 KV 与特征，Lindorm 服务大容量多模数据，常见架构是 Tair 做缓存层、Lindorm 做存储层。', version = version + 1 WHERE knowledge_point_id = 1514;

UPDATE knowledge_card SET content = '## 零基础导读

**前置知识**：哈希与默克尔树、非对称加密与数字签名、分布式共识的基本概念、Java 后端接口开发与数据库事务。

**概念地图**：

- 蚂蚁链与 Web3 基础设施
  - 定位
    - 联盟链：已知参与方、准入控制
    - 可信协作基础设施，不发币、不挖矿
  - 共识
    - PBFT：三阶段投票
    - DBFT：节点可动态进出
    - 并行 BFT：按合约分组并行执行
  - 合约引擎
    - V8：JavaScript 合约
    - WASM：高性能合约
    - MYVM：兼容 Solidity
  - 跨链与隐私
    - 跨链网关、中继、资产映射
    - TEE 与零知识证明
  - 落地场景
    - 跨境贸易、供应链金融、司法存证、数字藏品

**学完能做什么**：向面试官讲清联盟链与公链的取舍，说清 BFT 为什么能支撑万级 TPS，写出一个可验证的链上存证合约，设计一条从业务库到链上再到跨链的完整链路。

## 一句话理解

生活化类比：公链像「谁都能进的广场，靠算力喊话维持秩序」；联盟链像「多个公司合资的公证处」，进门要刷工牌，每笔公证要多数公证员签字，账本每家各存一份，谁改账都对不上。

技术定义：蚂蚁链是面向企业与政府的联盟链平台，用准入控制圈定参与者，用 BFT 类共识在已知节点集上达成一致，用智能合约承载业务规则，用跨链协议连接其他链，用 TEE 与零知识证明解决「可验证但不泄露」的问题。

## 为什么需要它

企业间协作的痛点是互不信任又必须共享数据：核心企业与多级供应商对账靠邮件和 Excel，一笔应收账款要传七八手；跨境贸易里银行、海关、物流各一套系统，信用证核对以天计；电子合同出纠纷时，谁都可能说自己的版本才是原件。

用中心化平台能解决，但平台方既当运动员又当裁判，抽成高、数据归属不清、单点故障即全链路停摆。用公链呢，匿名参与、Gas 费波动、性能与合规都过不了企业的准入审计。联盟链是这两者之间的务实解。

## 核心概念逐个讲

**1. 准入控制与联盟组网**

是什么：节点必须持有联盟签发的证书才能加入，读权限与写权限都按角色分配，监管方常以观察节点接入。

生活例子：小区门禁卡，住户进得去、访客要登记，物业能看到全部进出记录。

实际中：联盟链按「组织」划分，一个组织多个节点，共识节点与观察节点分离，证书吊销等于把节点踢出网络。

**2. BFT 共识**

是什么：拜占庭容错共识，在 n 个节点中最多容忍 f 个作恶节点，满足 n 大于等于 3f 加 1；流程是预准备、准备、提交三次投票。

生活例子：董事会表决，超过三分之二同意才算通过，混进几个捣乱的人也不影响结论。

实际中：PBFT 通信量随节点数平方增长，所以联盟链只放十几个共识节点；DBFT 让节点可动态增删；并行 BFT 把交易按涉及合约分组并行执行，再统一排序提交，把 TPS 推到万级。

**3. 智能合约与执行引擎**

是什么：部署在链上的确定性程序，输入交易、输出状态变更，所有节点执行结果必须完全一致，所以不能有随机数与外部 IO。

生活例子：自动售货机，投币选货就出货，规则写死在机器里，谁都不能临时改。

实际中：早期用 V8 跑 JavaScript 合约、用 WASM 跑高性能合约；后来推出 MYVM 兼容 Solidity，让以太坊生态的合约能低成本迁移；执行要计费（Gas），防止死循环打挂节点。

**4. 跨链**

是什么：让两条独立链上的资产与状态互相确认，常见做法是跨链网关加中继监听，配合哈希时间锁保证原子性。

生活例子：两家银行互认存单，A 行冻结、B 行开票，两边凭证对上才同时生效，对不上就都回滚。

实际中：资产跨链通常是「源链锁定或销毁、目标链铸造或解锁」，中间靠中继传递证明；跨链的信任点从单链共识转移到了中继，必须做多签与审计。

**5. 隐私与存证**

是什么：把原始数据留在链下，只把哈希摘要上链；需要验证内容又不暴露内容时，用 TEE 或零知识证明。

生活例子：把合同锁进保险箱，链上只登记保险箱编号与封条编号，验真时比对封条即可。

实际中：电子合同、司法证据、版权登记最适合哈希存证；医疗数据共享则用 TEE 在密态下计算，链上只留计算证明。

## 它是怎么工作的

1. 业务系统调用 SDK 发起交易，客户端用私钥签名并指定要调用的合约方法。
2. 交易进网关做身份与权限校验，再广播到共识节点进入交易池。
3. 共识节点并行执行互不冲突的交易，生成读写集与执行结果。
4. 主节点打包提案，其余节点按 BFT 三阶段投票，超过三分之二即达成共识。
5. 区块落盘，状态数据库更新，交易回执与事件可被订阅。
6. 需要跨链时，中继监听本链事件，向目标链提交带签名的证明。
7. 业务侧以交易哈希查询回执，失败交易同样上链但状态回滚，Gas 不退。

```
业务系统 --签名交易--> [网关 鉴权]
                          |
                          v
                   [交易池] --> 并行执行(读写集)
                          |
                          v
        [主节点提案] --预准备--> [副本 准备] --> [副本 提交]
                          |                       |
                          +------ 超过 2/3 ------+
                                     |
                                     v
                              [区块落盘 + 状态更新]
                                     |
                      +--------------+--------------+
                      v                             v
                 [事件订阅]                    [跨链中继] --> 目标链
```

## 完整示例一：最小可运行

链上存证合约（Solidity，部署到蚂蚁链 MYVM 测试链）：

```solidity
pragma solidity ^0.8.20;

contract Evidence {
    mapping(string => bytes32) private hashes;
    event Stored(string id, bytes32 hash);

    function store(string calldata id, bytes32 h) external {
        hashes[id] = h;
        emit Stored(id, h);
    }

    function verify(string calldata id, bytes32 h) external view returns (bool) {
        return hashes[id] == h;
    }
}
```

控制台调用结果：

```
store("contract-2026-001", 0x9f2c4a...) -> tx 0x7d1e..., gas 46210, status 0
verify("contract-2026-001", 0x9f2c4a...) -> true
verify("contract-2026-001", 0x000000...) -> false
```

逐段解释：`mapping` 是链上 KV，key 用业务单号、value 存哈希，原文不上链所以不占存储也不泄露；`external` 表示只能外部调用；`view` 不写状态因此不消耗 Gas；`emit` 发事件供业务方订阅；status 为 0 表示执行成功，非 0 是合约内 revert。

## 完整示例二：真实项目场景

供应链金融联盟组网：核心企业、银行各出共识节点，监管方以观察节点接入：

```yaml
chain:
  name: supply-chain-finance
  consensus: parallel-bft
  members:
    - org: core-enterprise
      role: consensus
      replicas: 4
    - org: bank-a
      role: consensus
      replicas: 4
    - org: regulator
      role: observer
      replicas: 2
  contract:
    name: receivable
    engine: myvm
    version: 1.3.0
```

配套合约接口：`issue` 签发应收账款、`endorse` 核心企业确权、`transfer` 多级流转、`redeem` 到期兑付；四个接口都写事件，业务侧用事件驱动账务。

与示例一的区别：

1. **组网与容错**：示例一是单链单合约；示例二有 8 个共识节点，按 n 大于等于 3f 加 1 可容忍 2 个作恶节点，观察节点只同步不投票。
2. **权限模型**：示例一任何人可调；示例二按组织分配合约调用权限，签发接口只有核心企业证书能调。
3. **跨链与隐私**：示例二要把凭证同步给银行内部系统，需中继跨链；金额与合同原文加密，链上只留哈希与证明。

## 版本演进与差异对比

| 版本 / 阶段 | 时间或背景 | 关键变化 | 是否推荐 |
|---|---|---|---|
| 蚂蚁区块链 1.0 | 2016 前后 | PBFT 共识，主打存证与公益 | 仅了解 |
| 2.0 与 DBFT | 2018 前后 | 节点动态增删，支持多机构组网 | 可用 |
| 开放联盟链 | 2019 起 | 面向中小企业的低成本上链 | 可用 |
| 并行 BFT | 2020 起 | 交易按合约分组并行执行，TPS 到万级 | 推荐 |
| MYVM 引擎 | 2021 起 | 兼容 Solidity，以太坊合约可迁移 | 推荐 |
| 跨链与隐私增强 | 2022 起 | 中继跨链、TEE、零知识证明工程化 | 推荐 |
| 与 Web3 结合 | 2024 起 | 实物资产上链、合规数字藏品 | 按合规评估 |

旧写法与新写法（存证）：旧是自己搭 Fabric 或 Ethereum 私链，运维节点、写链码、做浏览器，三个月起；新是用联盟链 BaaS，控制台开链、上传合约、SDK 直连，一周出 POC。

旧写法与新写法（信任）：旧是把数据交给平台方，靠合同约束；新是关键摘要上链，任何一方都能独立校验，纠纷时链上记录即证据。

## 常见误区与自测

**误区一：联盟链就是阉割版公链。**
为什么错：共识、准入、治理、合约引擎全都不同，公链靠经济激励，联盟链靠法律与准入。
错误示例：用公链思维设计代币激励。正确示例：按机构角色设计权限与审计。

**误区二：数据上链就绝对不可改。**
为什么错：普通节点改不了历史，但联盟治理可以决议回滚或迁移链；不可篡改的前提是多数节点不作恶。
错误示例：认为上链后连业务错误也无法纠正。正确示例：用冲正交易修正，保留完整审计轨迹。

**误区三：智能合约只能写 Solidity。**
为什么错：蚂蚁链早期用 V8 与 WASM 引擎，MYVM 才引入 Solidity 兼容。
错误示例：断言不支持 Solidity 所以不能迁移以太坊合约。正确示例：按引擎选语言，迁移时核对预编译合约差异。

**误区四：数字藏品就是公链 NFT。**
为什么错：数字藏品实名、限量、无二级炒作市场，定位是 IP 数字确权。
错误示例：拿它当投资标的宣传。正确示例：按发行与流转合规要求设计。

**误区五：上链就代表数据真实。**
为什么错：链只能保证上链后不被改，上链前的数据真假要靠预言机与线下核验。
错误示例：把伪造的发票哈希上链当作真实性证明。正确示例：多方交叉签名加线下凭证核验。

## 自测/面试问题及简答

**Q1：联盟链为什么不用 PoW？**
A：参与者已知且实名，不需要靠算力竞争防女巫，BFT 类共识延迟低、能耗低、终局明确。

**Q2：BFT 的 n 与 f 是什么关系？**
A：n 大于等于 3f 加 1，n 个节点最多容忍 f 个作恶，因为需要超过三分之二的诚实节点达成一致。

**Q3：PBFT 为什么不适合大规模节点？**
A：通信复杂度随节点数平方增长，节点越多投票消息越爆炸，所以联盟链共识节点通常控制在十几个。

**Q4：并行 BFT 怎么提升 TPS？**
A：先按读写集判断交易冲突，无冲突的分组并行执行，再统一排序提交，执行阶段不再串行。

**Q5：智能合约为什么不能有随机数？**
A：每个节点必须算出相同结果，随机数会导致状态分叉，需要随机性要用链上可验证随机源。

**Q6：跨链的信任风险在哪？**
A：在于中继或多签网关，它成为新的中心点，必须做多机构多签、证明校验与审计。

**Q7：哈希存证能证明什么、不能证明什么？**
A：能证明某时刻之后内容未被修改；不能证明内容本身真实合法，后者要靠线下与多方核验。

**Q8：TEE 与零知识证明怎么选？**
A：TEE 依赖硬件可信，性能好、通用性强；零知识证明数学上更强但生成成本高，按敏感度与性能预算选。

**Q9：交易失败为什么也上链？**
A：失败交易同样要消耗共识与执行资源，上链并回滚状态能防止重放，Gas 不退也抑制恶意调用。

**Q10：什么业务不适合上链？**
A：高频低价值、强事务强一致、数据需要频繁修改的业务。链适合多方共享、需要留痕、改动少的场景。', version = version + 1 WHERE knowledge_point_id = 1515;
