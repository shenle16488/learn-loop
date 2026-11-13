-- V29: Kafka + K8s 练习题（共 11 道）
INSERT INTO question (id, knowledge_point_id, type, difficulty, stem, options, reference_answer, scoring_rubric, source, status) VALUES

-- ========== Domain 80: Kafka 深度 ==========
(5910, 1535, 'MULTIPLE_CHOICE', 4,
'关于 Kafka 消费者组 Rebalance，以下说法正确的是？',
'["消费者加入或退出、Topic 分区数变化、心跳超时都会触发 Rebalance","传统 Rebalance 期间整个消费者组会暂停消费，形成 Stop The World","StickyAssignor 会尽量保留原有分配，减少重分配影响","消费者数量可以超过分区数，多余消费者也能并行消费同一分区"]',
'1,2,3',
'["Rebalance触发条件正确","传统Rebalance会暂停整个消费者组正确","StickyAssignor尽量减少重分配正确","消费者数超过分区数时多余消费者会空闲"]',
'HUMAN', 'APPROVED'),

(5911, 1536, 'SHORT_ANSWER', 5,
'Kafka 消息积压了怎么排查？请按步骤描述根因分析框架，并给出至少 3 种处理方案和对应的适用场景。',
NULL,
'排查框架：①通过监控告警识别积压，Lag 持续上升才说明消费速度长期低于生产速度，绝对值大但稳定不一定是故障；②定位具体 Topic、消费者组和分区 Lag；③按可能性分析根因：消费者进程异常（宕机、GC、死锁）→ 业务处理太慢（同步调用下游、慢查询）→ 分区数不足（消费者数达到分区数后再加消费者也无法提升并行度）→ 生产方突发流量 → Rebalance 频繁 → 毒消息阻塞。处理方案：①临时扩容消费者，前提是分区数足够；②增加分区数，适合长期并行度不足，但分区只能增加不能减少，且要评估重平衡和顺序性影响；③跳过毒消息，可 seek 到下一条并提交位点，但会跳过未处理消息，必须审计；④降级消费逻辑，临时简化非核心处理；⑤限流生产方，需评估业务影响。长期预防包括 Lag 监控告警、DLQ 死信队列、分区容量规划和消费者健康检查。',
'["排查框架:告警→定位Topic和分区→根因分析","至少说出3种处理方案及适用场景","跳过毒消息的seek+commit机制","长期预防措施","Lag绝对值与变化趋势的区别"]',
'HUMAN', 'APPROVED'),

(5912, 1537, 'MULTIPLE_CHOICE', 4,
'关于 Kafka Exactly-Once 语义，以下说法正确的是？',
'["enable.idempotence=true 开启幂等生产者，通过 PID + Sequence Number 避免单分区内的重复写入","幂等生产者开启后自动保证跨 Topic、跨分区的 Exactly-Once","Kafka 事务通过 Transaction Coordinator 协调跨分区原子写入","消费者配置 isolation.level=read_committed 后只读取已提交的事务消息"]',
'1,3,4',
'["幂等生产者PID+Sequence保证单分区幂等正确","幂等生产者不能独自保证跨分区Exactly-Once","Kafka事务由Transaction Coordinator协调正确","read_committed只读取已提交事务消息正确"]',
'HUMAN', 'APPROVED'),

(5913, 1539, 'MULTIPLE_CHOICE', 4,
'关于 Kafka 运维，以下说法正确的是？',
'["分区数只能增加不能减少，初始规划要留冗余","Kafka Broker JVM 堆设置 6～8GB 通常足够，剩余内存留给 OS 页缓存","副本数越多吞吐量一定越高","分区数不少于 Broker 数并合理分配，有利于让每个 Broker 持有分区 Leader"]',
'1,2,4',
'["分区只能加不能减正确","JVM堆适中并给OS页缓存留内存正确","副本数主要影响可靠性和同步开销，不能认为越多吞吐越高","足够分区并合理分配有利于Leader均衡"]',
'HUMAN', 'APPROVED'),

(5914, 1540, 'MULTIPLE_CHOICE', 4,
'关于 Kafka 监控，以下哪些指标是最高优先级告警？',
'["Under Replicated Partitions > 0 持续 1min","Offline Partitions Count > 0","Consumer Lag 持续上升","Broker JVM GC Time > 1s 持续 5min"]',
'1,2',
'["URP大于0并持续存在说明副本同步风险，应高优先级告警","OfflinePartitions意味着分区不可用，应最高优先级告警","Lag上升需要结合业务SLO和持续时间判断等级","GC异常需要处理，但通常先评估URP和Offline等可用性指标"]',
'HUMAN', 'APPROVED'),

-- ========== Domain 81: Kubernetes 深度 ==========
(5915, 1541, 'SHORT_ANSWER', 5,
'Kubernetes Pod 调度器是怎么工作的？两阶段调度分别做什么？NodeSelector、NodeAffinity、Toleration 的区别是什么？',
NULL,
'调度器（kube-scheduler）两阶段调度：Phase 1 过滤（Filter），遍历候选 Node，排除不满足条件的节点，例如不健康、资源 requests 不足、端口冲突、污点不接受、亲和性或反亲和性不满足；Phase 2 打分（Scoring），给候选 Node 打分，考虑资源利用率均衡、LeastAllocated 等策略以及亲和性权重，选择得分合适的节点。调度器负责绑定决策（写入 Pod 的 nodeName），真正启动容器是节点上 kubelet 的工作。三者区别：NodeSelector 最简单，基于节点标签做等值匹配；NodeAffinity 支持 In、NotIn、Exists、Gt、Lt 等更复杂的条件和软偏好；Toleration 是 Pod 声明能够接受节点上的哪些 Taint，Taint 是 Node 上的排斥标记，两者配合实现节点隔离和专用节点调度。Toleration 只表示允许调度，不保证一定调度到该节点。',
'["两阶段过滤+打分各做什么","调度器负责绑定，kubelet负责启动容器","NodeSelector简单等值匹配","NodeAffinity支持复杂条件","Toleration是Pod声明接受节点Taint"]',
'HUMAN', 'APPROVED'),

(5916, 1542, 'MULTIPLE_CHOICE', 4,
'关于 Kubernetes 网络，以下说法正确的是？',
'["每个 Pod 有独立 IP，在没有 NetworkPolicy 限制时 Pod 默认可互通","Service ClusterIP 只在集群内部可访问，外部可用 NodePort/LoadBalancer/Ingress","kube-proxy 的 ipvs 模式在大规模 Service 场景通常比 iptables 性能好","Ingress 只负责 TCP/UDP 四层路由，不支持 HTTP/HTTPS"]',
'1,2,3',
'["Pod独立IP且默认可互通正确","Service ClusterIP只集群内正确","ipvs在大规模场景性能更好正确","Ingress主要用于HTTP/HTTPS七层路由，题目描述错误"]',
'HUMAN', 'APPROVED'),

(5917, 1543, 'SHORT_ANSWER', 4,
'Kubernetes HPA 是怎么工作的？内置指标和自定义指标有什么区别？HPA 与 VPA 为什么不能同时用？',
NULL,
'HPA（Horizontal Pod Autoscaler）按配置周期评估指标，根据指标自动增减 Pod 副本数。流程：Metrics Server 或自定义指标组件提供指标 → HPA Controller 读取指标 → 按“期望副本数 = 当前副本数 × 当前指标 / 目标指标”等公式计算并取整 → 调整工作负载的 replicas。资源指标常见为 CPU/内存（Metrics Server 提供）；自定义指标和外部指标（如 HTTP QPS、Kafka Lag）需要 Prometheus Adapter、KEDA 等组件。HPA 有扩缩容稳定窗口和速率限制，可通过 behavior 调整，避免副本数抖动。HPA 修改 replicas（水平扩缩），VPA 修改容器 CPU/内存 requests（垂直扩缩）；如果两者同时基于相同 CPU/内存指标驱动同一工作负载，会互相干扰，导致扩容判断失真或 Pod 频繁重建。若确需组合，应让 VPA 只提供建议或使用不冲突的指标，并明确控制边界。',
'["HPA工作流程","资源指标与自定义/外部指标所需组件","扩缩容稳定窗口和behavior可调","HPA改replicas与VPA改requests在相同指标下互相干扰"]',
'HUMAN', 'APPROVED'),

(5918, 1544, 'MULTIPLE_CHOICE', 4,
'关于 Kubernetes 三种探针，以下说法正确的是？',
'["livenessProbe 失败会重启容器，readinessProbe 失败只会从 Service 摘流","startupProbe 在容器启动前就开始检查，因此容器无需先启动","readinessProbe 失败后，Service endpoints controller 会把这个 Pod 从就绪后端集合移除","Spring Boot Actuator 可以暴露 /health/liveness 与 /health/readiness 端点"]',
'1,3,4',
'["liveness重启容器、readiness摘流正确","探针针对已启动的容器执行，startupProbe用于给慢启动应用更多时间，题目说启动前检查错误","readiness失败会移除就绪endpoints正确","Spring Boot Actuator可提供liveness和readiness探针端点"]',
'HUMAN', 'APPROVED'),

(5919, 1547, 'SHORT_ANSWER', 5,
'Pod 卡成 CrashLoopBackOff 怎么排查？请按步骤描述。',
NULL,
'排查 SOP：①执行 `kubectl describe pod <pod>`，查看 Events 和容器状态，重点关注 Back-off restarting 之前的事件、退出码和 Last State，寻找重启根因。②执行 `kubectl logs <pod> --previous`，查看上一次容器崩溃前的日志，这是定位反复崩溃的关键；当前容器日志可能为空。③核对常见原因：应用启动异常（配置错误、数据库连不上，结合日志堆栈）、livenessProbe 过于激进、资源配置错误、依赖服务不可用、OOMKilled（Exit Code 137）。④如果是探针问题，可先暂时移除或放宽探针并确认应用能否稳定启动，再配置合理的 startupProbe、readinessProbe 和 livenessProbe，避免用 livenessProbe 长时间掩盖启动失败。⑤如果是 OOMKilled，调大内存 limits 并排查应用内存泄漏。⑥如果是启动异常，根据 --previous 日志里的完整错误堆栈修复配置或代码，再观察重启次数和事件是否恢复正常。',
'["Step1:kubectl describe看Events和退出状态找重启原因","Step2:kubectl logs --previous看上一次崩溃日志","至少说出3种常见原因及对应排查手段","探针问题先放宽再逐项调整","OOMKilled与Exit Code 137"]',
'HUMAN', 'APPROVED'),

(5920, 1551, 'MULTIPLE_CHOICE', 4,
'关于 Kubernetes 安全，以下说法正确的是？',
'["RBAC 配置不当会让 ServiceAccount 权限过大，生产环境应配置最小权限","Secret 的 base64 编码就是加密，能防止敏感信息泄露","NetworkPolicy 需要 CNI 支持，Calico 与 Cilium 支持，原生 Flannel 不支持","Secret 安全性依赖 etcd 加密、API Server TLS 和 RBAC 权限限制等共同措施"]',
'1,3,4',
'["ServiceAccount应按最小权限配置RBAC正确","base64只是编码不是加密，不能防止泄露","NetworkPolicy需要CNI支持，原生Flannel不支持正确","Secret安全依靠etcd加密、TLS和RBAC等共同措施正确"]',
'HUMAN', 'APPROVED');
