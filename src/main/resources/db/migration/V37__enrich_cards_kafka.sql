-- V37: Kafka 领域 6 张知识卡正文加厚
-- 覆盖 kp 1535-1540: Rebalance、积压、Exactly-Once、Streams、运维、监控
-- 背景：V19-V31 已执行且不可修改，这里用 UPDATE 覆盖 content 字段

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：Kafka topic 有多个分区（partition），消费者组里的每个消费者实例负责若干分区的消息，同一分区在同一组内只会被一个消费者消费。Rebalance 是「把分区重新分配给消费者」的过程。

**概念地图**

```
Rebalance 触发与执行
├── 触发条件：消费者上下线、topic 扩分区、组成员变更
├── 协调者：GroupCoordinator（每个 broker 都有，每个组哈希到一个）
├── 协议选择：Range / RoundRobin / Sticky / CooperativeSticky（默认 Sticky）
├── 阶段：JoinGroup → SyncGroup → 进入稳定消费
└── 风险：Rebalance 期间消费暂停、重复消费、消息积压
```

学完能做什么：读懂 `__consumer_offsets` 分区，说出 Sticky 为什么比 Range 好，排查 Rebalance 风暴，调整 `session.timeout.ms` 与 `heartbeat.interval.ms`。

## 一句话理解

生活化类比：一个小组有 N 个任务（分区）和 M 个成员（消费者），组长（GroupCoordinator）把任务分给成员。有人请假（消费者下线）或新成员加入时，重新分配任务就是 Rebalance——分配期间大家都停下来等新分工。

技术定义：消费者组中所有成员共同完成的「重新协商分区所有权」过程，由 GroupCoordinator 协调，经历 JoinGroup → SyncGroup 两阶段。

## 为什么需要它

消费者不会永远在线：发布新版本、机器故障、网络抖动、topic 扩分区都会改变「有哪些消费者」和「有哪些分区」。没有 Rebalance，新分区没人消费、故障消费者的分区就丢了。

但 Rebalance 有代价：期间整个组暂停消费（秒到分钟级）、分配不均时有些消费者过载、如果 offset 提交不及时可能重复消费。所以 Rebalance 是「必要之恶」——设计时要尽量减少频率、缩短时长。

## 核心概念逐个讲

**1. GroupCoordinator**

是什么：运行在每个 broker 上的协调节点，负责消费者组的 Rebalance、offset 管理、心跳维护。每个消费者组按 `Math.abs(groupId.hashCode) % group.metadata.topic.partition.count` 哈希到固定一个 GroupCoordinator。

生活例子：每个消费者组有专属「工会干事」，干事固定在某台 broker 上。

代码里：启动时消费者向 bootstrap broker 发 `FindCoordinator` 请求，收到响应后直接 TCP 连到 GroupCoordinator。

**2. RangeAssignor 与 StickyAssignor**

是什么：分配策略决定「每个消费者拿哪些分区」。Range 把分区按数量均分成 N 段（N=消费者数），每个消费者拿一段；Sticky 在每次 Rebalance 时尽量保持原有分配，只迁移变动的分区，减少抖动。

生活例子：Range 是按名单顺序分段分任务，Sticky 是「谁原来做什么尽量不变，只调整新增/空出来的」。

代码里：启动消费者时 `partition.assignment.strategy=org.apache.kafka.clients.consumer.StickyAssignor`（Kafka 2.4+ 默认）。

**3. JoinGroup 与 SyncGroup**

是什么：Rebalance 的两阶段协议。第一阶段所有消费者向 GroupCoordinator 发 JoinGroup 并上报自己支持的协议；Coordinator 选一个消费者做「组长」并把所有 Join 信息给它；组长算出分配方案，Coordinator 把方案通过 SyncGroup 广播给所有成员。

生活例子：大家先向组长报到说「我会什么」，组长写好分工表，每个人都拿到自己的那一份。

代码里：`KafkaConsumer.poll()` 内部自动处理，`ConsumerRebalanceListener` 是你能挂的钩子。

**4. 会话超时与心跳**

是什么：`session.timeout.ms`（默认 45s）是「Coordinator 多久没收到心跳就认为消费者死了」；`heartbeat.interval.ms`（默认 3s）是消费者发心跳的频率；`max.poll.interval.ms`（默认 5min）是两次 poll 间隔超过这个值就 Rebalance（暗示业务太慢或卡在处理消息）。

生活例子：心跳是定时报平安，超时是「多久不回话算失联」。

代码里：业务处理可能超过 5 分钟时调大 `max.poll.interval.ms`，或者把消息处理异步化。

## 它是怎么工作的

**流程步骤**

1. 消费者组启动或变更，所有成员向 GroupCoordinator 发 `JoinGroup`（含 groupId、memberId、protocol 列表）。
2. Coordinator 等待 `group.initial.rebalance.delay.ms`（默认 3s，新成员加入时缓冲），然后选「第一个入会的」做组长。
3. 组长调用 `onPartitionsRevoked` 回调（如果实现了），算出分配方案（Range/Sticky），发 `SyncGroup` 把方案提交给 Coordinator。
4. Coordinator 把方案通过 `SyncGroup` 响应广播给所有成员。
5. 每个成员调用 `onPartitionsAssigned` 回调，开始 poll 指定分区。
6. 某个消费者心跳超时、主动 shutdown、或 poll 间隔过长 → Coordinator 标记为「离开」→ 再触发一次 Rebalance（重复 1-5）。

**流程图**

```
Consumer ──JoinGroup──► GroupCoordinator ──选组长──► Leader
  │                                                        │
  │◄──────── SyncGroup(方案) ────────── Coordinator ◄─────┤
  │                                                        │
  ▼  开始 poll                                             ▼
稳定消费 ──心跳超时/主动退出──► 全部暂停 ──► 新一轮 JoinGroup
```

## 完整示例一：最小可运行

**场景**：一个 3 分区 topic，启动 2 个消费者实例，观察 Rebalance 过程。

**Producer**（Kafka CLI 发送 100 条消息）：

```bash
# 先确保 topic 有 3 分区
kafka-topics.sh --create --topic rebalance-demo --partitions 3 --replication-factor 1 --bootstrap-server broker:9092
# 启动 producer 持续发送
seq 1 1000 | kafka-console-producer.sh --topic rebalance-demo --bootstrap-server broker:9092
```

**Consumer 代码**：

```java
public class RebalanceDemoConsumer {
    public static void main(String[] args) {
        Properties props = new Properties();
        props.put("bootstrap.servers", "broker:9092");
        props.put("group.id", "demo-group");
        props.put("enable.auto.commit", "false");
        props.put("key.deserializer", StringDeserializer.class);
        props.put("value.deserializer", StringDeserializer.class);
        props.put("partition.assignment.strategy", StickyAssignor.class);

        KafkaConsumer<String, String> consumer = new KafkaConsumer<>(props);
        consumer.subscribe(Collections.singletonList("rebalance-demo"),
            new ConsumerRebalanceListener() {
                @Override
                public void onPartitionsRevoked(Collection<TopicPartition> partitions) {
                    System.out.println("❌ 被撤销分区：" + partitions);
                    consumer.commitSync(); // Rebalance 前务必提交 offset
                }
                @Override
                public void onPartitionsAssigned(Collection<TopicPartition> partitions) {
                    System.out.println("✅ 获得分区：" + partitions);
                }
            });

        while (true) {
            ConsumerRecords<String, String> records = consumer.poll(Duration.ofSeconds(1));
            for (ConsumerRecord<String, String> r : records) {
                System.out.printf("收到 partition=%d offset=%d value=%s%n",
                    r.partition(), r.offset(), r.value());
            }
            consumer.commitAsync();
        }
    }
}
```

**运行步骤**：
1. 启动 Consumer 实例 A（JVM 1），观察日志 `✅ 获得分区：[rebalance-demo-0, rebalance-demo-1]`（Sticky 第一次相当于 Range）。
2. 启动 Consumer 实例 B（JVM 2），观察 A 打印 `❌ 被撤销分区：[rebalance-demo-0, rebalance-demo-1]` 然后 `✅ 获得分区：[rebalance-demo-0]`，B 打印 `✅ 获得分区：[rebalance-demo-1, rebalance-demo-2]`。
3. Ctrl+C 杀掉 B，A 会再 Rebalance 拿回全部 3 个分区。

**Sticky vs Range 对比**：同样场景下，Range 可能 A/B 都要撤销再重分配，Sticky 只会迁移变动的那部分分区，Rebalance 更快、暂停时间更短。

## 完整示例二：真实项目场景

**场景**：电商订单服务用 Kafka 做异步削峰，`order-events` topic 8 分区，消费者组 `order-consumer-group` 有 4 个消费实例部署在 Kubernetes。发布新版本时，滚动重启会触发 Rebalance——如果配置不当会「Rebalance 风暴」（频繁 Rebalance + 消费长时间暂停）。

**K8s Deployment 关键配置**：

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: order-consumer
spec:
  replicas: 4
  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxSurge: 1          # 一次只起一个新 Pod
      maxUnavailable: 0    # 确保始终有 4 个实例
  template:
    spec:
      containers:
      - name: consumer
        env:
        - name: SESSION_TIMEOUT_MS
          value: "30000"        # 30s 超时（K8s liveness probe 也用 30s 更一致）
        - name: HEARTBEAT_INTERVAL_MS
          value: "5000"         # 5s 心跳（< 1/6 超时）
        - name: MAX_POLL_INTERVAL_MS
          value: "300000"       # 5min（订单处理可能慢）
        - name: GROUP_INITIAL_REBALANCE_DELAY_MS
          value: "10000"        # 新成员加入缓冲 10s（滚动重启时多个新 Pod 一起 Rebalance）
        livenessProbe:
          exec:
            command: ["sh", "-c", "pgrep -f order-consumer || exit 1"]
          initialDelaySeconds: 60
          periodSeconds: 15
          timeoutSeconds: 5
          failureThreshold: 3
```

**Rebalance 风暴的典型原因**：
- `session.timeout.ms` 设太小（默认 45s 不够），新 Pod 启动慢（JVM 预热 30s + Spring Boot 启动 15s）还没 poll 就被判定「死了」，刚 Rebalance 完又触发一次。
- `group.initial.rebalance.delay.ms` 用默认 3s 太短——滚动重启时多个新 Pod 在 3s 内陆续 JoinGroup，每个都触发一次 Rebalance。设 10s+ 让它们一起加入、只 Rebalance 一次。
- 没实现 `onPartitionsRevoked` 里的 `commitSync()`——Rebalance 瞬间旧消费者还没提交 offset 就被夺走分区，新消费者从旧 offset 开始消费导致重复。

**CooperativeSticky 更进一步**：Kafka 2.4 引入，支持「渐进式 Rebalance」——旧消费者不马上停，等新消费者 JoinGroup 完成后逐步迁移分区，几乎无暂停。适合对消费暂停极其敏感的低延迟场景。

## 版本演进与差异对比

| 版本 | 默认分配策略 | Rebalance 特点 | 典型变化 |
|------|-------------|---------------|---------|
| 0.11–1.1 | RangeAssignor | 每次全量分配，Rebalance 慢 | 引入增量协作（Incremental Cooperative Rebalance 原型） |
| 1.2–2.3 | RangeAssignor | Range/RoundRobin 可选，Sticky 需手动配 | StickyAssignor 稳定，减少分区迁移 |
| 2.4+ | StickyAssignor | Sticky 成为默认，支持 CooperativeSticky | `RangeAssignor` 文档标记为 deprecated（2.4+），建议用 Sticky |
| 3.0+ | CooperativeSticky 可选 | 渐进式 Rebalance 无暂停 | 新消费者组可通过 `partition.assignment.strategy=CooperativeStickyAssignor` 启用 |

**Range vs Sticky 实际对比**：同样 8 分区 topic、4 消费者，当 1 个消费者退出时，Range 需要撤销 4 个分区再重新分给剩下 3 个；Sticky 只撤销退出消费者的那 2 个分区，Rebalance 耗时缩短 60% 以上。

## 常见误区与自测

**误区 1：Rebalance 是「故障」要禁止**

❌ 错误理解：Rebalance 导致消费暂停，能不用就不用。
✅ 正确理解：Rebalance 是 Kafka 消费组弹性的核心机制。没有 Rebalance，新分区没人消费、故障消费者的消息会丢失。应该减少「不必要的 Rebalance 频率」（如心跳超时配太小），而不是禁止 Rebalance 本身。

**误区 2：心跳超时间隔设越小越灵敏**

❌ 错误理解：`session.timeout.ms=5000` （5s）能更快发现故障。
✅ 正确理解：超时设太小会让网络抖动（GC 停顿、短暂负载飙升）的健康消费者被误判为「死了」，反而触发更多 Rebalance。实践中 `session.timeout.ms` ≥ `max.poll.interval.ms`，心跳间隔 ≤ 超时的 1/6。

**误区 3：Rebalance 期间消息会丢失**

❌ 错误理解：Rebalance 暂停消费时发过来的消息就丢了。
✅ 正确理解：消息先存在 broker（按 retention 保留），消费者暂停不影响 broker 存储。Rebalance 完成后消费者继续 poll 会从 broker 拉回消息。真正的风险是「重复消费」——旧消费者没来得及提交 offset 就被撤销，新消费者从旧 offset 开始拉。用 `enable.auto.commit=false` + `commitSync()` 在 `onPartitionsRevoked` 中显式提交能避免。

**误区 4：Sticky 分配一定比 Range 均匀**

❌ 错误理解：Sticky 每次都重新分配，保证均衡。
✅ 正确理解：Sticky 的设计目标是「最小化分区迁移 + 尽量均衡」，当分区数和消费者数不成整数倍时，Sticky 可能让某消费者多 1 个分区——这是为了避免 Rebalance 时的剧烈变化。均衡性不如 Range，但稳定性远超 Range。

## 自测/面试问题及简答

**Q1：Kafka Rebalance 的触发条件有哪些？**
A：三种——① 消费者组成员变更（启动/关闭/心跳超时/超过 max.poll.interval.ms）；② topic 分区数增加（减少分区不触发）；③ 分配策略变更（配置修改后重启）。

**Q2：GroupCoordinator 怎么选？一个消费者组只有一个吗？**
A：通过 `Math.abs(groupId.hashCode) % group.metadata.topic.partition.count` 哈希到 `__consumer_offsets` 的某个分区，该分区 leader broker 就是 GroupCoordinator。一个消费者组同一时刻只有一个 Coordinator。

**Q3：RangeAssignor 和 StickyAssignor 的核心区别？**
A：Range 每次 Rebalance 都把所有分区重新按顺序分段平均分配，不管上次谁在消费；Sticky 只迁移必须迁移的分区，尽量保持原有分配，减少 Rebalance 期间的分区变动量。

**Q4：如何减少 Rebalance 风暴？**
A：① 调大 `session.timeout.ms` 到合理值（≥30s）；② `group.initial.rebalance.delay.ms` 设 ≥10s 让新成员一起加入；③ K8s 滚动发布用 `maxSurge=1, maxUnavailable=0`；④ 实现 `onPartitionsRevoked` 里的 `commitSync()` 避免重复消费；⑤ 考虑 CooperativeSticky 减少暂停。

**Q5：Rebalance 期间如何保证不丢消息？**
A：消息先存 broker retention 不会丢，关键是不重复消费。实现 `ConsumerRebalanceListener.onPartitionsRevoked()` 里调 `consumer.commitSync()` 提交已消费 offset，让新消费者从正确位置开始。同时把 `enable.auto.commit` 设为 false，控制提交时机。

**Q6：`max.poll.interval.ms` 超过会怎样？为什么？**
A：超过这个值，Kafka 认为消费者「卡住了」（业务处理太慢或死锁），触发 Rebalance 把它的分区分给其他消费者。默认 5min，如果业务处理单条消息可能超过 5min，要调大这个值，或者把消息处理放在独立线程池异步化。

**Q7：什么是 CooperativeStickyAssignor？和 Sticky 的区别？**
A：Kafka 2.4 引入，支持「渐进式 Rebalance」——旧消费者不会立刻停止消费，等新成员 JoinGroup 后，旧消费者逐步释放分区。区别在于：Sticky 是一次性撤销再分配（消费暂停），CooperativeSticky 是渐进迁移（几乎无暂停）。

**Q8：Rebalance 会不会影响 broker 端？**
A：Rebalance 的协调逻辑（JoinGroup/SyncGroup 处理）都在 GroupCoordinator broker 上完成，不涉及业务 topic leader/follower。但大量消费者组同时 Rebalance 会增加 coordinator broker 的 CPU 和网络负载。

**Q9：消费者组有 8 个消费者但 topic 只有 4 个分区，会怎样？**
A：Rebalance 后只有 4 个消费者分到分区（每人 1 个），剩下 4 个处于空闲等待状态。如果某个持分区的消费者下线，空闲消费者会自动接过来。这是 Kafka 实现「消费者数 > 分区数」时弹性处理的方式。

**Q10：如何观察 Rebalance 过程？**
A：三种方式——① 加日志：实现 `ConsumerRebalanceListener` 的两个回调打 log；② Kafka CLI：`kafka-consumer-groups.sh --bootstrap-server broker:9092 --group my-group --describe --state`（Kafka 3.4+ 支持实时观察）；③ JMX：`KafkaConsumerGroupBeans` 里的 `rebalance-total`、`rebalance-latency-avg` 指标。', version = version + 1 WHERE knowledge_point_id = 1535;

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：Kafka producer 发消息到 broker、broker 存到 topic 分区、consumer 拉取消费。「积压」就是 broker 上存了很多消息但消费者迟迟不去拉，消息量持续增加。积压不是 broker 的问题，是「生产速率 > 消费速率」的结果。

**概念地图**

```
积压排查思路
├── 发现：lag 监控告警（Prometheus JMX / Burrow / kafka-consumer-groups）
├── 定位：哪个 topic？哪个分区？哪个消费者组？多少 lag？
├── 根因：消费者慢 / Broker 慢 / 网络慢 / 下游处理慢
├── 处理：扩容消费者 / 扩分区 / 临时限流 producer / 离线补数
└── 预防：容量规划、报警阈值、降级预案
```

学完能做什么：看见 lag 告警 5 分钟内定位到具体根因，区分「消息量突增」和「消费者卡住」，选择正确的恢复方案。

## 一句话理解

生活化类比：餐厅前台（producer）不停接单，厨房（consumer）做菜。正常情况下接单速度 ≈ 出菜速度，积压就是厨房做不过来、订单堆在前台——可能是客人突然涌来（618 大促）、厨师请假（消费者挂了）、或炉子坏了（下游 MySQL 慢查询）。

技术定义：Consumer Group Lag = topic 分区最新 offset（LEO，Log End Offset） - 消费者组提交的 offset。Lag 在持续增长 = 积压正在发生。

## 为什么需要它

积压不处理有三个风险：① broker 磁盘被撑爆（retention 不够）、② 消息超过 retention 被删除导致丢失、③ 业务时效性下降（下单通知延迟几分钟到几小时）。电商大促、流量突增、下游依赖故障是三大积压高发场景。

但积压也不一定是坏事——削峰填谷本来就是 Kafka 的设计目标。关键是「积压多久、会不会自动恢复、还是越来越多」。

## 核心概念逐个讲

**1. Lag 与 Offset 三元组**

是什么：每个分区有三个关键 offset——`LEO`（Log End Offset，broker 已写的最新消息位置）、`HW`（High Watermark，ISR 同步到的位置，消费者能看到的最前位置）、`Committed Offset`（消费者组提交的位置，记录在 `__consumer_offsets`）。Lag = LEO - Committed Offset。

生活例子：一本书——LEO 是作者刚写完的页码，HW 是校对完成的页码，Committed Offset 是读者读到的页码。Lag = 没读的页数。

代码里：`consumer.position(partition)` 返回当前 poll 到的 offset，`kafka-consumer-groups.sh --describe` 或 JMX 能看到每个分区的 lag。

**2. 分区负载不均**

是什么：同一个消费者组内，有的分区 lag 很高、有的为 0。根因是 producer 的分区键不均匀（比如 hash(key) 导致热点）、或者消费侧「某些分区的业务处理特别慢」（如某个 partition 对应的商家订单量特别大）。

生活例子：厨房 8 个厨师，其中 2 个厨师负责的菜特别复杂（佛跳墙），其他 6 个做家常菜，那 2 个就慢了。

代码里：`kafka-topics.sh --describe --topic X` 看每个 partition 的 leader/follower；producer 用 `partitioner.class=UniformStickyPartitioner`（Kafka 3.0+）让无 key 消息均匀分布。

**3. Lag 监控工具**

是什么：① 原生：`kafka-consumer-groups.sh --describe --group X`（每行一个 partition，显示 CURRENT-OFFSET、LOG-END-OFFSET、LAG）；② Burrow（LinkedIn 开源）：持续监控 consumer lag，支持 HTTP API + 告警；③ Prometheus + JMX Exporter：`kafka_topic_partition_current_offset` - `kafka_consumergroup_current_offset` 计算 lag，配 Grafana。

生活例子：餐厅用监控摄像头看订单堆了多少。

代码里：JMX MBean `kafka.consumergroup:type=lag` 是每个消费者组的 lag 指标。

## 它是怎么工作的

**排查五步法**

1. **发现告警**：Burrow 或 Prometheus 告警「group X 的 lag > 10000 且持续 5 分钟」。
2. **定位范围**：`kafka-consumer-groups.sh --describe --group X` 看到是 partition 2 lag 最高（500000），其他都正常。
3. **判断类型**：
   - 所有 partition lag 都均匀增长 → 消费组整体处理慢（下游依赖慢、GC、线程池满）。
   - 只有个别 partition lag → 分区热点（producer key 不均、某些业务处理特别慢）。
   - LEO 飙升（消息量突然翻倍） → producer 突增（大促、重试风暴）。
4. **临时处理**：扩容消费者实例（topic 有 N 分区最多 N 个消费者）、临时降级（跳过非关键消息）、离线补数（如果是回溯消费历史数据）。
5. **根因修复**：下游 MySQL 慢查询加索引、producer 加限流、优化业务处理逻辑、分区键调整。

**流程图**

```
告警 → 查 lag 分布
  │
  ├── 全部均匀 lag → 扩容 consumer（直到 = partition 数）→ 查下游是否慢
  │
  ├── 个别 partition lag → 查 partition 分布 → 看 producer 分区键是否集中
  │
  └── LEO 飙升 → 查 producer 是否突增 → 限流 / 新建 topic 分流
```

## 完整示例一：最小可运行

**场景**：有一个 `log-aggregation` topic，4 个 partition，1 个消费者组做日志落盘。某天上游日志量翻了 3 倍，lag 开始持续增长。模拟和排查过程。

**模拟积压**（上游 producer 加速发）：

```bash
# 正常速率：每秒 100 条
while true; do seq 1 100 | kafka-console-producer.sh --topic log-aggregation --bootstrap-server broker:9092; sleep 1; done

# 模拟突增：突然每秒 500 条（5 倍）
while true; do seq 1 500 | kafka-console-producer.sh --topic log-aggregation --bootstrap-server broker:9092; done
```

**实时看 lag**：

```bash
# 每分钟打印一次 lag
watch -n 1 "kafka-consumer-groups.sh --bootstrap-server broker:9092 --group log-group --describe | awk ''{print \$1,\$2,\$5,\$6}''"
# 输出：TOPIC           PARTITION  CURRENT-OFFSET  LAG
#        log-aggregation 0         12000           45000    ← 正在积压
```

**扩容消费者**（最多到 4 个，等于 partition 数）：

```bash
# 原来 1 个消费者，现在起 4 个，每个负责 1 个 partition
for i in 1 2 3 4; do
  java -cp consumer.jar com.example.LogConsumer &
done
# 观察 lag 开始下降 → 正常速率下几分钟内清理完
```

**如果 lag 不下降** → 看消费者应用日志，发现每个消费者的处理时间从 10ms 涨到 500ms——下游 ElasticSearch 集群 CPU 95%。临时方案：ES 临时扩容、降低刷新间隔 `index.refresh_interval: 30s`。

## 完整示例二：真实项目场景

**场景**：2024 双 11，电商订单系统用 Kafka 削峰。`order-events` topic 32 partition，消费者组 `order-consumer` 有 16 实例部署在 K8s。00:00 整点发券后订单量瞬间爆 5 倍，lag 飙升到 80 万。整个链路如何恢复？

**时间线**：

| 时间 | 事件 | 行动 |
|------|------|------|
| 00:00:05 | Burrow 告警：`order-consumer` lag > 10000 持续 3min | 值班人收到钉钉告警 |
| 00:00:10 | `kafka-consumer-groups --describe` 定位：32 分区均匀 lag，平均 25000/分区 | 确认是**整体消费慢**不是单分区热点 |
| 00:00:30 | 查 Grafana：producer 速率从 5000/s → 25000/s（5 倍）；consumer 处理速率卡在 8000/s（下游 MySQL 慢查询） | 根因明确：**量突增 + 下游 MySQL 锁等待** |
| 00:01:00 | 临时措施①：K8s HPA 扩容 consumer 实例 16→32（HPA 配置了 `spring:kafka:listener:concurrency=32`） | 但 partition 只有 32，最多 32 个消费者生效 |
| 00:02:00 | 临时措施②：DBA 介入，MySQL 锁等待是因为订单表新卡的索引不合理，紧急加索引 | MySQL CPU 从 95% → 50%，消费者速率恢复到 15000/s |
| 00:15:00 | lag 从 80 万 → 0 | 系统恢复，积压清零 |
| 00:20:00 | 复盘：分区数应该 = 峰值 consumer 数 × 2，`order-events` 应扩到 64 partition | 写 Jira ticket，下次大促前完成 |

**进阶技巧：临时旁路消费**

如果积压量远超预期（如千万级），正常消费需要几小时，可以走旁路：
1. 写一个临时的「补数消费者」程序，跳过业务处理（不调下游 MySQL），只消费 + 直接写数仓 Hive。
2. 主消费者组暂时停掉（避免 Rebalance）。
3. 补数消费者组独立消费，不限速、多实例并行（临时组可以有远超 partition 数的消费者）。
4. 补完后主消费者组重启，从上次 committed offset 继续。

**注意**：旁路消费会跳过业务逻辑（如发通知、积分计算），适合「历史回溯不需要触发实时业务」的场景。

## 版本演进与差异对比

| Kafka 版本 | Lag 监控能力 | 关键变化 |
|-----------|-------------|---------|
| 0.11–1.1 | 只有 `kafka-consumer-groups.sh` | `--describe` 显示 CURRENT-OFFSET/LOG-END-OFFSET/LAG |
| 1.2–2.3 | Burrow / Prometheus JMX 可用 | JMX Exporter 暴露 lag 指标 |
| 2.4+ | `kafka-consumer-groups.sh --state` | 显示消费者状态（STABLE/REBALANCING/DEAD），便于定位「卡住」的消费者 |
| 3.0+ | 动态 member 观察 | `--describe` 实时刷新，不再只是快照 |
| 3.5+ | `kafka-consumer-groups.sh --describe --group X --members --verbose` | 显示每个 member 处理的 partition 数、lag 分布，快速发现不均 |

## 常见误区与自测

**误区 1：lag 越高说明 broker 压力越大**

❌ 错误理解：broker 上消息多了会变慢。
✅ 正确理解：broker 是磁盘顺序追加写，lag 多少对 broker 性能几乎没有影响（只要 retention 够、磁盘够）。真正影响 broker 的是「消费者频繁 poll 大量数据但迟迟不提交 offset」，会让 broker 无法及时回收旧 segment。

**误区 2：直接重启消费者能清 lag**

❌ 错误理解：重启消费者能让它「重新开始」快速消费。
✅ 正确理解：重启消费者会触发 Rebalance，如果根因是「下游 MySQL 慢」，重启后消费者还是慢。正确做法是先找根因（扩容下游 / 加索引 / 限流 producer），再考虑重启。

**误区 3：消费者扩容到超过 partition 数更快**

❌ 错误理解：消费者越多消费越快。
✅ 正确理解：一个 partition 在同一消费者组内只能被一个消费者消费。消费者数 = partition 数是最优。超过后多出来的消费者处于「空闲等待」，不会加速。真正要加速得先**扩 topic partition**。

**误区 4：lag 自动恢复就不用管了**

❌ 错误理解：lag 偶尔波动正常，自己会好。
✅ 正确理解：短期小波动（几秒到几十秒）可能是 GC 停顿或网络抖动自愈，没问题。但如果 lag **持续增长 10 分钟以上**，即使之后降下来了，也要排查——说明那段时间系统超过了容量阈值，下次大促可能扛不住。

## 自测/面试问题及简答

**Q1：什么是 Consumer Lag？**
A：Lag = 分区的 LEO（Log End Offset，broker 最新写的位置） - 消费者组 Committed Offset。Lag 表示「还有多少消息没被消费」。

**Q2：lag 持续增长的根因有哪些？**
A：按频率排序——① 消费者处理速度 < producer 生产速度（最常见）；② 消费者 Rebalance 频繁、暂停时间长；③ 分区键不均导致单分区热点；④ 消费者实例挂了但没触发 Rebalance（GC 停顿超过 session.timeout.ms）；⑤ 下游依赖故障导致业务处理卡住。

**Q3：发现 lag 飙升，第一步做什么？**
A：用 `kafka-consumer-groups.sh --bootstrap-server broker:9092 --group X --describe` 看 lag 分布——是全部分区均匀 lag（整体消费慢）还是个别分区 lag（分区热点）。这个区分直接决定排查方向。

**Q4：如何快速判断是「消息量突增」还是「消费者处理慢」？**
A：看 LEO 曲线——如果 LEO 突然跳升（producer 速率翻倍），那是消息量突增；如果 LEO 增长正常但 lag 开始累积，那是消费者处理变慢（可能是下游慢查询、GC、线程池满）。Prometheus + Grafana 上同时画 producer 速率、consumer 速率、lag 三条曲线一目了然。

**Q5：topic 有 32 分区，消费者组有 16 实例，能处理多少峰值？**
A：16 实例 × 每实例吞吐 = 峰值。想翻倍得加到 32 实例（等于分区数）。再翻倍就必须先把分区扩到 64。分区数是 Kafka 消费能力的硬上限。

**Q6：临时扩分区要注意什么？**
A：① 分区数只能增不能减；② 扩分区是异步操作，可能几秒到几分钟；③ 扩分区后会触发 Rebalance，正在消费的消费者组会暂停；④ producer 如果用分区键（hash(key)），扩分区后同一个 key 不会再落到同一个分区，**消息顺序保证会被打破**。如果业务强依赖 key 分区内有序，最好在低峰期扩、或用新增 topic + 双写 + 切流的方式。

**Q7：如何处理「历史消息回溯 + 实时消费并行」？**
A：用两个独立消费者组——实时组从当前 offset 继续，回溯组用 `consumer.assign(partitions)` + `consumer.seekToBeginning(partitions)` 从最早位置开始。两个组互不干扰，回溯组可以多实例并行加速。

**Q8：lag 清零后要不要做什么？**
A：不要放松——记录根因、修复代码/配置、补充容量、加报警阈值。大促/突发流量前做「容量基线测试」：producer 开到 2 倍峰值跑 30 分钟，看 lag 是否能自动清理回来。

**Q9：Kafka 3.5 对 lag 监控的改进？**
A：`kafka-consumer-groups.sh` 新增 `--describe --group X --members --verbose` 显示每个 member 正在处理的 partition 数和 lag 分布，以前只能看到组级 lag。对排查「某个消费者特别慢拖累整个组」很有用。

**Q10：Burrow 相比原生命令的优势？**
A：Burrow（LinkedIn 开源）① 持续后台监控，不用手动跑命令；② HTTP API + Prometheus exporter，可集成 Grafana 告警；③ 支持「平滑窗口」——lag 瞬间冲高又回落不告警，只有 lag 持续增长才告警（减少误报）；④ 支持 Kafka 0.9+ 所有版本。', version = version + 1 WHERE knowledge_point_id = 1536;

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：Producer 发消息可能重复（重试时）、可能丢（broker 挂了没写到 ISR）。Consumer 重复消费可能导致业务重复扣钱、重复发券。Exactly-Once 是「消息只被消费一次」的语义，Kafka 从 Kafka 0.11 开始逐步完善——先用幂等 producer + 事务 producer 保证 broker 端不重复，再配合 Streams Processor 的事务状态保证端到端。

**概念地图**

```
消息语义谱系
├── At Most Once：可能丢、绝对不重复（auto.commit + 不重试）
├── At Least Once：可能重复、绝对不丢（手动 commit + 重试 + ack=all）
├── Exactly Once：既不丢也不重复（幂等 + 事务 + Streams 状态原子性）
├── Producer 端：enable.idempotence=true（幂等）+ transactional.id（事务）
├── Consumer 端：read_committed（只读已提交事务的消息）+ 业务幂等
└── Streams：Processor API 的 transactional.state.store（状态变更与输出一起提交）
```

学完能做什么：区分三种消息语义、正确配置幂等 producer、理解事务 producer 的两阶段提交、选择「业务幂等 + At Least Once」还是「Kafka 事务」。

## 一句话理解

生活化类比：At Most Once 是「发完不管有没有人收到，可能丢但绝对不发第二次」；At Least Once 是「没收到就重发，可能收到多次但不会丢」；Exactly Once 是「保证你只收到一次」——相当于快递有编号、签收系统有幂等校验，发件人不会重复寄、收件人也不会重复签收。

技术定义：Exactly-Once 是消息系统的金标准语义，Kafka 通过 producer 端的幂等 + 事务、broker 端的 transaction log、consumer 端的 read_committed + 业务幂等共同实现。

## 为什么需要它

电商扣库存、支付回调、积分计算——这些业务重复一次就出事故。传统做法是「At Least Once + 业务幂等」（消费者做唯一键去重），但消费者做幂等有延迟（要查库）、有成本（唯一索引维护）。Kafka 事务把幂等下沉到消息系统本身，让应用层只管业务逻辑。

但事务有代价：吞吐量下降 30-50%（每条消息要写两次 transaction log）、延迟增加、配置更复杂。不是所有场景都值得用——日志采集、指标上报这种「丢几条 / 重复几条都无所谓」的场景用 At Least Once 就够了。

## 核心概念逐个讲

**1. 幂等 Producer**

是什么：`enable.idempotence=true` 开启后，broker 给每个 producer 分配唯一的 Producer ID（PID），producer 发每条消息时带 PID + Sequence Number，broker 在每个 partition 里维护「PID 最近 5 条的序列号」——如果收到重复的（已处理过的 PID+Seq），broker 静默丢弃。

生活例子：你寄快递时每个包裹有唯一编号，快递员看到编号重复就知道是重寄，直接扔掉。

代码里：`props.put("enable.idempotence", "true");` 同时要求 `acks=all`、`retries>=0`、`max.in.flight.requests.per.connection<=5`（Kafka 自动帮你配好后面这些）。

**2. 事务 Producer**

是什么：在幂等基础上加 Transaction——producer 先向 broker 申请 `transactional.id`（持久化到 transaction log，broker 重启也能恢复），然后开启事务：多条消息（可以跨多个 topic partition）要么一起成功、要么一起回滚。consumer 端设 `isolation.level=read_committed` 只读已提交的事务消息。

生活例子：给多个收件人同时寄快递，要么全部签收、要么全部退回（事务回滚），不会出现部分成功部分失败。

代码里：`producer.initTransactions()` 初始化、`producer.beginTransaction()` 开始、`producer.send()` + `producer.flush()` 发送、`producer.commitTransaction()` 提交 / `abortTransaction()` 回滚。

**3. Consumer 端幂等**

是什么：即使 Producer 端开了事务，consumer 端还是可能因为 Rebalance 重复消费——旧 consumer 没来得及提交 offset 就被撤销，新 consumer 从旧 offset 开始拉。所以业务逻辑层必须做幂等——用「业务唯一 ID」（订单号、消息 ID）做去重。

生活例子：快递签收系统扫描包裹号时查一下「这个号是否已签收」，已签就跳过。

代码里：MySQL 用 `INSERT ... ON DUPLICATE KEY UPDATE`、Redis 用 `SET NX`、幂等 Key 存 24h（覆盖最大可能的消息延迟）。

## 它是怎么工作的

**两阶段提交（2PC）流程**

```
Producer                    Transaction Coordinator Broker         Partition Leader
  │                               │                                  │
  │ 1. initTransactions()          │                                  │
  │ ─────────────────────────────►│                                  │
  │                               │ 分配 PID + 持久化 transactional.id │
  │                               │ ────────────────────────────────►│
  │                               │                                  │
  │ 2. beginTransaction()          │                                  │
  │ (本地标记开始)                  │                                  │
  │                               │                                  │
  │ 3. send() × N 条               │                                  │
  │ ─────────────────────────────────────────────────────────────────►│
  │                               │                                  │
  │                               │ (broker 写消息 + PID+Seq 到 partition log)
  │                               │                                  │
  │ 4. commitTransaction()         │                                  │
  │ ─────────────────────────────►│                                  │
  │                               │ 写 COMMIT 标记到 __transaction_state │
  │                               │ ────────────────────────────────►│
  │                               │                                  │
  │                               │ (partition leader 标记这些消息 COMMITTED)
  │                               │                                  │
  │                               │ ◄──────────────────────────────────
  │                               │                                  │
  │ 5. 完成                         │                                  │
  │                               │                                  │
```

## 完整示例一：最小可运行

**场景**：银行转账——A 扣 100 元、B 加 100 元，两条消息要么一起成功要么一起失败。

**Producer（事务）**：

```java
Properties props = new Properties();
props.put("bootstrap.servers", "broker:9092");
props.put("key.serializer", StringSerializer.class);
props.put("value.serializer", StringSerializer.class);
props.put("enable.idempotence", "true");           // 自动开幂等
props.put("transactional.id", "transfer-tx-1");   // 唯一 ID，broker 持久化

KafkaProducer<String, String> producer = new KafkaProducer<>(props);
producer.initTransactions();

try {
    producer.beginTransaction();
    // 扣 A 钱
    producer.send(new ProducerRecord<>("bank-transactions", "A", "-100"));
    // 加 B 钱
    producer.send(new ProducerRecord<>("bank-transactions", "B", "+100"));
    producer.commitTransaction();
} catch (Exception e) {
    producer.abortTransaction(); // 任何一条失败全部回滚
}
```

**Consumer（只消费已提交的事务消息）**：

```java
Properties props = new Properties();
// ... 其他配置
props.put("isolation.level", "read_committed"); // 只看 COMMITTED 的消息
props.put("enable.auto.commit", "false");

KafkaConsumer<String, String> consumer = new KafkaConsumer<>(props);
consumer.subscribe(Collections.singletonList("bank-transactions"));

while (true) {
    ConsumerRecords<String, String> records = consumer.poll(Duration.ofSeconds(1));
    for (ConsumerRecord<String, String> r : records) {
        // 业务幂等：用 key（A/B）+ 数据库唯一约束去重
        transferService.apply(r.key(), r.value());
    }
    consumer.commitSync();
}
```

**关键点**：`isolation.level=read_committed` 让 consumer 只看到 COMMITTED 的消息；Producer 的 `transactional.id` 必须唯一（否则不同 JVM 实例共用同一个会导致互相覆盖事务状态）。

## 完整示例二：真实项目场景

**场景**：电商下单→支付→发货链路，每一步都发 Kafka 消息。要求：任一环节不重复、不丢失。

**技术选型**：Producer 端开事务（`transactional.id` 按业务类型分：`order-create-tx`、`payment-success-tx`），Consumer 端 `read_committed` + 业务表唯一索引 + Outbox 模式。

**Producer（Outbox + 事务）**：

```java
@Transactional  // Spring 的 DB 事务 + Kafka 事务一起
public void createOrder(CreateOrderCommand cmd) {
    Order order = new Order(...);
    orderRepo.save(order);
    outboxRepo.save(new OutboxEvent("order.created", order.getId(), order));
    // KafkaTemplate.executeInTransaction 把 DB 写 + Kafka 发绑成一个事务
    kafkaTemplate.executeInTransaction(kt -> {
        kt.send("order-events", order.getId(), order);
        kt.send("outbox-events", outboxEvent.getId(), outboxEvent);
        return null;
    });
}
```

**Consumer（幂等 + 状态机）**：

```java
@KafkaListener(topics = "order-events", groupId = "order-processor",
    properties = "isolation.level:read_committed")
@Transactional
public void onOrderCreated(ConsumerRecord<String, Order> record) {
    String orderId = record.key();
    // 业务幂等：唯一索引 + SELECT FOR UPDATE 行锁
    Order existing = orderRepo.findByIdForUpdate(orderId);
    if (existing != null) {
        return; // 已处理，跳过
    }
    // 状态机驱动
    orderService.advanceStatus(orderId, "CREATED");
    // 发积分事件（另一个 Kafka topic，本方法内不直接发，用 Outbox 异步）
}
```

**为什么不用纯 Kafka 事务？** 纯 Kafka 事务只能保证 Kafka topic 之间的原子性，但不能保证「DB 写 + Kafka 发」的原子性。订单表插入成功但 Kafka 消息发出去之前服务挂了，就会「DB 有订单但下游不知道」。Outbox 模式把「写 DB + 写 outbox 表」放在一个 DB 事务里，然后 Kafka Outbox Connector（Debezium 等）异步把 outbox 表变更转成 Kafka 消息——这样「DB 写」和「消息发」最终一致。

## 版本演进与差异对比

| 版本 | 语义等级 | 关键能力 | 限制 |
|------|---------|---------|------|
| 0.10–0.10.2 | At Least Once（默认） | `acks=all` + `retries` 保证不丢 | 不支持 Exactly Once |
| 0.11–1.0 | 幂等 Producer 正式 GA | `enable.idempotence=true` + PID + Seq | 仅单 partition 内幂等，不跨 partition |
| 1.0–1.1 | 事务 Producer 预览 | `transactional.id` + 2PC | 吞吐下降 50%，Streams 未集成 |
| 1.2–2.3 | Streams 端到端 Exactly Once | `processing.guarantee=exactly_once` | Streams 内部状态存储与输出事务绑定 |
| 3.0+ | 事务默认开启（幂等） | Kafka 3.0+ `enable.idempotence` 成为默认 | 事务 producer 吞吐仍比非事务低 30% |
| 3.5+ | transactional.timeout.ms | 可配置事务超时（默认 1min），长事务场景可调大 | — |

## 常见误区与自测

**误区 1：开了 `enable.idempotence=true` 就是 Exactly Once**

❌ 错误理解：幂等 = Exactly Once。
✅ 正确理解：幂等 Producer 只保证 broker 端不重复写入（PID+Seq 去重），但 consumer 端还是可能因为 Rebalance 重复消费。完整 Exactly Once 需要 **幂等 Producer + 事务 Producer + Consumer read_committed + 业务幂等** 四件套。

**误区 2：事务 Producer 吞吐量和非事务一样**

❌ 错误理解：事务只是加个标记，没成本。
✅ 正确理解：事务 producer 每条消息要写两次 transaction log（一次 BEGIN 标记、一次 COMMIT/ABORT 标记），broker 端还要维护事务状态，吞吐量通常降 30-50%。高吞吐场景（每秒几十万条）用事务前要压测。

**误区 3：`read_committed` 读不到事务消息**

❌ 错误理解：设了 isolation.level=read_committed 就能读到所有消息。
✅ 正确理解：`read_committed` **只读已 COMMIT 的事务消息**——如果 producer 正在执行事务还没 COMMIT，这些消息对 consumer 不可见。如果 producer ABORT 了，这些消息直接被丢弃（不会出现在 partition log 里）。这个行为保证了 consumer 永远不会看到「半成品事务」。

**误区 4：业务幂等不如 Kafka 事务可靠**

❌ 错误理解：Kafka 事务是完美方案，业务幂等是落后手段。
✅ 正确理解：两者互补。Kafka 事务解决「消息投递层面的原子性」，业务幂等解决「应用层处理层面的去重」。实际上 **两者都要**——Kafka 事务不能防止 Rebalance 导致的重复消费，必须业务层再兜一层。

## 自测/面试问题及简答

**Q1：Kafka 消息语义的三档是什么？**
A：① At Most Once——可能丢不重复（auto.commit + 不重试）；② At Least Once——可能重复不丢（手动 commit + 重试 + ack=all）；③ Exactly Once——既不丢也不重复（幂等 + 事务 + 业务幂等）。

**Q2：幂等 Producer 的去重原理？**
A：broker 给每个 producer 分配唯一 PID（Producer ID），每条消息带 PID + Sequence Number。broker 在每个 partition 里维护「每个 PID 最近 5 条的 Seq」，收到重复的（已见过的 PID+Seq）就静默丢弃。只保证单个 partition 内幂等。

**Q3：事务 Producer 和幂等 Producer 的关系？**
A：事务 producer 底层**已经开启了幂等**——`transactional.id` 持久化到 broker（重启也不丢），broker 通过 transaction log 维护事务状态。事务 producer = 幂等 + 2PC 跨 partition 原子提交。

**Q4：`transactional.id` 为什么必须唯一？**
A：broker 通过 `transactional.id` 关联 producer 实例和它之前的事务状态。如果两个 JVM 实例共用同一个 `transactional.id`，broker 会认为是同一个 producer 重启了，前一个 producer 正在进行的事务可能被判定为超时 ABORT，或者两个实例的事务状态互相覆盖。生产环境一般按业务类型 + pod 后缀组合生成唯一值。

**Q5：`isolation.level=read_committed` 为什么默认不开启？**
A：`read_uncommitted`（默认）延迟更低、吞吐更高，适合不需要 Exactly Once 的场景。`read_committed` 要等 broker 标记 COMMIT 后才能让 consumer 看到消息，有额外的确认延迟。Kafka 把默认设为 `read_uncommitted` 是为了让普通场景不被性能拖累。

**Q6：Spring Kafka 如何简化事务配置？**
A：加 `spring.kafka.producer.transaction-id-prefix=tx-` 自动开启幂等 + 事务；`KafkaTemplate.executeInTransaction()` 把多条 `send()` 包在一个事务里；Consumer 端加 `@Transactional` 让 `listener` 方法与 Kafka 提交绑定。`ChainedKafkaTransactionManager` 可以把 DB 事务和 Kafka 事务串起来（真正的分布式事务还是靠 Outbox）。

**Q7：什么场景不值得用 Exactly Once？**
A：① 丢几条没关系的（日志采集、指标上报）；② 吞吐量 > 10 万/s 的高频场景（事务开销太大）；③ 跨 DB 操作（Kafka 事务不能覆盖 DB，还得 Outbox）。这些场景用 At Least Once + 简单的业务幂等（比如 Redis SET NX）就够了。

**Q8：`processing.guarantee=exactly_once`（Streams）做了什么？**
A：Kafka Streams 内部开启事务——每个 Processor 的 state.store 变更和输出消息一起包在一个事务里，`EOS` 模式下 consumer 用 `read_committed`，producer 用 `transactional.id`。保证「状态变更 + 输出消息」要么同时生效要么同时不生效。

**Q9：事务超时了会怎样？**
A：`transaction.timeout.ms`（默认 1min）超过后，broker 会强制 ABORT 该 producer 进行中的事务，producer 端会抛 `ProducerFencedException` 或 `TimeoutException`。长事务场景（比如等外部 RPC 返回后再 commit）要调大这个值。

**Q10：Kafka 事务和 DB 事务能自动联动吗？**
A：**不能**。Kafka 事务只保证 Kafka 内部（多个 topic partition）的原子性，DB 事务只保证数据库操作的原子性。要实现「DB 写 + Kafka 发」的原子性，必须用 **Outbox 模式**——写 DB 时同时写 outbox 表（同一个 DB 事务），然后用 CDC 工具（Debezium / Kafka Outbox Connector）把 outbox 表变更异步转成 Kafka 消息。这是 SAGA 模式的一种实现。', version = version + 1 WHERE knowledge_point_id = 1537;

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：Kafka 有 producer（发消息）和 consumer（收消息），但「处理数据」还要自己写应用代码。Kafka Streams 是 Kafka 生态里的流处理库——不用起独立集群（不像 Flink/Spark Streaming），就用普通 Java 应用就能做实时 ETL、聚合、join、窗口计算，底层用 Kafka 主题做状态存储，扩展性和 Kafka 本身一致。

**概念地图**

```
Kafka Streams 核心模型
├── KStream：无 key 或有 key 的数据流（每条独立，可有重复）
├── KTable：带 key 的更新流（像数据库表，key 最新值覆盖旧值）
├── GlobalKTable：全局表（可跨 key 做 lookup join）
├── Processor API：比 DSL 更灵活的底层编程接口
├── State Store：RocksDB 存状态（可持久化到 Kafka changelog topic）
└── Topology：所有处理步骤的 DAG 拓扑
```

学完能做什么：写一个「实时统计商品每分钟浏览量」的 Streams 应用，理解 KStream 和 KTable 的区别、窗口计算、状态存储、Exactly Once 模式。

## 一句话理解

生活化类比：Flink/Spark Streaming 是「工厂流水线」——需要专门盖一个车间（集群）、接电源（资源调度）、买材料（内存 CPU）。Kafka Streams 是「厨房料理台」——就在厨房一角（你的 Java 应用里），用现成的锅碗瓢盆（Kafka topic），直接开干。

技术定义：轻量级流处理库，把流处理逻辑嵌入普通 Java 应用，不依赖外部计算集群，状态存在 Kafka 主题里，扩展性 = Kafka broker 数量。

## 为什么需要它

很多场景不需要 Flink/Spark Streaming 那么重的集群——实时 ETL（把原始日志转成结构化格式存 ES）、简单聚合（每分钟 PV/UV）、两个 topic 做 lookup join（订单流 + 用户信息表）、事件驱动的风控规则引擎——这些用 Streams 几百行代码搞定，不需要运维独立流处理集群。

但 Streams 也有限制：大状态 join（几个 GB 的表）、复杂 CEP（连续复杂事件处理）、高吞吐窗口计算——这些还是 Flink 更强。Streams 适合「中等规模实时处理 + 与 Kafka 生态紧耦合」的场景。

## 核心概念逐个讲

**1. KStream 与 KTable**

是什么：KStream 是「消息流」——`topic` 上每条消息都过一次，key 相同也不合并；KTable 是「更新日志流」——key 相同的消息视为「对该 key 的更新」，内存里只保留每个 key 的最新值（像 HashMap，key → value）。

生活例子：KStream 是快递流水（每一票都记下来），KTable 是电话簿（同一个人换了号码就更新，只留最新的）。

代码里：`builder.stream("orders")` 创建 KStream；`builder.table("customer-profiles")` 创建 KTable。

**2. 窗口（Windowing）**

是什么：按时间窗口聚合数据——滚动窗口（Tumbling，不重叠）、滑动窗口（Hopping，可重叠）、会话窗口（Session，按活跃间隔切）。窗口内聚合（count/sum/avg），窗口结束时输出结果。

生活例子：滚动窗口是「每小时统计一次快递量」；滑动窗口是「每 10 分钟看过去 1 小时的快递量」；会话窗口是「用户连续 5 分钟没操作算一个会话」。

代码里：`windowedBy(TimeWindows.of(Duration.ofMinutes(1)))` 做 1 分钟滚动窗口，`windowedBy(TimeWindows.ofSizeWithNoGrace(...).advanceBy(...))` 做滑动窗口。

**3. Topology 与 Processor**

是什么：Topology 是所有处理步骤的 DAG 拓扑图，`StreamsBuilder` 一步步组装成 Topology，最后 `KafkaStreams.start()` 启动整个拓扑。DSL（high-level）用链式 API，Processor API（low-level）更灵活——自定义 Processor、Interceptor、状态存储访问。

生活例子：Topology 是电路图，每个 DSL 步骤是电阻/电容，`start()` 是通电。

代码里：`StreamsBuilder → KStream → filter → map → groupBy → windowedBy → count → toStream → sink → KafkaStreams.start()`。

## 它是怎么工作的

**启动 → 运行 → 重启流程**

1. `new KafkaStreams(topology, config)` 创建实例；`start()` 启动。
2. Streams 自动向 Kafka 提交「消费 + 生产」的消费组，每个任务（Task）对应一个 Kafka 分区。
3. 每个 Task 有自己的 State Store（默认 RocksDB 存磁盘，changelog topic 存 Kafka）。
4. 消息从 source topic 拉 → 经过 Topology 处理 → sink topic 输出。
5. 应用重启时，Streams 从 changelog topic 恢复 State Store，自动 Rebalance 任务。

**流程图**

```
source topic → [Task 1: filter → map → groupBy → window → count] → sink topic
                 ↑              ↑
              State Store    State Store
              (RocksDB)      (RocksDB)
                 ↑              ↑
              changelog topic  changelog topic
              (Kafka)          (Kafka)
```

## 完整示例一：最小可运行

**场景**：实时统计 `page-views` topic 里每秒每个商品的浏览量，输出到 `pv-per-second` topic。

**Topology 代码**：

```java
public class PageViewCounter {
    public static void main(String[] args) {
        Properties props = new Properties();
        props.put(StreamsConfig.APPLICATION_ID_CONFIG, "pv-counter");
        props.put(StreamsConfig.BOOTSTRAP_SERVERS_CONFIG, "broker:9092");
        props.put(StreamsConfig.DEFAULT_KEY_SERDE_CLASS_CONFIG, Serdes.String().getClass());
        props.put(StreamsConfig.DEFAULT_VALUE_SERDE_CLASS_CONFIG, Serdes.String().getClass());

        StreamsBuilder builder = new StreamsBuilder();

        KStream<String, String> pageViews = builder.stream("page-views");

        // 1 秒滚动窗口，key = 商品 ID
        KTable<Windowed<String>, Long> pvPerSec = pageViews
            .selectKey((k, v) -> extractProductId(v))
            .groupBy((productId, v) -> productId)
            .windowedBy(TimeWindows.ofSizeWithNoGrace(Duration.ofSeconds(1)))
            .count(Materialized.as("pv-count-store"));

        pvPerSec.toStream()
            .map((windowed, count) -> new KeyValue<>(
                windowed.key(),
                String.format("product=%s windowStart=%d count=%d",
                    windowed.key(), windowed.window().start(), count)))
            .to("pv-per-second");

        KafkaStreams streams = new KafkaStreams(builder.build(), props);
        streams.start();
        Runtime.getRuntime().addShutdownHook(new Thread(streams::close));
    }
}
```

**关键点**：`APPLICATION_ID_CONFIG` 是 Streams 的「应用名」，既是消费组 ID 也是状态存储 changelog topic 的前缀；`TimeWindows.ofSizeWithNoGrace` 是 Kafka 3.0+ 新 API（替代已弃用的 `TimeWindows.of(Duration.ofSeconds(1))`），不再等待「迟到数据」（grace period=0）。

## 完整示例二：真实项目场景

**场景**：电商风控——实时识别 5 分钟内同一 IP 下单超过 10 次的可疑行为（黄牛刷单），输出到 `risk-alerts` topic 触发人工审核。同时维护 IP→user 的 lookup join，关联用户画像。

**完整 Streams 应用**：

```java
public class RiskDetectionStreams {
    public static void main(String[] args) {
        Properties props = new Properties();
        props.put(StreamsConfig.APPLICATION_ID_CONFIG, "risk-engine");
        props.put(StreamsConfig.BOOTSTRAP_SERVERS_CONFIG, "broker:9092");
        props.put(StreamsConfig.PROCESSING_GUARANTEE_CONFIG, StreamsConfig.EXACTLY_ONCE_V2);
        props.put(StreamsConfig.CACHE_MAX_BYTES_BUFFERING_CONFIG, 10 * 1024 * 1024);

        StreamsBuilder builder = new StreamsBuilder();

        KStream<String, String> orders = builder.stream("order-events");
        GlobalKTable<String, String> userProfiles = builder.globalTable("user-profiles");

        // 订单流按 IP 聚合（从订单 JSON 里解析 ip 字段）
        KStream<String, String> ordersByIp = orders
            .mapValues(v -> parseOrderJson(v))  // 解析出 ip + orderId
            .selectKey((k, v) -> v.ip);          // key 设为 IP

        // 5 分钟滚动窗口，统计每个 IP 的下单次数
        KTable<Windowed<String>, Long> ipOrderCount = ordersByIp
            .groupByKey()
            .windowedBy(TimeWindows.ofSizeWithNoGrace(Duration.ofMinutes(5)))
            .count(Materialized.as("ip-count-store"));

        // 过滤：count > 10 → 可疑
        ipOrderCount.toStream()
            .filter((windowed, count) -> count > 10)
            .map((windowed, count) -> new KeyValue<>(
                windowed.key(),
                String.format("IP=%s windowStart=%d count=%d THRESHOLD=10",
                    windowed.key(), windowed.window().start(), count)))
            .to("risk-alerts");

        // 同时 lookup join：IP → 用户画像
        ordersByIp.join(userProfiles,
            (orderIpKey, order) -> order.userId,   // join key
            (order, profile) -> order + "|" + profile.riskLevel,
            Joined.with(Serdes.String(), OrderSerde, UserProfileSerde))
            .to("order-with-risk");

        KafkaStreams streams = new KafkaStreams(builder.build(), props);
        streams.start();
        Runtime.getRuntime().addShutdownHook(new Thread(streams::close));
    }
}
```

**运维要点**：
- Streams 应用可以多实例部署，`APPLICATION_ID` 相同自动 Rebalance 任务。
- 状态存储（RocksDB）在每个实例的 `state.dir` 目录，默认 `/tmp/kafka-streams`，生产环境改到有 SSD 的路径。
- `CACHE_MAX_BYTES_BUFFERING_CONFIG` 设缓存大小，默认 0（不缓存直接刷 Kafka），10-50MB 能减少 Kafka 写入压力。
- `processing.guarantee=exactly_once_v2` 开启 EOS V2 模式（Kafka 3.0+），比 V1 更轻量（只写一次 transaction log）。

**故障恢复**：实例挂了 → Streams group Rebalance → 其他实例接任务 → 从 changelog topic 恢复 State Store → 几秒内恢复。如果整个应用全挂 → 重启所有实例 → Rebalance → 从 changelog 恢复所有状态。

## 版本演进与差异对比

| 版本 | 重要变化 | 影响 |
|------|---------|------|
| 1.0–1.1 | Streams GA，DSL 基本可用 | 早期 API 限制多 |
| 1.2 | Processor API 完善 + 窗口 API 重构 | `TimeWindows.of()` 开始弃用 grace period |
| 2.0 | `branch()` 支持多分支；`GlobalKTable` 可用 | 不再只能 2 路 filter |
| 2.4 | EOS V2（transactional producer 优化） | 比 V1 少一半 transaction log 写入 |
| 3.0+ | `EXACTLY_ONCE_V2` 成为默认；旧的 `EXACTLY_ONCE` 弃用 | 新代码不用改就能享 EOS V2 的性能 |
| 3.5+ | Punctuator 支持按 wall-clock 时间触发 | 以前只支持 event-time |

## 常见误区与自测

**误区 1：Streams 可以处理任意大的状态**

❌ 错误理解：State Store 存 Kafka changelog，无限扩容。
✅ 正确理解：RocksDB State Store 存在应用本机磁盘，每个实例的磁盘空间限制了单实例能处理的状态量。大状态 join（几个 GB）需要分 key 到多个实例，或者用 GlobalKTable（全量复制到每个实例，但内存压力大）。

**误区 2：KStream 和 KTable 可以互换**

❌ 错误理解：`builder.stream()` 和 `builder.table()` 功能一样。
✅ 正确理解：KStream 每条消息都流过去，key 相同的两条消息 **不会** 合并；KTable 是 key→最新值的 map，key 相同的两条消息会 **覆盖**。选哪个取决于业务——订单流水要 KStream（不能丢历史），用户当前余额要 KTable（只关心最新）。

**误区 3：Streams 状态恢复很慢**

❌ 错误理解：重启要拉全量 changelog topic，很慢。
✅ 正确理解：Streams 的 changelog topic 有 compaction（默认开启），只保留每个 key 的最新值。恢复时只拉 compaction 后的数据，通常几秒到几分钟就能起来（取决于状态量大小）。

**误区 4：Windowed count 自动清理**

❌ 错误理解：窗口结束后状态自动删除。
✅ 正确理解：`TimeWindows` 默认有 24h 的保留期（可以用 `TimeWindows.of(...).grace(Duration.ofDays(7))` 调整），窗口状态会保留到保留期结束。这是为了处理迟到数据——如果设 `grace(Duration.ZERO)` 就不接收迟到数据，窗口一结束马上丢弃。

## 自测/面试问题及简答

**Q1：Kafka Streams 和 Flink/Spark Streaming 的核心区别？**
A：Streams **不依赖独立计算集群**——就是普通 Java 应用，状态存 Kafka changelog。Flink/Spark 需要独立集群（YARN/K8s），状态存 checkpoint（Flink）或 executor 内存。Streams 轻量但复杂计算（大状态 join、CEP）不如 Flink。

**Q2：KStream 和 KTable 怎么选？**
A：看业务语义——① 需要处理「每条消息」用 KStream（订单流水、埋点事件）；② 需要「key 的最新快照」用 KTable（用户余额、商品价格）；③ 两者可以互相转换：`KTable.toStream()` 变 KStream、`KStream.toTable()` 变 KTable（但会丢失 KStream 的重复 key 语义）。

**Q3：Streams 应用如何扩缩容？**
A：和 Kafka consumer group 一样——直接启动/关闭应用实例，`APPLICATION_ID` 相同，Streams 自动 Rebalance Tasks。Task 数不能超过输入 topic 的 partition 数（和 consumer 一样）。想扩 Task 数必须先扩 topic partition。

**Q4：什么是 GlobalKTable？什么时候用？**
A：GlobalKTable 把整个 topic 全量复制到每个 Streams 实例的状态存储，**支持跨 key 的 lookup join**（普通 KTable join 只能按相同 key 连）。适合「维表 join」场景——订单流（按 userId 分区）join 用户信息表（不一定按 userId 分区），用 GlobalKTable 才能跨 key join。

**Q5：Streams 的 Exactly Once 怎么实现的？**
A：Kafka 3.0+ 默认 EOS V2——Producer 端 `enable.idempotence=true` + `transactional.id`，Consumer 端 `isolation.level=read_committed`。每个 Task 的 State Store 变更和输出消息包在一个事务里，要么一起生效要么一起回滚。

**Q6：State Store 存在哪？**
A：两层存储——① 本机磁盘：RocksDB 快速读写（默认在 `/tmp/kafka-streams/<appid>/<taskid>/`）；② Kafka changelog topic：每个 State Store 对应一个 changelog topic（命名 `<appid>-<store>-changelog`），持久化每个 key 的变更。重启时从 changelog 恢复。

**Q7：`Materialized.as("pv-count-store")` 是干什么的？**
A：给 count 操作的 State Store 起名字。有了名字后，① changelog topic 名字稳定（不用每次猜）；② 可以用 `Topology.describe()` 画出完整拓扑图时看到每个节点的 store 名；③ 可以在 K8s 里精确监控每个 store 的 RocksDB 大小。

**Q8：窗口类型有哪些？**
A：三种——① 滚动窗口（Tumbling）：`TimeWindows.ofSizeWithNoGrace(Duration.ofMinutes(1))`，窗口不重叠；② 滑动窗口（Hopping）：`TimeWindows.ofSizeWithNoGrace(...).advanceBy(...)`，可重叠；③ 会话窗口（Session）：`SessionWindows.withGap(Duration.ofMinutes(5))`，按无操作间隔切。

**Q9：Streams 和 Spring Cloud Stream 的关系？**
A：Spring Cloud Stream 是「消息驱动微服务框架」，可以选择不同 binder（Kafka、RabbitMQ、Redis）。Kafka Streams 是底层库。Spring Cloud Stream **可以**集成 Kafka Streams（当 binder 是 Kafka 时），但也可以不用 Streams——只做简单的 send/receive。

**Q10：Streams 的 `cache.max.bytes.buffering` 默认 0 好不好？**
A：默认 0 意味着「每个窗口 count 都立刻发 changelog 和输出」，Kafka 写入压力大。生产环境建议 10-50MB——累积一定数据量后批量写，减少 Kafka 往返次数、降低 broker 压力。但 cache 有代价：窗口结束后还没刷出去的数据会延迟可见。', version = version + 1 WHERE knowledge_point_id = 1538;

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：Kafka broker 集群、topic 分区与副本、ISR 机制。「运维」就是让 broker 集群跑得稳、topic 设计合理、性能不瓶颈——包括分区规划（多少分区、怎么分）、broker 选型（磁盘/CPU/内存）、调优参数（num.io.threads、log.flush.interval.messages）、集群扩缩容、滚动升级。

**概念地图**

```
Kafka 运维核心
├── 分区规划：分区数 = 峰值吞吐 ÷ 单分区上限（≈ 100MB/s）
├── Broker 选型：磁盘（SSD > HDD）、CPU（多核 > 高频）、内存（OS cache > JVM heap）
├── 关键参数：num.io.threads、num.network.threads、replica.lag.time.max.ms
├── 扩缩容：新 broker 加入 → 自动 Rebalance 副本
├── 滚动升级：先升级 follower 再升级 controller（Kafka 3.0+ 支持 ZK-less 升级）
└── 安全：ACL、SASL、TLS 加密
```

学完能做什么：给 10 万/s 峰值的业务规划分区数、计算 broker 规格、看懂 broker 日志里的 Under-replicated Partition 告警、完成一次滚动升级。

## 一句话理解

生活化类比：Kafka 集群是一个物流中心——topic 是仓库、partition 是货架、broker 是运输车辆。运维就是规划多少货架能放下多少货、用什么车运最快、车坏了怎么换、仓库满了怎么加货架。

技术定义：围绕 Kafka broker 集群的规划、部署、调优、监控、扩缩容、升级等一系列保障 Kafka 稳定运行的活动。

## 为什么需要它

Kafka 是整个数据管道的「中枢神经」——broker 挂了、topic 分区不够、磁盘满了，全链路消息生产消费都停。线上大促时 Kafka 集群的吞吐、稳定性直接决定业务能不能扛住峰值。好的运维能让 Kafka 集群「平时跑得稳、峰值扛得住、出问题快速恢复」。

## 核心概念逐个讲

**1. 分区数规划**

是什么：分区数决定了 Kafka 的并行度上限——producer 能同时写多少、consumer 能同时读多少、broker 能同时处理多少请求。一个 partition 是一条追加写日志，单 partition 吞吐上限约 **100 MB/s 写 + 100 MB/s 读**（普通机械盘，SSD 可到 500 MB/s+）。

生活例子：货架越多，工人同时搬货越快；但货架太多（> broker 磁盘数），有些货架会空着。

实践公式：`分区数 = 峰值总吞吐 ÷ 单分区目标吞吐（建议留 2-3 倍安全系数）`。例如峰值 10 万消息 / s、平均 1KB/条 = 100 MB/s，单分区目标 50 MB/s → 至少 2 个分区；留 3 倍安全系数 → 6 个分区。同时分区数 **不能超过 broker 数 × 磁盘数**（每个 broker 每个磁盘最多一个分区 leader）。

**2. Broker 硬件选型**

是什么：Kafka 对硬件的要求和传统数据库完全不同——**顺序追加写**不依赖随机 IO，**OS page cache** 比 JVM heap 重要，**网络带宽**是关键瓶颈。

| 组件 | 推荐配置 | 原因 |
|------|---------|------|
| 磁盘 | SSD（NVMe 最好），至少 3000 IOPS | 顺序追加写也需要高 IOPS 来扛大量 producer 并发 flush。HDD 适合低吞吐场景 |
| CPU | 8 核 +，睿频 3.0GHz+ | Kafka 编码/解码请求、维护 ISR 都耗 CPU |
| 内存 | 16-32GB JVM heap + 64GB OS memory | JVM heap 用 16-32GB，剩下全留给 OS page cache（Kafka 写磁盘其实是写 OS cache，OS 异步刷盘） |
| 网络 | 万兆网卡（10Gbps） | 高吞吐场景 producer/consumer 带宽容易打满 |

**3. 关键调优参数**

是什么：几对最影响性能的 broker 参数：

| 参数 | 默认值 | 生产推荐 | 作用 |
|------|--------|---------|------|
| `num.io.threads` | 8 | ≥ broker 磁盘数 × 2 | IO 线程数（磁盘 flush / 网络 send / 网络 recv） |
| `num.network.threads` | 3 | 8-16 | 处理网络请求的线程 |
| `replica.lag.time.max.ms` | 30000 | 60000+ | Follower 落后 Leader 超过多久才被踢出 ISR（网络抖动时别误踢） |
| `log.flush.interval.messages` | Long.MAX | 5000000 | Broker 攒多少条消息刷一次磁盘（越大刷盘越少） |
| `log.retention.hours` | 168（7天） | 按业务 | 消息保留时长，决定磁盘占用 |
| `log.cleanup.policy` | delete | compact（KTable / Kafka Streams 状态 topic） | 旧消息清理策略 |

## 它是怎么工作的

**扩容分区 → 新 broker → 滚动升级 流程**

```
扩分区：kafka-topics.sh --alter --topic X --partitions N（只能增不能减）
新 broker：启动新节点（broker.id 唯一）→ 加入集群 → 自动从其他 broker 拉副本
滚动升级：先 follower broker → 逐个重启 → 等 ISR 同步完 → 最后升级 controller
```

## 完整示例一：最小可运行

**场景**：规划一个峰值 20 万消息 / s、平均 2KB/条的订单 topic，算分区数和 broker 规格。

**规划步骤**：

```
1. 算吞吐：20 万条/s × 2KB = 400 MB/s 写 + 400 MB/s 读（假设消费与生产并行）

2. 分区数：
   单 partition 目标吞吐 = 50 MB/s（保守，留余量）
   分区数 = 400 MB/s ÷ 50 MB/s = 8 个
   × 3 倍安全系数 = 24 个 partition

3. Broker 数：
   副本数 = 3（高可用）
   总 partition 副本 = 24 × 3 = 72
   每 broker 磁盘数 = 4（NVMe SSD）
   最少 broker 数 = 72 ÷ 4 = 18 → 选 20 个（留冗余）

4. Broker 规格：
   磁盘：4 × 2TB NVMe SSD（每 partition leader 平均 ~50GB，30 天 retention）
   CPU：16 核 Xeon Platinum 8375C 或 AMD EPYC
   内存：32GB JVM heap + 64GB OS = 96GB 总内存
   网络：双万兆网卡 bond
```

**创建 topic**：

```bash
kafka-topics.sh --bootstrap-server broker:9092 --create \
  --topic order-events \
  --partitions 24 \
  --replication-factor 3 \
  --config segment.bytes=536870912 \
  --config retention.ms=2592000000 \
  --config min.insync.replicas=2

# 验证
kafka-topics.sh --bootstrap-server broker:9092 --describe --topic order-events
```

## 完整示例二：真实项目场景

**场景**：5 节点 Kafka 2.8 集群，升级到 3.5 版本。步骤和注意事项。

**升级计划**：

| 步骤 | 动作 | 检查项 |
|------|------|--------|
| 0 | 升级 controller 到 3.0.2（2.8→3.5 不能跳，先升到中间版） | Controller 正常选举完成 |
| 1 | 滚动重启 follower broker（broker.id 大的先） | 每重启一个等 UnderReplicatedPartitions = 0 再下一个 |
| 2 | broker 全部到 3.0.2 后，升级 controller 到 3.5.0 | Controller 正常 |
| 3 | 再次滚动重启所有 broker 到 3.5.0 | UnderReplicatedPartitions = 0 |
| 4 | 客户端（producer/consumer）升级到 3.5 client | 兼容老 broker（Kafka client 向前兼容 broker） |

**关键配置变更（Kafka 3.5 相对 2.8）**：
- 新增 `controller.quorum.voters`（ZK → KRaft，3.0+ 支持），如果还在 ZK 模式就不用改。
- `group.initial.rebalance.delay.ms` 默认从 3s → 3s 不变，但建议 10s+（防止滚动重启 Rebalance 风暴）。
- `offsets.topic.replication.factor` 默认从 3 → 3 不变。
- Kafka 3.5 弃用的参数：`log.retention.check.interval.ms`、`offsets.roll.check.interval.ms`（改为统一用 `log.retention.check.interval.ms`）。

**故障预案**：升级前用 MirrorMaker 2 做一套冷备集群，如果升级过程出问题（broker 不能选举 controller、ISR 不同步），快速回滚 broker 到 2.8、客户端回滚到 2.8 client。

## 版本演进与差异对比

| Kafka 版本 | 架构变化 | 运维影响 |
|-----------|---------|---------|
| 2.8 | 引入 KRaft（可选 ZK-less） | 新集群可以不用 ZK，运维简化 |
| 3.0 | KRaft 正式 GA，推荐新集群使用 | 老集群仍可用 ZK，但官方标记 deprecated |
| 3.3 | ZK → KRaft 在线迁移工具 | 老集群可以不重启直接迁到 KRaft |
| 3.5 | KRaft 支持 Observer（只读成员） | KRaft 集群可以加 Observer 节点做读写分离、跨区域容灾 |

## 常见误区与自测

**误区 1：分区数越多越快**

❌ 错误理解：分区数无限加能无限提升吞吐。
✅ 正确理解：① broker 磁盘数限制了单 broker 能有的分区数上限；② 每个 partition 都要消耗内存（ISR 元数据、log offset 索引）；③ producer 端 metadata 请求随分区数线性增长。分区数 = broker 磁盘数 × 1-2 倍是合理范围，再多反而慢。

**误区 2：Broker 上 JVM heap 配越大越好**

❌ 错误理解：Kafka 是 Java 应用，heap 越大越快。
✅ 正确理解：Kafka 主要靠 **OS page cache** 加速读写（顺序追加写先写到 OS cache，OS 异步刷盘）。JVM heap 只用来存 ISR、metadata、请求队列这些。heap 太大 GC 停顿长反而影响延迟。实践中 heap = 16-32GB 足够，剩下全给 OS（64GB+ 内存全留给 cache）。

**误区 3：磁盘满了自动扩容就行**

❌ 错误理解：云盘可以随时扩容，满了不怕。
✅ 正确理解：broker 磁盘满时 **会停止接收新请求**（`log.dirs` 任何一个目录满 90% broker 就报错）。分区副本的 leader/follower 都在这个 broker 上的 topic 会完全不可用。必须在磁盘达到 85% 时就告警、清理旧 topic、扩 retention、或迁移分区到其他 broker。

**误区 4：滚动升级先升级 controller 还是 follower？**

❌ 错误理解：先升级 controller 好，新 controller 能管理老 follower。
✅ 正确理解：**先升级 follower、最后升级 controller**。原因：Controller 要管理集群元数据、协调 ISR、选举 leader。如果 controller 先升级到新版，旧 follower 还在跑老版，新版 controller 发的某些 RPC（如 KRaft 相关）老 follower 可能不认识。反过来 follower 先升级（新版 follower 兼容旧 controller），最后 controller 升级后集群就统一了。

## 自测/面试问题及简答

**Q1：Broker 的 JVM heap 建议配多少？**
A：16-32GB。Kafka 主要靠 OS page cache 而不是 JVM heap 加速读写，heap 用来存 ISR 元数据、请求队列、producer batch cache。太大（>48GB）GC 停顿长、影响 tail latency；太小（<8GB）元数据不够用、topic 多时 OOM。JVM 设 `-Xms32g -Xmx32g`（固定堆大小，避免动态调整）。

**Q2：怎么判断需要扩 broker？**
A：三个指标——① broker 磁盘使用率 > 85% 且增长快；② UnderReplicatedPartitions 频繁出现（ISR 跟不上 follower 同步速度）；③ producer/consumer broker 端 CPU > 80% 持续 10 分钟以上。满足任意一个就该扩。

**Q3：Partition 能减少吗？Topic 能删吗？**
A：**分区只能增不能减**——Kafka 不支持 partition 减少（实现上要做 reassign，代价大且容易丢数据）。Topic 可以删（`kafka-topics.sh --delete`），但默认 Kafka 2.0+ `delete.topic.enable=true`，删之前确认下游不再消费。

**Q4：`min.insync.replicas` 设多少？为什么？**
A：设 2（3 副本集群）。含义：producer `acks=all` 时，必须等至少 `min.insync.replicas` 个 ISR 副本确认后才算 ack 成功。3 副本集群设 2 是经典平衡——能容忍 1 个副本失联不影响写、2 个失联写会阻塞（保护数据安全）。如果设 1 就退化成单副本安全。

**Q5：怎么处理 Under-replicated Partition（URP）？**
A：URP 表示某些 topic 的 ISR 正在缩小（follower 落后 leader 超过 `replica.lag.time.max.ms`）。步骤：① 用 `kafka-topics.sh --describe` 看哪些 topic 有 URP；② 查对应 follower broker 的日志（是否 GC 停顿、磁盘慢、网络堵）；③ 临时调大 `replica.lag.time.max.ms` 给 follower 更多时间（默认 30s，可调到 60s+）；④ 根因修复（加磁盘、改 GC 策略、扩容网络）。

**Q6：MirrorMaker 2 怎么用？容灾架构？**
A：MirrorMaker 2（Kafka 2.4+ 引入，替代 MM1）基于 Connect 框架，配置简单——在每个集群起 Mirror Connector，配好 `source.cluster.alias` 和 `target.cluster.alias`，自动双向同步 topic、group、ACL。容灾架构：两个机房各一套 Kafka 集群，MM2 双向同步 topic A ↔ A''、消费组 B ↔ B''。正常情况下两边独立跑，灾备时切到另一边用镜像 topic。

**Q7：KRaft 和 ZK 的本质区别？**
A：ZK 是**外部协调组件**（Kafka broker 都依赖 ZK 做 controller 选举、元数据存储、ISR 协调），KRaft 把协调逻辑**内嵌到 Kafka broker 里**（Raft 协议直接在 broker 间做 controller 选举、元数据复制）。KRaft 优点：少一套要维护的组件、Controller 切换更快、支持 ZK-less 在线迁移。缺点：KRaft 集群元数据存储更保守（topic 创建上限）。

**Q8：Broker GC 怎么调？**
A：Kafka 3.0+ 推荐 **G1GC**（替代 CMS）。关键 JVM 参数：`-XX:+UseG1GC -XX:MaxGCPauseMillis=20 -XX:InitiatingHeapOccupancyPercent=35 -XX:+ExplicitGCInvokesConcurrent -XX:G1HeapRegionSize=16m`。目标是 GC 停顿 < 20ms（不影响 ISR 同步心跳 3s 的 1/6）。如果 GC 经常 > 100ms，要么 heap 太大，要么磁盘 IO 太慢导致 GC 时线程阻塞。

**Q9：怎么安全地新增 broker？**
A：四步——① 停机状态下把 broker 配置（`broker.id=新值`、`log.dirs` 空目录、Zookeeper/KRaft 地址）复制过去；② 启动新 broker，加入集群（KRaft 模式直接 `controller.quorum.voters` 里加新节点）；③ 用 `kafka-reassign-partitions.sh --generate` 生成副本迁移方案，把其他 broker 的 partition 逐步迁到新 broker；④ 观察 UnderReplicatedPartitions = 0、新 broker 磁盘使用率正常后完成。

**Q10：Kafka 升级能不能跳版本？**
A：官方只保证**相邻大版本**兼容（如 2.8 → 3.0 → 3.2 → 3.5），不保证跳版本（如 2.8 → 3.5 可能有问题）。最稳妥的做法是每次升一个大版本、滚动重启、确认无问题再升下一个。生产环境升级前先用 MirrorMaker 2 做一套冷备集群、测试完整链路。', version = version + 1 WHERE knowledge_point_id = 1539;

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：Broker 有 JMX 指标、Consumer Group 有 lag、Producer 有发送延迟。监控体系就是「知道 Kafka 集群每个部件的健康状况、出问题能快速定位」——分为三层：**Broker 层**（节点自身健康）、**Topic 层**（业务数据管道健康）、**Consumer Group 层**（消费者处理健康）。

**概念地图**

```
Kafka 三层监控体系
├── Broker 层：CPU / 磁盘 / 内存 / 网络 / ISR / Controller
├── Topic 层：消息量 / 分区 Leader / Under-replicated / 压缩率
├── Consumer Group 层：Lag / 消费速率 /  Rebalance 次数 / 提交延迟
├── 工具栈：JMX Exporter → Prometheus → Grafana + Alertmanager
├── 告警分级：P0 紧急（broker 全挂、disk full）→ P1 严重（URP 持续 5min）→ P2 警告（lag 增长）
└── 仪表盘：Broker 概览、Topic 流量、Consumer Group Lag
```

学完能做什么：用 Prometheus + Grafana 搭一套 Kafka 监控，看懂每个图表的含义，能在告警触发后 10 分钟内定位根因。

## 一句话理解

生活化类比：Broker 监控是「每辆车的油耗/速度/发动机温度」，Topic 监控是「仓库每天吞吐量」，Consumer Group 监控是「每个工人搬货速度 vs 订单堆积量」。三层合起来就能一眼看出整个物流中心是不是快瘫了。

技术定义：通过 JMX 指标采集 Broker 运行状态，结合 Consumer Group Lag 和 Topic 流量，用 Prometheus + Grafana 实现 Kafka 集群的全链路可观测性。

## 为什么需要它

Kafka 集群跑在 10-20 台 broker 上，出问题时手动 `kafka-topics.sh --describe` 找不现实。监控让你在 broker 磁盘使用率 85% 时就收到告警、在 topic 某个分区的 follower 被踢出 ISR 时就知道、在 consumer lag 刚开始增长时就介入排查——而不是等业务爆炸了才被动救火。

## 核心概念逐个讲

**1. JMX 与 JMX Exporter**

是什么：Kafka broker 内置 JMX Bean（`kafka.server`、`kafka.controller`、`kafka.network` 等 30+ 类 MBean），暴露几千个指标。但 JMX 格式 Prometheus 读不懂，需要 **JMX Exporter**（Kafka 官方推荐的 Prometheus JVM 客户端 sidecar）把 JMX MBean 转成 Prometheus 格式的 metrics endpoint（HTTP `/metrics`）。

生活例子：Broker 有个仪表盘（JMX），但仪表盘上的数字是模拟信号，JMX Exporter 把它翻译成 Prometheus 能读的数字信号。

代码里：启动 broker 时加 JVM 参数 `-javaagent:/path/to/jmx_prometheus_javaagent.jar=9404:/path/to/kafka-2_0_0.yml`（9404 是 Exporter 的 HTTP 端口）。

**2. Prometheus Kafka Exporter**

是什么：除了 JMX，还有 **Kafka Exporter**（`kafka_exporter`，开源）——它是独立进程，自己连 Kafka broker，通过 admin client 拉 topic 列表、partition leader、ISR、consumer group lag 等指标。和 JMX Exporter **互补**——JMX Exporter 拉 broker 自身指标，Kafka Exporter 拉 topic/consumer 级指标。

生活例子：JMX Exporter 看车自身数据，Kafka Exporter 看仓库吞吐量和工人搬货速度。

配置：Kafka Exporter 配置文件指定要监控的 topic 列表、consumer group 列表，然后 `--kafka.brokers=broker:9092` 启动。

**3. Grafana 仪表盘**

是什么：Prometheus + jmx-exporter + kafka-exporter 组合后，Grafana 做仪表盘——Broker 概览（每 broker 的 CPU/磁盘/URP）、Topic 流量（每 topic 写入速率/分区分布）、Consumer Group Lag（每个 group 的 lag 变化曲线 + 阈值线）、Controller 状态（leader controller 在哪台 broker、选举次数）。

生活例子：物流中心的指挥中心大屏，一眼看到哪台车快漏油了、哪个仓库堆货了、哪个工人搬慢了。

社区有现成模板（Grafana Labs Dashboard ID：`721` 是 Kafka Broker Overview、`12006` 是 Kafka Exporter Dashboard）。

## 它是怎么工作的

**监控链路**

```
Broker JMX MBean → JMX Exporter (sidecar: 9404/metrics) → Prometheus scrape
                                          ↓
Topic / Consumer Lag → Kafka Exporter (独立进程 → admin client → broker) → Prometheus scrape
                                                                          ↓
                                                         Prometheus TSDB → Grafana + Alertmanager
```

## 完整示例一：最小可运行

**场景**：5 节点 Kafka 集群，搭 Prometheus + Grafana + JMX Exporter + Kafka Exporter 的完整监控。

**步骤 1：Broker 加 JMX Exporter**（broker 启动脚本里加 JVM 参数）

```bash
# 下载（每个 broker 上放一份）
wget https://repo1.maven.org/maven2/io/prometheus/jmx/jmx_prometheus_javaagent/0.20.0/jmx_prometheus_javaagent-0.20.0.jar
wget https://raw.githubusercontent.com/prometheus/jmx_exporter/main/example_configs/kafka-2_0_0.yml

# broker 的 server.properties 里不用改，改 JVM 启动参数：
export KAFKA_JMX_OPTS="-Dcom.sun.management.jmxremote=true \
  -Dcom.sun.management.jmxremote.port=9999 \
  -Dcom.sun.management.jmxremote.authenticate=false \
  -Dcom.sun.management.jmxremote.ssl=false"
export EXTRA_ARGS="-javaagent:/opt/jmx_prometheus_javaagent-0.20.0.jar=9404:/opt/kafka-2_0_0.yml"
```

**步骤 2：Kafka Exporter 部署**（Docker 示例）

```yaml
# docker-compose.yml
services:
  kafka-exporter:
    image: danielqsj/kafka_exporter:latest
    command: ["--kafka.brokers=broker1:9092,broker2:9092,broker3:9092", "--group.filter=.*"]
    ports: ["9308:9308"]
```

**步骤 3：Prometheus scrape 配置**

```yaml
# prometheus.yml scrape_configs 加：
scrape_configs:
  - job_name: ''kafka-brokers''
    static_configs:
      - targets: [''broker1:9404'', ''broker2:9404'', ''broker3:9404'']
  - job_name: ''kafka-exporter''
    static_configs:
      - targets: [''kafka-exporter:9308'']
```

**步骤 4：Grafana 导入 Dashboard**

```bash
# 导入社区模板
grafana-cli plugins install grafana-piechart-panel
# Dashboard ID 721 (Broker Overview) + 12006 (Kafka Exporter)
```

## 完整示例二：真实项目场景

**场景**：电商 Kafka 集群，三层监控 + 分级告警体系。

**Broker 层核心告警**（Alertmanager 规则）：

```yaml
groups:
  - name: kafka-broker
    rules:
      # P0: Broker 磁盘 > 90%
      - alert: KafkaDiskCritical
        expr: kafka_server_brokertopicmetrics_messagesin_total > 0 and kafka_log_logsize > 0
          and (1 - (kafka_log_logsize{kafka_log_dirst="_data"} / node_filesystem_avail_bytes{fstype="xfs"})) > 0.90
        for: 5m
        labels: {severity: P0}
        annotations: {summary: "Broker {{ $labels.instance }} 磁盘 > 90%"}

      # P1: Under-replicated Partitions 持续 5 分钟
      - alert: KafkaURP
        expr: kafka_controller_kafkacontroller_underreplicatedpartitions > 0
        for: 5m
        labels: {severity: P1}
        annotations: {summary: "URP = {{ $value }}，ISR 不正常"}

      # P1: Controller 选举次数突增
      - alert: KafkaControllerFrequentElection
        expr: increase(kafka_controller_kafkacontroller_activecontrollercount[10m]) > 2
        for: 10m
        labels: {severity: P1}
        annotations: {summary: "10 分钟内 controller 选举 > 2 次"}
```

**Topic 层核心告警**：

```yaml
  - name: kafka-topic
    rules:
      # P2: Topic 写入速率突降（可能 producer 挂了）
      - alert: KafkaTopicInboundDrop
        expr: rate(kafka_server_brokertopicmetrics_messagesin_total{topic="order-events"}[5m]) < 100
        for: 10m
        labels: {severity: P2}
        annotations: {summary: "order-events 写入 < 100/s"}

      # P1: Under-replicated for specific topic
      - alert: KafkaTopicURP
        expr: kafka_topic_partition_current_offset - kafka_topic_partition_oldest_offset > 100000
        for: 10m
        labels: {severity: P1}
```

**Consumer Group 层核心告警**（Burrow 或 Prometheus）：

```yaml
  - name: kafka-consumer
    rules:
      # P1: Lag 持续增长
      - alert: KafkaConsumerLagGrowing
        expr: kafka_consumergroup_lag > 10000
          and predict_linear(kafka_consumergroup_lag[10m], 300) > 0
        for: 5m
        labels: {severity: P1}
        annotations: {summary: "Group {{ $labels.group }} Lag 持续增长"}

      # P2: Rebalance 频繁
      - alert: KafkaFrequentRebalance
        expr: increase(kafka_consumergroup_rebalance_total[10m]) > 3
        for: 10m
        labels: {severity: P2}
```

**分级路由**：Alertmanager 把 P0 发到短信 + 钉钉 + 电话、P1 发到钉钉 + 邮件、P2 发到邮件。值班人先接 P0，如果 P0 是 broker 全挂，直接进入故障处理流程（启动备集群、切 MirrorMaker 镜像）。

## 版本演进与差异对比

| Kafka 版本 | JMX 指标改进 | 监控影响 |
|-----------|-------------|---------|
| 1.x | 基本 JMX 指标，consumer JMX 不完整 | 主要靠 broker JMX + Burrow 监控 consumer lag |
| 2.0+ | `kafka.consumergroup` MBean 增加 lag 指标 | 可以从 broker JMX 直接拿到 consumer lag，不用 Burrow |
| 2.4 | `rebalance-total`、`rebalance-latency` 指标 | Rebalance 监控更精准 |
| 3.0 | `kafka.controller` 增加 KRaft 专用指标（`KRaftLeaderElectionRate`） | KRaft 集群监控更丰富 |
| 3.5 | `kafka.server` 增加 RemoteLogManager 指标（Tiered Storage） | 分层存储监控可观测 |

## 常见误区与自测

**误区 1：JMX Exporter 和 Kafka Exporter 二选一**

❌ 错误理解：JMX Exporter 够了，Kafka Exporter 多余。
✅ 正确理解：**互补**——JMX Exporter 拉 broker 自身指标（CPU、磁盘、ISR、Controller 选举），Kafka Exporter 拉 topic/consumer 级指标（每个 topic 的写入速率、每个 consumer group 的 lag）。两者都要装，缺一个 Prometheus 仪表盘就缺一层。

**误区 2：磁盘使用率是 P0 唯一告警**

❌ 错误理解：磁盘满了最严重，只盯这个。
✅ 正确理解：磁盘满确实是 P0，但更常见的 P1 是 **URP（Under-replicated Partitions）持续 5 分钟**、**Controller 频繁选举**（10 分钟 > 2 次）、**Consumer Lag 持续增长**。这些比磁盘满更早预警，处理起来也比磁盘满简单（URP 通常是网络抖动或 follower broker GC 停顿导致的）。

**误区 3：Lag 告警设固定阈值就行**

❌ 错误理解：Lag > 10000 就告警，简单粗暴。
✅ 正确理解：应该用 **预测性告警**——不是 Lag > N 就告警，而是 **Lag 正在持续增长**（`predict_linear(lag[10m], 300) > 0`）才告警。因为大促时 Lag 冲高后几秒内自动清完是正常的（削峰填谷），只有持续增长才是真的有问题。固定阈值会导致大量误报。

**误区 4：Grafana 模板导入了就完事了**

❌ 错误理解：社区模板直接导入就好用。
✅ 正确理解：社区模板是「起点」，要改三件事——① **数据源**：Prometheus + Loki，不是默认的；② **变量**：`$datasource`、`$cluster`、`$broker` 这些要改成你自己的标签命名（Prometheus 指标的 label 名可能和模板预期不一样）；③ **告警规则**：模板里的告警阈值要改成你自己集群的容量基线（磁盘 85% vs 90%、Lag 5000 vs 10000）。

## 自测/面试问题及简答

**Q1：Kafka 监控体系分哪三层？**
A：① Broker 层（节点自身：CPU、磁盘、内存、网络、URP、Controller 选举）；② Topic 层（业务管道：每个 topic 写入速率、分区 Leader 分布、压缩率、retention 命中率）；③ Consumer Group 层（消费者处理：每个 group 的 lag、消费速率、Rebalance 次数、提交延迟）。

**Q2：JMX Exporter 和 Kafka Exporter 分别干什么？**
A：JMX Exporter（`jmx_prometheus_javaagent.jar`）是 broker 的 sidecar，把 broker JVM 暴露的 JMX MBean 转成 Prometheus metrics；Kafka Exporter（`kafka_exporter` 进程）是独立进程，自己连 Kafka broker 用 admin client 拉 topic 列表、partition、consumer group lag 等。互补关系，都要装。

**Q3：如何从 Prometheus 判断 Consumer Lag 正在增长？**
A：两个 PromQL 组合——① `predict_linear(kafka_consumergroup_lag[10m], 300) > 0`：用线性回归预测 Lag 再过 5 分钟会不会还在涨（斜率 > 0 表示增长）；② `rate(kafka_consumergroup_lag[5m]) > 100`：Lag 增长速率超过 100/分钟。两个结合比单看 Lag 绝对值好（避免大促时削峰的正常 Lag 波动误报）。

**Q4：Broker 磁盘 80% 时怎么处理？**
A：① 先看是哪个目录满、什么 topic 占了大部分空间（`du -sh /data/kafka-logs/*` 或 `kafka-log-dirs.sh`）；② 如果是某个临时 topic 或 retention 过长的 topic，临时 `kafka-topics.sh --alter --config retention.ms=...` 缩短 retention；③ 如果所有 topic 都在涨，考虑加 broker 扩容（`kafka-reassign-partitions.sh` 迁移分区）；④ 如果单 topic 量特别大，考虑分区数不够（`kafka-topics.sh --alter --partitions N` 扩分区）。

**Q5：URP 持续存在怎么排查？**
A：① 用 `kafka-topics.sh --describe` 看哪些 topic 哪些 partition 有 URP、哪个 broker 的 replica 不在 ISR 里；② 查该 broker 的日志（是否 GC 停顿、磁盘慢、网络堵塞）；③ 临时调大 `replica.lag.time.max.ms` 给 follower 更多时间（默认 30s 太小可调到 60s+）；④ 根因修复（扩磁盘、改 GC 策略、扩带宽）。

**Q6：Controller 频繁选举怎么排查？**
A：Controller 频繁选举意味着 leader controller 不断失联（可能是 broker 自身问题、网络分区、或 GC 停顿超过 `controller.election.backoff.ms`）。步骤：① 用 `kafka_controller_kafkacontroller_activecontrollercount` 看哪个 broker 当前是 controller；② 查该 broker 的日志（是否有 `Became leader`/`Lost leadership` 频繁出现）；③ 查 GC 日志（是否长 GC 停顿）；④ 查网络（`ping` broker 间延迟、`tcpdump` 抓 controller 心跳包）。

**Q7：Burrow 和 Prometheus 哪个好？**
A：**都用**。Burrow 是专门监控 Consumer Lag 的工具，特点是「平滑窗口」（Lag 瞬间冲高又回落不告警），适合做 lag 告警；Prometheus 是通用监控系统，能覆盖三层所有指标（broker + topic + consumer）。生产环境两者互补——Burrow 做 Lag 告警、Prometheus 做全链路可视化。

**Q8：Grafana 仪表盘应该有哪些核心图？**
A：① Broker 概览：每 broker CPU/磁盘/内存/URP/Controller Leader 状态（表格 + 实时图）；② Topic 流量：每个 topic 的 messages-in / bytes-in / bytes-out（按天/小时聚合）；③ Consumer Group Lag：每个 group 的 lag 变化曲线（带阈值线）；④ ISR 健康：URP 数量、Controller 选举次数、`UnderReplicatedPartitions`；⑤ 性能：broker 请求处理时间 P99、producer 发送延迟 P99、consumer fetch 延迟 P99。

**Q9：Prometheus scrape 间隔设多少？**
A：JMX Exporter 和 Kafka Exporter 一般 15-30 秒。太短（5s）Prometheus 压力大，太长（> 1min）告警不及时。Grafana 图的时间窗口要匹配 scrape 间隔——15s scrape 的图适合用 `[5m]` 聚合，30s scrape 的图适合用 `[10m]`。

**Q10：告警分级和路由怎么做？**
A：按影响分三级——P0 紧急（broker 全挂、磁盘 95%+、Controller 选举风暴）→ 短信 + 钉钉 + 电话；P1 严重（URP 持续 5min、Lag 持续增长、Controller 10min 内选举 > 2 次）→ 钉钉 + 邮件；P2 警告（Topic 写入下降、Rebalance 频繁但没 lag）→ 邮件。Alertmanager 配置 `route` 按 severity 路由到不同 receiver，同时设 `group_by: [alertname, severity]` 把同类告警合并（避免大促时几十条重复告警刷屏）。', version = version + 1 WHERE knowledge_point_id = 1540;

