-- V27: 新增领域 80（Kafka 深度原理），补充入门层之外的高级主题
INSERT INTO knowledge_domain (id, name, tech_stack, sort_order) VALUES
(80, 'Kafka 深度原理与实践', 'java', 80);

INSERT INTO knowledge_point (id, domain_id, parent_id, name, difficulty, frequency, description) VALUES
(1535, 80, 0, 'Kafka 消费者组 Rebalance 原理', 5, 5, '消费者加入或退出触发分区重分配、Sticky Assignor、常见问题与调优'),
(1536, 80, 0, 'Kafka 消息积压排查与处理', 4, 5, 'Consumer Lag 监控、根因分析、扩容、限流、跳过毒消息'),
(1537, 80, 0, 'Kafka Exactly-Once 语义实现', 5, 5, '幂等生产者、事务（abort/commit/InitProducerId）、跨主题原子性'),
(1538, 80, 0, 'Kafka Streams 流处理编程', 4, 4, 'KStream/KTable、窗口、Join、拓扑构建、状态存储'),
(1539, 80, 0, 'Kafka 运维：分区规划与集群调优', 5, 4, '分区数估算、Broker 配置调优、磁盘选择、容量规划'),
(1540, 80, 0, 'Kafka 监控体系：关键指标全解', 4, 4, 'Broker/Producer/Consumer 三层 JMX 指标、Prometheus + Grafana');

INSERT INTO knowledge_card (knowledge_point_id, title, content, source_ref) VALUES
(1535, 'Kafka 消费者组 Rebalance 原理', '## 什么是 Rebalance
消费者组内**消费者数量变化**（加入、退出、宕机）或**订阅 Topic 的分区数变化**时，Kafka 会触发 Rebalance——**把所有分区重新分配给组内所有活跃消费者**。Rebalance 期间整个消费者组会暂停消费（Stop The World），从几秒到几分钟不等。

## Rebalance 触发条件
| 触发条件 | 说明 |
|---|---|
| 消费者加入组 | 新消费者 JoinGroup，组内所有消费者参与 Rebalance |
| 消费者离开组 | 主动关闭或超时（默认 Session Timeout 10s 没发心跳） |
| 消费者心跳停止 | 超过 heartbeat.interval.ms（默认 3s）没发心跳 |
| Topic 分区数变化 | 手动或自动扩分区（Kafka 只能加不能减） |
| 消费者处理太慢 | 超过 max.poll.interval.ms（默认 5min）没拉消息，被认为“死掉” |

## 三种分区分配策略（Assignor）
| 策略 | 算法 | 优点 | 缺点 |
|---|---|---|---|
| **RangeAssignor**（默认） | 按 Topic 范围分配：每个消费者拿到连续的分区范围 | 简单、无分区倾斜 | 多个 Topic 时分区可能集中分配给少数消费者 |
| **RoundRobinAssignor** | 所有 Topic 的分区轮询分配给消费者 | 分区分布均匀 | 消费者退出时可能大面积重分配 |
| **StickyAssignor**（推荐） | 尽量保持已有分配不变，只在必要时调整 | **Rebalance 影响最小**、消费者退出时只重分配它持有的分区 | 算法复杂 |

## Rebalance 的 Stop-The-World 问题
Rebalance 期间组内所有消费者**停止消费、提交 offset、加入 Group、等待新分配**。生产上最影响消费延迟的就是 Rebalance。

### 优化手段
1. **使用 StickyAssignor**——重分配量最小。
2. **调大 Session Timeout**：避免网络抖动误判消费者挂了（`session.timeout.ms=30000`）。
3. **调大 Max Poll Interval**：避免慢消费被踢出组（`max.poll.interval.ms=600000`）。
4. **减小 Rebalance 耗时**：`max.poll.records` 别设太大（默认 500），否则处理时间长了 Rebalance 来不及完成。
5. **避免频繁重启消费者实例**：滚动发布时分批重启，不要一次性全部停止。

## Java 代码配置示例
```properties
# 消费者配置
session.timeout.ms=30000          # 心跳超时：30s 没发心跳算挂掉
heartbeat.interval.ms=10000       # 心跳间隔，通常为 timeout 的 1/3
max.poll.interval.ms=600000       # 两次 poll 间隔上限，超过则 Rebalance
partition.assignment.strategy=org.apache.kafka.clients.consumer.StickyAssignor
```

## 面试易错点
1. Rebalance **暂停整个消费者组**——不是只暂停新加入或退出的那个消费者。这是 Kafka 消费端最严重的性能问题之一。
2. Session Timeout 与 Heartbeat Interval 的关系：Heartbeat Interval 必须 < Session Timeout，通常设为 1/3（如 30s timeout 配 10s heartbeat）。
3. 消费慢导致 Rebalance：如果业务处理一条消息要 10 秒，而 max.poll.interval.ms 默认 5 分钟，拉一批 500 条处理要 5000 秒 >> 5 分钟，肯定被踢出组。要么调大 interval、要么减少 poll.records、要么优化处理速度。
4. **消费者数量不能超过分区数**——超过的消费者会空闲。比如 8 个分区最多 8 个消费者实例能同时分到分区。', 'Kafka 官方文档（kafka.apache.org）、2026 Kafka 面试指南、阿里云 Kafka Rebalance 避坑'),

(1536, 'Kafka 消息积压排查与处理', '## 什么是积压（Consumer Lag）
Consumer Lag = Topic 当前最大 Offset（Log End Offset）- 消费者组的 Committed Offset。Lag 越大，说明未消费的消息越多。

## 积压根因分析框架
积压的本质只有一个：**生产速度 > 消费速度**。但为什么消费速度慢？按排查顺序：

### Step 1：监控告警
用 Kafka Manager、Burrow、Prometheus + JMX Exporter 监控 Consumer Lag。**Lag 的绝对值不是唯一告警依据，Lag 的变化速度同样重要**——Lag 稳定在 1000 以内可能正常（生产与消费有时间差），Lag 持续上升才是积压。

### Step 2：定位哪个 Topic 的哪个分区
```bash
# Kafka 命令行查询 Lag
kafka-consumer-groups --bootstrap-server localhost:9092 \
    --describe --group my-group
# 输出每个 Topic 每个分区的 CURRENT-OFFSET / LOG-END-OFFSET / LAG
```

### Step 3：找根因（按可能性排序）
| 可能原因 | 排查方法 | 典型场景 |
|---|---|---|
| **消费者实例挂掉或卡了** | 看消费者进程是否活着、GC 日志、线程 dump | OOM、死锁、DB 连接池耗尽 |
| **业务处理太慢** | 单条消息处理耗时（`stop-watch`） | 同步调用下游、DB 慢查询、外部 API 超时 |
| **分区数太少** | 消费者数达到分区数时再加消费者没用 | 原来分区规划低估了流量 |
| **生产方突发流量** | 看 Broker 入流量监控 | 双 11、定时任务批量发消息 |
| **Rebalance 频繁** | 看 Consumer 日志有无 Rebalance 记录 | 心跳超时、实例频繁重启 |
| **毒消息阻塞** | 某条消息消费异常后一直重试 | 反序列化失败、数据脏 |

### Step 4：处理方案
| 方案 | 适用场景 | 风险 |
|---|---|---|
| **临时扩容消费者** | 分区数够、临时流量洪峰 | 消费者数不能超过分区数 |
| **增加分区数** | 分区数不够、长期不足 | 只能加不能减；新分区触发 Rebalance；已有分区的 key 分布会变 |
| **跳过毒消息** | 特定分区被一条坏消息卡住 | 会丢一条消息，业务要能容忍（或发死信队列） |
| **降级消费逻辑** | 业务处理太慢 | 临时简化逻辑，业务要能降级 |
| **限流生产者** | 生产方突发流量 | 影响生产方业务，要评估 |

### 跳过毒消息的方法
```java
// 手动提交 offset 跳过某条消息
KafkaConsumer<String, String> consumer = ...;
consumer.subscribe(topics);

while (true) {
    ConsumerRecords<String, String> records = consumer.poll(Duration.ofSeconds(1));
    for (ConsumerRecord<String, String> record : records) {
        try {
            process(record);                       // 正常处理
            consumer.commitSync();                 // 成功才提交
        } catch (Exception e) {
            log.error("毒消息 offset={}，跳过", record.offset(), e);
            // 跳到下一条 offset（跳过这条毒消息）
            consumer.seek(record.topicPartition(), record.offset() + 1);
            consumer.commitSync();
        }
    }
}
```

## 长期预防
- **监控告警**：Lag 持续上升 10 分钟以上 + 分区级告警。
- **死信队列（DLQ）**：消费失败 N 次后把消息发到 DLQ，不阻塞主队列。
- **分区规划留冗余**：实际分区数 = 峰值 QPS / 单分区承载 QPS × 2。
- **消费者健康检查**：定时检查消费者线程是否卡死，自动重启。

## 面试易错点
1. Lag 的绝对值不重要，**变化趋势**才重要。Lag 100 万但稳定不动可能只是历史积压；Lag 从 100 持续涨到 10 万说明正在积压。
2. 跳过毒消息必须 **seek + commit 结合**——只 seek 不 commit，重启后仍会从未提交的 offset 消费。
3. **消费者数 > 分区数时再加消费者没用**——多出来的消费者会空闲。积压严重先看分区数够不够。
4. 扩容消费者只能解决**水平扩展性问题**——如果每条消息处理本身就慢（单条 10 秒），还要优化业务逻辑和下游依赖。', 'Apache Kafka 官方运维文档、Kafka Manager、Burrow Lag 监控、阿里云 Kafka 积压处理'),

(1537, 'Kafka Exactly-Once 语义：从幂等到事务', '## 三种投递语义
| 语义 | 含义 | Kafka 实现 |
|---|---|---|
| **At Most Once** | 可能丢，不会重复 | 不关心确认，发完就忘 |
| **At Least Once** | 可能重复，不会丢 | acks=all + 手动提交 offset + 失败重试 |
| **Exactly Once** | 恰好一次，不丢不重 | **幂等生产者（单分区）+ 事务（跨分区）** |

## 幂等生产者（Idempotent Producer）
开启 `enable.idempotence=true` 后：
- Kafka 自动给每个 Producer 分配一个唯一 PID（Producer ID）。
- 每条消息带上 `<PID, Sequence Number>`。
- Broker 端维护每个 PID 在每个分区的最大 Sequence Number。
- 如果重复消息（PID + Sequence 相同），Broker 直接丢弃。

```properties
# 幂等生产者配置
enable.idempotence=true
acks=all                    # 必须配合 acks=all，否则可能丢
retries=3                   # 自动重试，因为有幂等所以可以开
max.in.flight.requests.per.connection=5  # 限制在途请求数，避免超时后重排
```

### 幂等生产者能保证什么
- **单分区内 Exactly-Once**：同一个 Topic 的同一个分区，重试的消息不会重复。
- **多分区不保证跨分区原子性**：如果 Producer 同时发分区 A 和分区 B，一个成功、一个失败，无法仅靠单分区幂等保证整体 Exactly-Once。

## Kafka 事务（Transactional API）
Kafka 事务在幂等基础上加了一层跨分区的原子性，原理是**两阶段提交 + Transaction Coordinator**。
```
Producer
  ├─ 1. initTransactions()：向 Broker 申请 PID + Transactional ID + Epoch
  ├─ 2. beginTransaction()：开始事务
  ├─ 3. send() 多个 Topic/Partition：每条消息带事务标记
  ├─ 4. commitTransaction() / abort()：两阶段提交到所有相关 Partition
  └─ 5. Producer 断开：Transaction Coordinator 超时后 abort 未完成的事务
```

### 消费者端隔离
开启事务后，消费者要配置 `isolation.level=read_committed`，否则会看到未提交或已中止的消息（脏读）。
```java
// 生产者代码
Properties props = new Properties();
props.put(ProducerConfig.ENABLE_IDEMPOTENCE_CONFIG, "true");
props.put(ProducerConfig.TRANSACTIONAL_ID_CONFIG, "order-service-txn-1");

KafkaProducer<String, String> producer = new KafkaProducer<>(props);
producer.initTransactions();

try {
    producer.beginTransaction();
    producer.send(new ProducerRecord<>("order-topic", orderMsg));
    producer.send(new ProducerRecord<>("inventory-topic", inventoryMsg));
    producer.commitTransaction();
} catch (Exception e) {
    producer.abortTransaction();
} finally {
    producer.close();
}

// 消费者配置
consumerProps.put(ConsumerConfig.ISOLATION_LEVEL_CONFIG, "read_committed");
```

### 事务 vs 幂等的选择
| 需求 | 选择 | 理由 |
|---|---|---|
| 单 Topic 单分区不丢不重 | 幂等生产者 | 简单、性能好、配置成本低 |
| 多 Topic / 多分区原子性 | Kafka 事务 | 跨分区要么全成功要么 abort |
| 还要和外部系统（DB）一起原子提交 | **Kafka 事务单独做不到** | Kafka 事务只管消息，DB 要另外想办法（Saga、本地消息表、Seata） |

## 面试深挖
- Transactional ID 要**稳定、唯一**——Producer 重启后用同一个 ID 就能恢复之前的事务状态（Epoch 防僵尸）。
- Kafka 事务本质是两阶段提交，但**不自动保证业务端到端 Exactly-Once**——生产、Broker、消费及外部副作用必须整体设计。
- 消费者的 `read_committed` 隔离级别会增加延迟——要等事务提交后才能拉到消息，对实时性有影响。', 'Kafka 官方事务文档（kafka.apache.org）、2026 Kafka 面试指南、阿里云 Kafka Exactly-Once'),

(1538, 'Kafka Streams：轻量级流处理库', '## 定位
Kafka Streams 是 Kafka 生态自带的**轻量级流处理库**（不是独立服务，而是 Java 库），适合做无状态或有状态的实时数据处理：ETL、实时指标、窗口聚合、Join 等。与 Flink/Spark Streaming 比，Kafka Streams 不依赖外部计算集群（直接连接 Kafka 集群）、学习曲线低，但复杂算子能力不如 Flink。

## 核心抽象
| 抽象 | 说明 | 类比 |
|---|---|---|
| **KStream** | 事件流（无界序列、可重复、可回溯） | 数据库的 append-only 日志 |
| **KTable** | 变更日志（Key-Value 当前值快照） | 数据库表，每个 Key 只有最新值 |
| **GlobalKTable** | 全局表（每个实例有完整副本） | 广播配置表 |

## 典型用法
### 窗口聚合（实时 PV/UV）
```java
StreamsBuilder builder = new StreamsBuilder();

KStream<String, Integer> orders = builder.stream("order-topic");

// 按 userId 分组 → 时间窗口聚合 → 写回 Kafka
orders.groupByKey()
      .windowedBy(TimeWindows.of(Duration.ofMinutes(1)).grace(Duration.ofSeconds(30)))
      .count(Materialized.as("order-count-store"))
      .toStream()
      .map((windowedKey, count) -> new KeyValue<>(
          windowedKey.key(),
          String.valueOf(count)
      ))
      .to("order-count-topic");

KafkaStreams streams = new KafkaStreams(builder.build(), props);
streams.start();
```

### Join（订单 + 用户画像）
```java
// KStream（订单流）Left Join KTable（用户画像表）
KTable<String, String> userProfile = builder.table("user-profile-topic");
KStream<String, String> orders = builder.stream("order-topic");

orders.leftJoin(userProfile, (order, profile) -> order + "|" + profile)
      .to("enriched-order-topic");
```

## 状态存储（State Store）
Kafka Streams 的有状态计算（窗口、聚合、Join）需要状态存储，支持两种方式：
- **内存存储（RAM）**：快但易丢失，重启后从 Kafka Topic 重建。
- **RocksDB（持久化）**：生产推荐，重启后不用完全重建。
- 状态存储内容会自动备份到 Kafka 的 changelog Topic，保证容错。

## 与 Flink 对比
| 维度 | Kafka Streams | Flink |
|---|---|---|
| 部署 | 作为应用库嵌入 | 独立集群 |
| 运维 | 无额外计算组件 | 要维护 Flink 集群 |
| 窗口 | 支持 | 支持 + 更灵活 |
| Join | Stream-Table、Table-Table | Stream-Stream、Window Join 更全 |
| 复杂算子 | 有限 | UDF/UDAF/CEP 等丰富 |
| 适用 | 简单 ETL、实时指标、单表操作 | 复杂计算、多流 Join、长窗口 |

## 面试易错点
1. Kafka Streams 是**库不是服务**——它跑在你的应用进程里，不单独部署。应用挂了它也挂了，重启后从状态存储恢复。
2. KStream vs KTable：KStream 是事件流（每条都处理），KTable 是 Key-Value 表（同一 Key 只保留最新值）。做聚合通常得到 KTable，做事件处理通常用 KStream。
3. 时间窗口默认是**事件时间还是处理时间**？窗口语义依赖记录时间戳，时间戳由 TimestampExtractor 提供；还要区分事件时间、处理时间与摄入时间。
4. 复杂流计算（10+ 路 Join、CEP 模式匹配）别用 Kafka Streams——用 Flink。', 'Kafka Streams 官方文档、Confluent 教程、阿里云 Flink vs Kafka Streams 对比'),

(1539, 'Kafka 运维：分区规划与集群调优', '## 分区数规划
分区数是 Kafka 最关键的架构决策——**分区只能加不能减**，一旦设少了只能加、多了只能新建 Topic。

### 估算公式
```
目标分区数 = 峰值生产 QPS / 单分区能承载的 QPS
单分区能承载的 QPS 约 1000-2000（取决于消息大小、批量配置、网络，必须实测）
```

### 规划建议
| 场景 | 建议分区数 |
|---|---|
| 日志采集（低延迟低价值） | 多（24-48），按吞吐实测调整 |
| 业务消息（交易） | 中等（8-16），保留足够扩容空间 |
| 流处理 Join | 多（32-64），Join 双方按 Key 对齐分区才能本地 Join |
| 跨机房 | 每机房至少 1 个副本，分区数要与 Broker 数匹配（>= Broker 数） |

### 关键约束
- 分区数**不少于 Broker 数**——尽量保证每个 Broker 都能持有分区 Leader，否则有 Broker 空闲。
- 分区数**决定消费者最大并发数**——消费者实例数不能超过分区数。
- 建议**预留 20% 余量**——留足扩容空间。

## Broker 核心配置
| 配置 | 推荐值 | 说明 |
|---|---|---|
| `num.network.threads` | 3 + 磁盘数 | 处理网络请求，按压测调整 |
| `num.io.threads` | 8 + 磁盘数 | 处理磁盘 IO，按压测调整 |
| `socket.send.buffer.bytes` | 102400 | 发送缓冲区 |
| `socket.receive.buffer.bytes` | 102400 | 接收缓冲区 |
| `socket.request.max.bytes` | 104857600 | 最大请求 100MB |
| `num.partitions` | 8 | 默认分区数，创建 Topic 时可指定 |
| `default.replication.factor` | 3 | 默认副本数，单机测试用 1 |
| `log.flush.interval.messages` | 10000 | 刷盘消息间隔，大内存环境可调整 |
| `log.flush.interval.ms` | 1000 | 刷盘时间间隔 |

## 磁盘选择
Kafka 以**顺序写 + 页缓存读取**为主，磁盘选择对性能影响巨大。
| 磁盘 | 适用场景 | 注意事项 |
|---|---|---|
| **SSD** | 高 I/O 场景、实时数据 | 成本高，TB 级集群成本翻倍 |
| **HDD（机械盘）** | 日志、低优先级消息 | 适合顺序写，成本低，但随机读慢 |
| **NVMe SSD** | 极致性能 | 单机成本高，适合核心链路 |

### 关键：Kafka 依赖 OS 页缓存
Kafka 写入先写 OS 页缓存，由 OS 异步刷盘（不自己管理堆内存缓存）。**Kafka Broker 的 JVM 堆设 6-8GB 通常足够**，剩下内存留给 OS 页缓存。把 JVM 调得很大（如 16GB）反而可能挤占页缓存、降低吞吐。

## 容量规划
### 单集群容量估算
```
单 Broker 可用存储 = 磁盘数 × 单盘容量 × 0.8（留 20% 空间）
集群有效存储 = Broker 数 × 单 Broker 可用存储 / 副本数
```

### 规划公式
```
所需 Broker 数 = 日均消息量 × 平均消息大小 × 副本数 × 保留天数 / 单 Broker 可用存储
```

## 面试易错点
1. 分区数**只能加不能减**——设多了没法直接删，只能建新 Topic 迁移。生产上要基于压测规划并预留余量。
2. Kafka 不自己管理堆内缓存——大量利用 OS 页缓存。Broker JVM 堆设 6-8GB 通常就够，**内存多留给 OS**。
3. 副本数主要影响可靠性和磁盘成本——副本数 3 意味着磁盘约 3 倍，吞吐还受 ISR 与 acks 配置影响。选副本数的核心是**可靠性要求**。
4. Broker 数量不宜多于分区数——否则可能有 Broker 一个分区 Leader 都没有，浪费资源。', 'Kafka 官方运维指南、Confluent 最佳实践、阿里云 Kafka 容量规划'),

(1540, 'Kafka 监控体系：三层指标全解', '## 监控必须覆盖的三层
Kafka 监控要同时看 **Broker、Producer、Consumer** 三层的指标——任何一层出问题都可能导致整条链路故障。

## Broker 层（最重要）
| 指标 | 健康阈值 | 告警阈值 | 说明 |
|---|---|---|---|
| **Under Replicated Partitions** | 0 | > 0 持续 1min | 有副本未跟上 ISR，最严重 |
| **Offline Partitions Count** | 0 | > 0 | 分区 Leader 全挂 = 完全不可用，P0 告警 |
| **Active Controller Count** | 1 | 不等于 1 | 集群 Controller 只能有 1 个，多了双主 |
| **Request Handler Idle %** | > 50% | < 10% 持续 5min | Broker 处理能力饱和 |
| **Network Processor Idle %** | > 50% | < 10% 持续 5min | 网络层饱和 |
| **Log Flush Rate** | 正常刷盘 | 异常下降 | 刷盘变慢，可能增加数据风险 |
| **Disk Used %** | < 70% | > 80% 告警 | 磁盘满会导致 Broker 不可用 |
| **GC Time** | < 100ms 平均 | > 1s 持续 5min | JVM GC 卡顿 |
| **Bytes In / Out** | 平稳 | 突变 ±50% | 流量异常 |

## Producer 层
| 指标 | 健康阈值 | 告警阈值 | 说明 |
|---|---|---|---|
| **Record Send Rate** | 平稳 | 骤降 | 生产变慢或停止 |
| **Record Retry Rate** | 接近 0 | > 0 持续 | 重试多说明 Broker 慢或网络差 |
| **Record Error Rate** | 接近 0 | > 0 持续 | 发送失败（Broker 拒绝、序列化错） |
| **Request Latency Avg** | < 10ms | > 100ms | 生产延迟 |
| **Request Latency 99%** | < 50ms | > 500ms | P99 延迟 |
| **Metadata Age** | < 30s | > 5min | 元数据更新慢，可能是 Broker 或 Controller 问题 |

## Consumer 层
| 指标 | 健康阈值 | 告警阈值 | 说明 |
|---|---|---|---|
| **Consumer Lag** | < 1000 稳定 | 持续上升 | 最核心指标，积压的直接体现 |
| **Fetch Rate** | 平稳 | 下降 | 消费速度变慢 |
| **Bytes Consumed** | 平稳 | 下降 | 消费变少 |
| **Records Behind Latest Avg** | < 1000 | 持续增长 | 另一个 Lag 视角 |
| **Rebalance Total** | 接近 0 | 频繁增加 | Rebalance 频繁 = 消费者不稳定 |

## 监控工具选型
| 工具 | 特点 | 适用 |
|---|---|---|
| **Prometheus + Kafka Exporter + Grafana** | 开源、主流 | 所有生产环境 |
| **Burrow** | 消费者 Lag 专用监控、带告警逻辑 | 专门盯消费端 |
| **Kafka Manager / UI for Apache Kafka** | Web UI、Topic/消费组管理 | 开发测试环境、快速排查 |
| **阿里云消息队列 Kafka** | 托管服务、开箱即用监控 | 不想运维的团队 |

## Prometheus + Grafana 部署
```yaml
# Prometheus 抓取 Kafka Broker JMX（需 kafka_exporter）
scrape_configs:
  - job_name: kafka
    static_configs:
      - targets: [''broker1:9308'', ''broker2:9308'', ''broker3:9308'']
    metrics_path: /metrics
```

## 面试易错点
1. **Under Replicated Partitions > 0 是高优先级告警**——它意味着有副本掉出 ISR，此时如果 Leader 也挂了就有数据丢失风险。
2. 不要只监控 Lag——Lag 是结果不是原因。同时看 Producer Error Rate、Broker Request Handler Idle、Consumer Fetch Rate，才能定位根因。
3. 自建 Kafka Broker 的 JMX 指标很多（几百个），别全暴露给 Prometheus——只抓核心指标，避免 metrics 爆炸。
4. Offline Partitions Count > 0 表示部分分区不可用，需要**秒级 P0 告警**；Under Replicated Partitions > 0 表示有风险，可做分钟级 P1 告警。', 'Prometheus + Kafka Exporter 文档、Burrow GitHub、阿里云 Kafka 监控最佳实践');
