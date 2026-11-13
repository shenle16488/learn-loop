-- V28: 新增领域 81（Kubernetes 深度原理），补充入门层之外的高级主题
INSERT INTO knowledge_domain (id, name, tech_stack, sort_order) VALUES
(81, 'Kubernetes 深度原理与实践', 'java', 81);

INSERT INTO knowledge_point (id, domain_id, parent_id, name, difficulty, frequency, description) VALUES
(1541, 81, 0, 'Kubernetes Pod 调度原理', 5, 5, 'Scheduler 打分过滤、NodeSelector/Affinity、污点容忍、自定义调度器'),
(1542, 81, 0, 'Kubernetes 网络模型与 Ingress', 4, 5, 'Pod IP、Service ClusterIP、CNI 插件、Ingress Controller、Ingress-nginx 原理'),
(1543, 81, 0, 'Kubernetes HPA/VPA 弹性伸缩', 4, 5, 'Horizontal Pod Autoscaler、Metrics Server、自定义指标、HPA 与 KEDA'),
(1544, 81, 0, 'Kubernetes 探针：存活/就绪/启动', 4, 4, 'livenessProbe/readinessProbe/startupProbe 三种探针、HTTP/TCP/exec、失败后的处理'),
(1545, 81, 0, 'StatefulSet、DaemonSet 与 Job/CronJob', 4, 4, '有状态应用部署、每节点一个 Pod、批量任务调度'),
(1546, 81, 0, 'Helm：K8s 应用包管理', 3, 4, 'Chart/Template/Value、Helm 3 vs 2、私有仓库、Kustomize 对比'),
(1547, 81, 0, 'Kubernetes 故障排查 SOP', 5, 5, 'Pod CrashLoopBackOff、ImagePullBackOff、Pending、调度失败、日志排查'),
(1548, 81, 0, 'Kubernetes 资源限制与 QoS', 4, 4, 'requests/limits、QoS Class（Guaranteed/Burstable/BestEffort）、OOMKill、资源碎片'),
(1549, 81, 0, 'Kubernetes 集群架构与 API Server', 5, 4, 'Master 组件、etcd、kubelet、CRD/Operator 模式、声明式 vs 命令式'),
(1550, 81, 0, 'Kubernetes 存储卷与 PV/PVC', 4, 4, 'emptyDir/hostPath、PersistentVolume、StorageClass、动态供给、本地盘 vs 云盘'),
(1551, 81, 0, 'Kubernetes 安全：RBAC、Secrets、NetworkPolicy', 4, 4, 'ServiceAccount/ClusterRole/ClusterRoleBinding、Secret、网络策略防东西向流量');

INSERT INTO knowledge_card (knowledge_point_id, title, content, source_ref) VALUES
(1541, 'Kubernetes Pod 调度原理', '## 调度器是什么
Kubernetes 调度器（kube-scheduler）是集群的“大脑”——当 Pod 处于 Pending 状态时，调度器负责在所有 Node 中**选择最合适的一个**来运行这个 Pod。调度是**声明式 + 尽力而为**的：调度器只负责绑定（写 Pod 的 nodeName），真正把 Pod 拉起来的是目标 Node 上的 kubelet。

## 两阶段调度流程
### Phase 1：过滤（Filter）
遍历所有 Node，**排除不满足条件的节点**。核心过滤条件：
| 过滤项 | 说明 |
|---|---|
| 节点是否健康 | Ready 状态才可用 |
| 资源是否足够 | 剩余可分配 CPU/内存满足 Pod 的 requests |
| 端口冲突 | 主机端口不能重复 |
| 污点容忍 | Pod 必须声明 toleration 才能调度到 tainted 节点 |
| 节点选择器 | NodeSelector 或 NodeAffinity 过滤 |
| Pod 亲和/反亲和 | 确保同 Service 的 Pod 分散到不同 Node（反亲和）或集中（亲和） |

### Phase 2：打分（Scoring）
对剩下的候选 Node 打分，选最高分。核心打分策略：
| 打分项 | 权重 | 说明 |
|---|---|---|
| RequestedResourceToCapacityRatio | 可配置 | 平衡各 Node 资源利用率，避免部分 Node 过载 |
| LeastAllocated | 默认 | 优先选资源剩余多的 Node |
| NodeAffinity | 对应 | Node 与 Pod 都可定义亲和规则 |
| PodAffinity/AntiAffinity | 对应 | 亲和加分、反亲和影响候选节点 |
| TaintToleration | 默认 | 优先选择不需要额外容忍的节点 |

```yaml
# 示例：Pod 只调度到 gpu=true 的节点，且和同 Service Pod 分散
apiVersion: v1
kind: Pod
metadata:
  name: gpu-pod
spec:
  nodeSelector:
    gpu: "true"
  topologySpreadConstraints:
    - maxSkew: 1
      topologyKey: kubernetes.io/hostname
      whenUnsatisfiable: DoNotSchedule
      labelSelector:
        matchLabels:
          app: my-service
  tolerations:
    - key: "dedicated"
      operator: "Equal"
      value: "gpu-group"
      effect: "NoSchedule"
  containers:
    - name: app
      image: nvidia/cuda:12.0
      resources:
        limits:
          nvidia.com/gpu: 1
          memory: "16Gi"
```

## 污点（Taint）与容忍（Toleration）
- Taint：Node 打上标记“我只接受能容忍此污点的 Pod”。
- Toleration：Pod 声明“我能接受带有 xxx 污点的节点”。
- 默认**有 Taint 的节点，普通 Pod 不能调度上去**（除了明确声明了对应 Toleration 的）。
- NoSchedule 不调度新 Pod、PreferNoSchedule 弱建议、NoExecute 还会驱逐已运行的 Pod。

## 面试易错点
1. 调度器是 **kube-scheduler** 这个组件，不是 kubelet。调度器只选 Node，不启动容器——启动是 kubelet 的事。
2. Pod 亲和/反亲和是**声明式的**——你说清楚要求（比如“同 Service 的 Pod 分散到不同 Node”），调度器自动完成。
3. NodeSelector 只支持简单等值匹配；NodeAffinity 支持更复杂的 In、NotIn、Exists、Gt、Lt。
4. **资源调度看 requests 不看 limits**——调度时只看 requests，limits 是运行时限制。', 'Kubernetes 官方调度文档、阿里云 K8s 调度最佳实践、2026 K8s 面试指南'),

(1542, 'Kubernetes 网络模型与 Ingress', '## K8s 网络核心原则
- **每个 Pod 有独立 IP**（Pod IP），Pod 之间可以直接通信。
- **所有 Pod 默认可以直接通信**（默认无网络隔离）。
- **每个 Node 有独立 IP**（Node IP）。
- Service 是 Pod 的逻辑分组，并提供稳定 VIP（ClusterIP）。

## 四种网络场景
```
场景 1: Pod → Pod（同 Node）
  Pod IP_A → Pod IP_B，直接通过 ARP + bridge，Kube-Proxy 不参与

场景 2: Pod → Pod（跨 Node）
  Pod IP_A → Node_A CNI → VXLAN/路由 → Node_B CNI → Pod IP_B
  由 CNI 插件（Calico/Flannel/Cilium）跨 Node 转发

场景 3: Pod → Service（ClusterIP）
  Pod A 请求 Service VIP → kube-proxy 拦截 IPVS/iptables → 负载均衡到后端 Pod
  kube-proxy 有三种模式：userspace（慢、已废弃）、iptables（常用默认）、ipvs（高性能）

场景 4: 外部 → Pod（Service 暴露）
  NodePort：每个 Node 开 30000+ 端口转发到 Pod，简单但端口有限
  LoadBalancer：云厂商提供外部 LB（AWS NLB/阿里云 SLB），自动分配公网 IP
  Ingress：七层 HTTP/HTTPS 路由，一个公网 IP 转发多个 Service
```

## CNI 插件选型
| 插件 | 网络模式 | 优点 | 缺点 | 适用 |
|---|---|---|---|---|
| **Calico** | BGP 路由 | 高性能、原生三层、支持 NetworkPolicy | 运维稍复杂 | 生产首选、需要 NetworkPolicy |
| **Flannel** | VXLAN 封装 | 简单、默认、零配置 | 性能一般、原生 NetworkPolicy 能力有限 | 测试环境、简单场景 |
| **Cilium** | eBPF | 高性能、七层可见性、服务网格原生 | 依赖较新的 Linux 内核 | 大规模集群、服务网格、安全 |

## Ingress 原理
Ingress Controller（ingress-nginx、Traefik、Kong）监听 Ingress 对象，动态更新自己的路由规则。
```
                         ┌─────────────────────────┐
外部 HTTPS 请求 ────────→  │   Ingress Controller    │
                         │   (ingress-nginx)       │
                         └────────────┬────────────┘
                                      │ 根据 Host + Path 路由
                ┌─────────────────────┼─────────────────────┐
                ▼                     ▼                     ▼
           Service A              Service B              Service C
        (api.devops.cn)           (static.cn)           (api.cn/v2)
```

### Ingress 示例
```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: multi-app-ingress
  annotations:
    nginx.ingress.kubernetes.io/ssl-redirect: "true"
    nginx.ingress.kubernetes.io/rewrite-target: /$1
spec:
  tls:
    - hosts:
        - myapp.com
      secretName: myapp-tls-secret
  rules:
    - host: myapp.com
      http:
        paths:
          - path: /api/(.*)
            pathType: ImplementationSpecific
            backend:
              service:
                name: api-service
                port:
                  number: 8080
          - path: /admin
            pathType: Prefix
            backend:
              service:
                name: admin-service
                port:
                  number: 9090
```

## 面试易错点
1. **K8s 默认所有 Pod 互通**——没有网络隔离。如果需要隔离不同业务，要用 NetworkPolicy（CNI 要支持）。
2. **Service ClusterIP 只在集群内部可访问**——外部访问要 NodePort/LoadBalancer/Ingress 等方式。
3. 标准 Ingress **主要支持 HTTP/HTTPS**——TCP/UDP 服务通常用 NodePort 或 LoadBalancer，或使用控制器专用扩展。
4. kube-proxy 的 **ipvs 模式在大规模规则下通常优于 iptables**——iptables 规则多了性能会下降，生产大集群可优先考虑 ipvs。', 'Kubernetes 官方网络文档、Calico/Flannel CNI 对比、ingress-nginx GitHub'),

(1543, 'Kubernetes HPA：弹性伸缩的核心', '## HPA 是什么
Horizontal Pod Autoscaler（HPA）根据**指标自动增减 Pod 副本数**——流量上升时自动扩容、流量下降时自动缩容。可通过 `kubectl autoscale` 或 YAML 配置。

## 工作流程
```
Metrics Server（周期性采集指标）
     ↓
HPA Controller（默认每 15s 评估一次）
     ├─ 计算：目标副本数 = ceil(当前副本数 × 当前指标值 / 目标指标值)
     ├─ 将目标副本数限制在 minReplicas 与 maxReplicas 之间
     ├─ 目标 > 当前 → 扩容
     ├─ 目标 < 当前 → 缩容
     └─ 更新 Deployment 的 replicas 字段，由 Deployment Controller 调和
```

## 内置指标 vs 自定义指标
| 类型 | 指标来源 | 配置 | 示例 |
|---|---|---|---|
| **内置 CPU/内存** | Metrics Server | 最简单 | `averageUtilization: 70` |
| **自定义指标** | Prometheus Adapter 或 KEDA | 配置 Prometheus 查询表达式 | HTTP QPS、Kafka Lag、Redis Key 数量 |

### CPU 自动扩缩容示例
```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: api-hpa
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: api-service
  minReplicas: 2
  maxReplicas: 20
  metrics:
    - type: Resource
      resource:
        name: cpu
        target:
          type: Utilization
          averageUtilization: 70
    - type: Resource
      resource:
        name: memory
        target:
          type: Utilization
          averageUtilization: 80
  behavior:
    scaleUp:
      stabilizationWindowSeconds: 60    # 扩容观察窗口 1 分钟
      policies:
        - type: Pods
          value: 2
          periodSeconds: 30
    scaleDown:
      stabilizationWindowSeconds: 300   # 缩容需稳定 5 分钟后再执行
```

### 自定义指标示例（HTTP QPS）
```yaml
# 需要 Prometheus Adapter 配置对应 metric
metrics:
  - type: Object
    object:
      describedObject:
        apiVersion: networking.k8s.io/v1
        kind: Ingress
        name: api-ingress
      metric:
        name: http_requests_per_second
      target:
        type: AverageValue
        averageValue: "100"   # 每个 Pod 平均 QPS 超过 100 就扩
```

## VPA（Vertical Pod Autoscaler）
HPA 扩副本数（水平），VPA 调整 CPU/内存 requests/limits（垂直）。**VPA 与基于相同 CPU/内存指标的 HPA 不应同时用于一个 Deployment**——两者会互相干扰。VPA 更适合：
- 资源使用波动大、单纯水平扩容解决不了的问题。
- 成本优化（自动把 requests 调整到实际需要的水平）。

## KEDA（Kubernetes Event-driven Autoscaling）
KEDA 是 CNCF 开源项目，扩展 HPA 支持**事件驱动**的扩缩——比如 Kafka Lag 积压时自动扩容消费者。比手工配置自定义指标更直接，并支持缩到零。

## 面试易错点
1. HPA 的 CPU/内存指标**依赖 Metrics Server**——没有 Metrics Server，资源指标 HPA 不会触发；`kubectl top nodes` 报错也可能是同样原因。
2. HPA 有**稳定窗口与扩缩容策略**——默认缩容稳定窗口为 5 分钟，可通过 behavior.stabilizationWindowSeconds 调整。
3. HPA **只改 replicas**，不管副本里的资源——改资源用 VPA，但不要让 HPA 和 VPA 同时控制同一 CPU/内存指标。
4. **自定义指标需要额外组件**——内置资源指标主要是 CPU/内存，QPS/Kafka Lag 等要用 Prometheus Adapter 或 KEDA。', 'Kubernetes HPA 官方文档、Prometheus Adapter 文档、KEDA GitHub'),

(1544, 'Kubernetes 探针：三种探针决定 Pod 命运', '## 三种探针一览
| 探针 | 作用 | 失败后果 |
|---|---|---|
| **startupProbe** | 等待应用启动（给慢启动应用充足时间） | 重启容器 |
| **livenessProbe** | 判断应用是否还活着（死锁、僵死等） | **重启容器**（最狠） |
| **readinessProbe** | 判断应用是否准备好接收流量（依赖就绪、配置加载） | **从 Service 摘流量**（实例还活着但不接流量） |

## 三种检查方式
| 方式 | 说明 | 示例 |
|---|---|---|
| **httpGet** | 发起 HTTP 请求，2xx/3xx 成功 | GET /actuator/health |
| **tcpSocket** | TCP 端口能否连接 | 检查 DB 端口是否就绪 |
| **exec** | 执行命令，退出码 0 成功 | `ls /tmp/ready` |

## 配置示例
```yaml
apiVersion: v1
kind: Pod
spec:
  containers:
    - name: app
      image: myapp:latest
      ports:
        - containerPort: 8080
      # 启动探针：最多给应用 60 秒启动时间，期间其他探针不检查
      startupProbe:
        httpGet:
          path: /actuator/health/liveness
          port: 8080
        failureThreshold: 30      # 最多次数
        periodSeconds: 2          # 间隔
      # 存活探针：判断应用是否死锁，失败重启
      livenessProbe:
        httpGet:
          path: /actuator/health/liveness
          port: 8080
        periodSeconds: 10
        failureThreshold: 3
      # 就绪探针：判断应用是否准备好接流量，失败摘流量不重启
      readinessProbe:
        httpGet:
          path: /actuator/health/readiness
          port: 8080
        initialDelaySeconds: 30
        periodSeconds: 5
        failureThreshold: 3
```

## 探针失败的后果对比
```
livenessProbe 失败 → kubelet 重启容器 → 容器重启计数 + 1 → 多次重启形成 CrashLoopBackOff
readinessProbe 失败 → Endpoint 控制器从 Service endpoints 移除这个 Pod → 流量不再进来，容器继续运行
startupProbe 失败 → 达到失败阈值后重启容器；成功前会抑制 liveness 和 readiness 检查
```

## Spring Boot Actuator + K8s 探针集成
Spring Boot Actuator 原生支持 K8s 健康检查端点：
```yaml
# application.yml
management:
  endpoints:
    web:
      exposure:
        include: health
  endpoint:
    health:
      probes:
        enabled: true    # 自动暴露 /health/liveness 和 /health/readiness
  health:
    livenessstate:
      enabled: true
    readinessstate:
      enabled: true
```

## 面试易错点
1. **liveness 与 readiness 要区分清楚**——liveness 看“活不活”（死了就重启），readiness 看“准备好没”（没准备好就摘流量）。很多 Pod CrashLoopBackOff 是因为 livenessProbe 配得太激进。
2. **startupProbe 在 K8s 1.18 引入**——专门解决慢启动应用（Java 冷启动 30s+）。startupProbe 成功前 liveness 不检查，不用单纯调大 initialDelaySeconds。
3. startupProbe 从容器启动时立即开始；配置它之后，应合理设置 periodSeconds × failureThreshold 作为启动时间上限。
4. readinessProbe 失败只摘流量，**不重启容器**——适合“应用活着但依赖还没就绪（比如等 DB 连好）”的场景。', 'Kubernetes 官方探针文档、Spring Boot Actuator K8s 集成、阿里云 K8s 健康检查'),

(1545, 'StatefulSet、DaemonSet、Job/CronJob', '## StatefulSet：有状态应用部署
StatefulSet 为每个 Pod 分配**稳定的网络标识**和**稳定的存储**：
- **稳定序号**：Pod 名始终是 web-0、web-1、web-2（不像 Deployment 是随机 hash）。
- **稳定 DNS**：每个 Pod 自动有 DNS 记录 `web-0.headless-svc.myapp.svc.cluster.local`。
- **稳定存储**：每个 Pod 绑定独立 PVC，Pod 删了重建数据还在。
- **有序部署/终止**：默认扩容从 0 到 N 逐个创建；缩容从 N 到 0 逐个终止。

### 典型场景
MySQL 主从、Redis 哨兵、Kafka、ZooKeeper、Elasticsearch 集群、分布式数据库节点。

### 示例：Redis Sentinel
```yaml
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: redis-sentinel
spec:
  serviceName: redis-sentinel    # Headless Service 名字
  replicas: 3
  selector:
    matchLabels:
      app: redis-sentinel
  template:
    metadata:
      labels:
        app: redis-sentinel
    spec:
      containers:
        - name: redis
          image: redis:7-sentinel
          ports:
            - containerPort: 26379
          volumeMounts:
            - name: data
              mountPath: /data
  volumeClaimTemplates:            # 每个 Pod 独立 PVC
    - metadata:
        name: data
      spec:
        accessModes: ["ReadWriteOnce"]
        storageClassName: fast-ssd
        resources:
          requests:
            storage: "10Gi"
```

## DaemonSet：每节点一个 Pod
DaemonSet 确保**每个 Node（或匹配标签的 Node）上运行且仅运行一个 Pod**。新 Node 加入集群时自动创建、Node 移除时自动删除。

### 典型场景
- 日志采集（Fluentd/Fluent Bit）——每节点部署一个收集日志。
- 监控 agent（Prometheus Node Exporter、Grafana Agent）。
- 存储插件（GlusterFS、Ceph）。
- CNI 插件（Calico、Flannel 的节点 Pod 也是 DaemonSet）。
- 安全 agent（Falco 等）。

### 示例：Fluent Bit 日志采集
```yaml
apiVersion: apps/v1
kind: DaemonSet
metadata:
  name: fluent-bit
spec:
  selector:
    matchLabels:
      app: fluent-bit
  template:
    metadata:
      labels:
        app: fluent-bit
    spec:
      nodeSelector:
        kubernetes.io/os: linux
      containers:
        - name: fluent-bit
          image: fluent/fluent-bit:3.1
          volumeMounts:
            - name: var-log
              mountPath: /var/log
            - name: docker-log
              mountPath: /var/lib/docker/containers
      volumes:
        - name: var-log
          hostPath:
            path: /var/log
        - name: docker-log
          hostPath:
            path: /var/lib/docker/containers
```

## Job / CronJob：批量任务
### Job：一次性任务
```yaml
apiVersion: batch/v1
kind: Job
metadata:
  name: data-cleanup-job
spec:
  completions: 1        # 成功完成的 Pod 数，通常 1
  parallelism: 1        # 并行跑的 Pod 数
  template:
    spec:
      restartPolicy: Never   # 不能是 Always！Job 场景用 Never 或 OnFailure
      containers:
        - name: cleanup
          image: myapp:latest
          command: ["java", "-jar", "cleanup.jar", "--days=30"]
```

### CronJob：定时任务
```yaml
apiVersion: batch/v1
kind: CronJob
metadata:
  name: daily-backup
spec:
  schedule: "0 2 * * *"         # 每天凌晨 2 点（标准 cron 语法）
  concurrencyPolicy: Forbid     # 上一个没跑完就不启动新的（Forbid/Allow/Replace）
  successfulJobsHistoryLimit: 3 # 保留成功记录数
  failedJobsHistoryLimit: 1     # 保留失败记录数
  jobTemplate:
    spec:
      template:
        spec:
          restartPolicy: OnFailure
          containers:
            - name: backup
              image: postgres:16
              command: ["sh", "-c", "pg_dump -h pg-svc -U user db > /backup/db.sql"]
```

## 面试易错点
1. **StatefulSet 的稳定 DNS 依赖 Headless Service**——serviceName 字段要对应一个 ClusterIP=None 的 Service，否则 Pod 没有对应的稳定 DNS。
2. DaemonSet 默认不会调度到带 NoSchedule 污点的控制平面节点，除非 DaemonSet Pod 配置相应 Toleration。
3. Job 的 **restartPolicy 不能是 Always**——Job 跑完就应该结束。用 Never 或 OnFailure。
4. CronJob 的**并发策略**：Forbid 防止并发、Allow 允许重叠、Replace 用新的替换没跑完的任务。', 'Kubernetes 官方工作负载文档、CNCF DaemonSet 最佳实践、阿里云 K8s StatefulSet 实战'),

(1546, 'Helm：K8s 的 apt-get', '## 定位
Helm 是 K8s 应用**包管理工具**——把一组 K8s 资源打成 Chart（类似 deb/rpm 包），一键部署、升级、卸载。解决了“一个应用要写 10 个 YAML 文件还得手改参数”的痛点。Helm 3 架构简化（去掉 Tiller），现在全在客户端执行。

## 核心概念
| 概念 | 说明 | 类比 |
|---|---|---|
| **Chart** | 应用包（模板 + 默认值） | deb 包 |
| **Values** | 配置值（可以覆盖默认值） | 环境变量 |
| **Release** | 一份 Chart + 一份 Values 的部署实例 | 安装实例 |
| **Repository** | Chart 仓库（Artifact Hub 或私有） | apt-get 源 |

## Chart 目录结构
```
my-chart/
├── Chart.yaml                # Chart 元信息（名称、版本）
├── values.yaml               # 默认值
├── values-prod.yaml          # 生产环境值（可选）
├── templates/
│   ├── deployment.yaml       # 模板文件
│   ├── service.yaml
│   ├── ingress.yaml
│   ├── configmap.yaml
│   └── _helpers.tpl          # 模板辅助函数
└── charts/                   # 依赖的子 Chart（可选）
```

## 模板语法
```yaml
# values.yaml
app:
  name: myapp
  replicas: 2
  image:
    repository: registry.cn-aliyuncs.com/myorg/myapp
    tag: "1.2.0"
  service:
    type: ClusterIP
    port: 8080

# templates/deployment.yaml（用 {{ }} 引用 values）
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ .Values.app.name }}
spec:
  replicas: {{ .Values.app.replicas }}
  selector:
    matchLabels:
      app: {{ .Values.app.name }}
  template:
    metadata:
      labels:
        app: {{ .Values.app.name }}
    spec:
      containers:
        - name: app
          image: "{{ .Values.app.image.repository }}:{{ .Values.app.image.tag }}"
          ports:
            - containerPort: {{ .Values.app.service.port }}
```

## 常用命令
```bash
# 安装/升级
helm install my-release ./my-chart -f values-prod.yaml
helm upgrade my-release ./my-chart -f values-prod.yaml

# 回滚
helm rollback my-release 2

# 查看
helm list
helm status my-release
helm get values my-release

# 卸载
helm uninstall my-release
```

## Helm vs Kustomize
| 维度 | Helm | Kustomize |
|---|---|---|
| 本质 | 模板引擎 + 包管理 | Patch 覆盖，无模板 |
| 学习曲线 | 要学 Go Template 语法 | YAML Patch，较低 |
| 包管理 | 是（仓库、依赖） | 否，只管覆盖 |
| 复杂场景 | 强 | 中 |
| 环境差异 | values-prod.yaml | kustomization.yaml + patch |
| GitOps 友好 | 可用 helm template 渲染后提交 | 直接用，Flux/ArgoCD 原生支持 |

## 选型建议
- **复杂多服务、多环境、需要包管理** → Helm。
- **单应用、少环境、GitOps 原生 K8s YAML** → Kustomize。
- 很多团队**两者结合**：Helm Chart + Kustomize 做环境差异化 Patch。

## 面试易错点
1. Helm 3 **没有 Tiller 组件**了（Helm 2 有，已废弃）。现在 Helm 全在客户端执行，Release 信息默认存储在 K8s Secret 中。
2. Chart 模板里引用 Values 用 `.Values.xxx.yyy`（点分隔），**开头有个点**别漏。
3. Helm 升级会根据本次渲染结果管理 Release 资源——从模板中删除的资源通常也会被移除，要注意数据和存量资源影响。
4. Helm 与 Kustomize **可以一起用**——Helm 渲染后交给 Kustomize 做 patch，GitOps 工具通常支持这种组合。', 'Helm 官方文档（helm.sh）、Kustomize GitHub、CNCF Helm/Kustomize 对比'),

(1547, 'Kubernetes 故障排查 SOP', '## 排查思路：由外到内
```
问题属于哪个层面？
  ├─ Pod 层面（起不来、CrashLoopBackOff、Pending）
  ├─ Service 层面（流量打不进去）
  ├─ Node 层面（Pod 调度不上、节点 NotReady）
  ├─ 集群层面（API Server 挂了、etcd 满了）
  └─ 应用层面（探针失败、OOM、死锁）
```

## 五大经典故障 SOP

### 1. CrashLoopBackOff
**症状**：Pod 不断重启，`kubectl describe pod` 看到 `Restart Count > 0`。

**排查 SOP**：
```bash
# Step 1: 看事件和重启原因
kubectl describe pod <pod-name>     # 看 Events 部分，找 Back-off restarting 之前的事件

# Step 2: 看日志
kubectl logs <pod-name>             # 当前日志
kubectl logs <pod-name> --previous  # 上一次崩溃的日志（关键！）

# Step 3: 常见原因
# - 应用启动异常（配置错、DB 连不上）→ 看日志堆栈
# - LivenessProbe 太激进 → 核对启动时间和探针配置
# - OOMKill → 看 describe 里有没有 OOMKilled
# - 启动探针时间上限太短 → 给应用更多启动时间
```

### 2. ImagePullBackOff
**症状**：Pod 卡在 `ImagePullBackOff` 或 `ErrImagePull` 状态。

**排查 SOP**：
```bash
# Step 1: 看错误信息
kubectl describe pod <pod-name>
# Events: Failed to pull image "myapp:latest": rpc error: code = NotFound

# Step 2: 根因
# - 镜像或 Tag 拼写错 → 修正 YAML 重新 apply
# - 私有仓库没配 Secret → kubectl create secret docker-registry
# - 网络不通 → 检查节点能否 pull：docker pull myapp:latest
# - 镜像不存在 → docker build + docker push 后再部署
```

### 3. Pod Pending（调度不上）
**症状**：Pod 卡在 `Pending` 状态，`kubectl describe pod` 的 Events 显示调度失败。

**排查 SOP**：
```bash
# Step 1: 看调度器反馈
kubectl describe pod <pod-name>
# Events: 0/10 nodes are available: 5 Insufficient memory, 3 node affinity mismatch...

# Step 2: 常见原因
# - 资源不够 → 加 Node 或调低 Pod requests
# - Taint/Toleration 不匹配 → 加 toleration 或去 taint
# - NodeSelector/Affinity 没匹配 → 检查标签
# - PVC 没绑定 → kubectl get pvc

# Step 3: 排查节点资源
kubectl describe nodes           # 看各 Node Allocatable / Allocated
kubectl top nodes                # 实时 CPU/内存使用量
```

### 4. Service 流量打不进去
**症状**：`curl service-name:port` 连接超时或拒绝，但 Pod 内 `curl localhost` 正常。

**排查 SOP**：
```bash
# Step 1: Service 后端有没有 Endpoints
kubectl get endpoints <service-name>     # 空的就是后端 Pod 没匹配 Service 选择器或未就绪

# Step 2: Pod readinessProbe 是不是失败了（被摘了流量）
kubectl get pod <pod-name> -o wide      # READY 为 0/1 就是探针没通过

# Step 3: 网络问题
# - 在 Pod 内部 curl localhost:port → 应用本身问题
# - 在同 Node 的另一 Pod curl podIP:port → CNI/Service 问题
# - 跨 Node curl podIP:port → CNI VXLAN/路由问题
# - Service ClusterIP 不通 → 检查 endpoints 与 kube-proxy
```

### 5. OOMKill
**症状**：Pod 被杀死，kubectl describe 看到 `Reason: OOMKilled`，Exit Code 137（128+9，SIGKILL）。

**排查 SOP**：
```bash
# Step 1: 确认 OOM
kubectl describe pod <pod-name>
# State: Terminated, Reason: OOMKilled, Exit Code: 137

# Step 2: 看资源限制
kubectl get pod <pod-name> -o jsonpath=''{.spec.containers[0].resources.limits}''
# 如果没设 limits 或 limits 太小 → 结合监控调整

# Step 3: 看节点资源水位
kubectl top nodes                # 是不是整个节点都快满了

# Step 4: 应用层面排查（可能有内存泄漏）
kubectl exec -it <pod-name> -- jmap -dump:format=b,file=/tmp/heap.hprof <pid>
# 或用 Arthas/Prometheus + JVM Exporter 看 JVM 堆使用
```

## 通用排查命令清单
```bash
kubectl get pods -A -o wide          # 总览所有 Pod 状态
kubectl describe pod <name>          # 看事件（最有用的单条命令）
kubectl logs <name> --previous       # 上一次崩溃的日志
kubectl exec -it <name> -- sh        # 进入 Pod 调试
kubectl port-forward svc/<name> 8080:8080   # 本地调试 Service
kubectl get events --sort-by=.lastTimestamp # 最近事件历史
```

## 面试易错点
1. **kubectl describe 的 Events 部分是排查的起点**——很多问题看 Events 就知道方向。
2. `kubectl logs --previous` 是 CrashLoopBackOff 的救命稻草——上一次崩溃的日志最有用，不然只看当前可能是空的。
3. Exit Code 137 常见于 SIGKILL/OOMKill；Exit Code 143 = SIGTERM（正常终止）；Exit Code 2 常为命令行参数错；Exit Code 1 为通用应用错误，仍需结合日志判断。
4. 在 Pod 内执行 `ls /` 是好命令——看容器文件系统、ConfigMap 挂载是否正常。', 'Kubernetes 官方排障文档、阿里云 K8s 故障排查手册、CNCF K8s Troubleshooting Guide'),

(1548, 'Kubernetes 资源限制与 QoS', '## requests vs limits
| 字段 | 含义 | 调度时 | 运行时 |
|---|---|---|---|
| **requests** | 申请并用于调度保障的资源量 | **调度器根据 requests** 决定 Pod 放哪个 Node | 作为资源保障与 QoS 计算依据 |
| **limits** | 允许使用的最高资源量 | 不影响调度 | 超过就被节流（CPU）或杀死（内存） |

### 关键区别
```yaml
resources:
  requests:
    cpu: "500m"        # 调度时必须保证 Node 可分配 CPU >= 500m
    memory: "512Mi"    # 调度时必须保证 Node 可分配内存 >= 512Mi
  limits:
    cpu: "1"           # 运行时最多用 1 core，超过会节流
    memory: "2Gi"      # 运行时最多用 2Gi，超过可能 OOMKill
```

## QoS Class（服务质量等级）
K8s 根据 requests 与 limits 的设置自动给每个 Pod 分配 QoS 等级，影响**节点资源压力时的驱逐优先级**。
| QoS | 条件 | 优先级 | 节点压力下的驱逐顺序 |
|---|---|---|---|
| **Guaranteed** | 所有容器的 CPU/内存 requests == limits，且都设置了 | 最高 | 通常最后考虑 |
| **Burstable** | 设置了 requests 但至少一项不等于 limits | 中间 | 根据资源使用量与 requests 综合排序 |
| **BestEffort** | 完全没设置 requests 和 limits | 最低 | 通常最先考虑 |

```yaml
# Guaranteed（最高级，所有容器都 request=limit）
resources:
  requests: { cpu: "1", memory: "1Gi" }
  limits:   { cpu: "1", memory: "1Gi" }

# Burstable（设置了但不等）
resources:
  requests: { cpu: "500m", memory: "512Mi" }
  limits:   { cpu: "2",    memory: "2Gi" }

# BestEffort（完全没设）
# 没有 resources 字段
```

## 节点资源耗尽时 K8s 怎么杀
当节点内存等资源不足时，kubelet 会根据**资源使用量是否超过 requests、Pod 优先级及 QoS 等因素**排序并驱逐 Pod：
1. 优先处理 BestEffort 及资源使用明显超过 requests 的 Burstable Pod。
2. 对 Burstable，通常使用超出 requests 越多的 Pod 越容易被选中。
3. Guaranteed Pod 通常最后考虑，但并非永远不会被杀。

## OOMKill 排查
- Exit Code **137**（128+9）：表示 SIGKILL，可能由容器内存超限、节点压力或人工强杀导致。
- 节点 OOMKill 不是只看 limits——还要结合 **QoS、Pod 优先级和资源使用相对 requests 的情况**。
- Guaranteed Pod 内存超过 limits **也会被杀**——Guaranteed 只是 QoS 分类，不是免死金牌。

## 资源碎片问题
Node 上有很多小 Pod，剩余 CPU/内存总量够但无法满足新 Pod 的 requests，仍会导致 Pod Pending（Insufficient CPU/Memory）。合理的 **binpacking 调度策略**和**资源预留**可以缓解。

## 面试易错点
1. **调度只看 requests 不看 limits**——Node 的 allocatable 减去所有 Pod 的 requests 才是可调度余量，limits 不影响调度。
2. Guaranteed Pod 不是不会 OOMKill——超过容器内存 limits 一样会被杀。
3. BestEffort Pod 在节点压力下通常**最先被驱逐**——不要把重要服务设成 BestEffort（完全不配资源）。
4. CPU 超 limits 通常被节流（可压缩资源）；内存超过 limits 可能 OOMKill（不可压缩资源）。', 'Kubernetes 官方 QoS 文档、阿里云 K8s 资源管理最佳实践'),

(1549, 'Kubernetes 集群架构与 API Server', '## 控制平面（Master 组件）
| 组件 | 作用 | 进程名 |
|---|---|---|
| **kube-apiserver** | 集群网关，所有操作都走它，唯一直接读写 etcd 的组件 | kube-apiserver |
| **kube-controller-manager** | 控制器循环（Deployment/StatefulSet/Node Controller 等） | kube-controller-manager |
| **kube-scheduler** | Pod 调度（选择 Node） | kube-scheduler |
| **etcd** | 集群状态存储（所有 API 对象持久化） | etcd |
| **kubelet** | Worker 上管理 Pod 生命周期 | kubelet |
| **kube-proxy** | Service 网络规则 | kube-proxy |
| **CoreDNS** | 集群 DNS | CoreDNS (Corefile) |

## Controller 模式
K8s 的大量自动化行为都是 **Controller**（控制循环）的实现——不断比对“期望状态”和“实际状态”，有差异就纠正。
```
for {
  actualState = readFromAPI()       # 从 API Server 读实际状态
  desiredState = readDesired()      # 读用户声明的期望状态
  if actualState != desiredState {
      reconcile(actualState, desiredState)   # 纠正差异
  }
}
```
- Deployment Controller：检查 Pod 副本数，不够就创建，多了就删。
- Node Controller：检查 Node 健康，对长期 NotReady 节点上的 Pod 做相应处理。
- GC Controller：清理孤儿资源（例如不再被引用的对象）。

## CRD + Operator：扩展 K8s
K8s 默认资源（Pod/Service/Deployment）不够用时，可以自定义：
1. **CRD（Custom Resource Definition）**：声明新的资源类型（如 RedisCluster）。
2. **Operator**：Controller + 自定义资源，实现完整的业务自动化。
   - 创建 CR（Custom Resource）→ Operator 检测到 → 创建底层 K8s 资源 + 配置应用 + 监控状态。
   - 把复杂的运维知识编码进 Operator，用户只需声明 YAML。

### Operator 示例：Redis Operator
```yaml
# 用户只需这个简单的 YAML
apiVersion: redis.example.com/v1
kind: RedisCluster
metadata:
  name: my-redis
spec:
  size: 3
  storage: 10Gi
  version: "7.2"
# Operator 自动创建：StatefulSet + Service + ConfigMap + PVC + 配置 sentinel
```

## 声明式 vs 命令式
| 模式 | 说明 | 示例 |
|---|---|---|
| **声明式（K8s 核心）** | 告诉 K8s“我要什么”，K8s 自己管怎么实现 | `kubectl apply -f deployment.yaml` |
| **命令式** | 告诉 K8s“做什么” | `kubectl run myapp --image=nginx` |
| **命令式配置修改** | 用命令直接修改对象字段 | `kubectl scale deployment myapp --replicas=5` |

## API Server 的重要性
所有 kubectl 命令最终都打到 API Server。
```
kubectl apply -f nginx.yaml
  → HTTP POST /apis/apps/v1/namespaces/default/deployments
  → API Server 认证、鉴权、准入校验 → 持久化到 etcd → 返回 201
  → Deployment Controller 发现新 Deployment → 创建 ReplicaSet/Pod
  → Scheduler 调度 Pod → Kubelet 启动容器
```
**API Server 是集群的“心脏”**——它不可用会严重影响集群管理和状态变更。

## 面试易错点
1. **所有管理操作都经过 API Server**——包括 kubelet 上报 Node 状态。etcd 通常只有 API Server 直接读写，其他组件通过 API Server 访问状态。
2. Controller 模式是 K8s 的设计哲学——理解了 Controller 模式就理解了 K8s 的大量自动化行为。
3. CRD 只定义**资源类型和 schema**，**不实现任何逻辑**——逻辑在 Operator（Controller）里。
4. K8s 是**声明式 API**——控制器持续让实际状态趋近期望状态，具体调和过程由相应控制器完成。', 'Kubernetes 官方架构文档、Operator SDK GitHub、CNCF Operator 白皮书'),

(1550, 'Kubernetes 存储卷：从 emptyDir 到云盘', '## 四种基础 Volume
| 类型 | 生命周期 | 用途 | 示例 |
|---|---|---|---|
| **emptyDir** | Pod 存在期间 | 临时数据、容器间共享 | 缓存、日志、进程 IPC |
| **hostPath** | Node 上持久存在 | 访问宿主机文件 | 日志收集（var/log）、容器运行时 socket |
| **configMap** | 挂载配置 | 应用配置文件 | Nginx conf、application.yml |
| **secret** | 挂载机密 | 密钥、密码、证书 | TLS 证书、DB 密码 |

## PV/PVC：持久化存储抽象
```
PersistentVolume (PV)
  ↑（存储提供者创建或由 StorageClass 动态供给）
PersistentVolumeClaim (PVC)
  ↑（Pod 声明需要存储）
Pod
```

### 存储类（StorageClass）与动态供给
```yaml
# 管理员定义 StorageClass（用于自动创建 PV）
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: alicloud-disk-ssd
provisioner: diskplugin.csi.alibabacloud.com
parameters:
  type: cloud_ssd
  region: cn-hangzhou
---
# 用户声明 PVC（由 StorageClass 动态创建并绑定 PV）
kind: PersistentVolumeClaim
apiVersion: v1
metadata:
  name: data-pvc
spec:
  storageClassName: alicloud-disk-ssd
  accessModes: ["ReadWriteOnce"]
  resources:
    requests:
      storage: "50Gi"
---
# Pod 使用 PVC
containers:
  - name: db
    volumeMounts:
      - name: data
        mountPath: /var/lib/mysql
volumes:
  - name: data
    persistentVolumeClaim:
      claimName: data-pvc
```

## 三种访问模式
| 模式 | 允许的挂载方式 | 说明 | 适用 |
|---|---|---|---|
| RWO (ReadWriteOnce) | 单个节点读写挂载 | 最常见，卷可被同节点多个 Pod 使用 | MySQL、单机应用 |
| ROX (ReadOnlyMany) | 多节点只读挂载 | 多 Pod 共享只读数据 | 共享配置、只读副本 |
| RWX (ReadWriteMany) | 多节点读写挂载 | 多 Pod 共享写入 | 分布式文件系统（NFS/GlusterFS/CephFS） |

**注意**：云盘（阿里云磁盘、AWS EBS）通常只支持 RWO，要跨节点 RWX 需要 CephFS/NFS 等共享存储，具体还取决于存储插件能力。

## 本地存储 vs 云存储
| 类型 | 优点 | 缺点 | 适用 |
|---|---|---|---|
| 本地磁盘（hostPath/local PV） | 高性能、低成本 | Pod 绑定 Node，Node 故障可能影响数据可用性 | 高性能计算、临时数据 |
| 云盘（阿里云 Disk/AWS EBS） | 数据持久、可扩容 | 通常只能单节点读写挂载 | 单机数据库、持久数据 |
| 分布式文件（CephFS/NFS） | RWX、多 Pod 共享 | 性能和运维成本因实现而异 | 多 Pod 共享配置、上传文件 |

## 面试易错点
1. **emptyDir 不只是空文件夹**——Pod 内容器可共享同一个 emptyDir，适合临时交换数据。Pod 删除后，emptyDir 数据也会删除。
2. PVC 删除后，**PV 的数据是否保留取决于 reclaimPolicy**（Retain 保留、Delete 删除；Recycle 已废弃）。生产上有数据保留需求时使用 Retain。
3. RWX 通常需要支持多节点共享的存储系统——普通云盘不支持跨节点 RWX，面试别答错。
4. CSI（Container Storage Interface）是统一存储插件接口——阿里云 Disk/AWS EBS/Ceph 都可通过 CSI 接入 K8s。', 'Kubernetes 官方存储文档、阿里云 CSI 插件、CNCF 存储白皮书'),

(1551, 'Kubernetes 安全：RBAC、Secrets、NetworkPolicy', '## RBAC：基于角色的访问控制
### 五个核心对象
| 对象 | 类型 | 作用 |
|---|---|---|
| **ServiceAccount** | Namespace 级 | Pod 的身份（进程跑在哪个 ServiceAccount 下） |
| **Role** | Namespace 级 | 这个 Namespace 内的权限规则 |
| **ClusterRole** | 集群级 | 跨 Namespace 或集群级资源的权限规则 |
| **RoleBinding** | Namespace 级 | 把 Role 或 ClusterRole 绑定到 Subject（User/Group/SA） |
| **ClusterRoleBinding** | 集群级 | 把 ClusterRole 绑定到 Subject |

### 示例：给 Jenkins SA 只读权限
```yaml
# 1. ServiceAccount（在 default namespace）
apiVersion: v1
kind: ServiceAccount
metadata:
  name: jenkins-sa
  namespace: default
---
# 2. Role（只读权限，default namespace 内）
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: pod-reader
  namespace: default
rules:
  - apiGroups: [""]     # 空字符串表示 core API 组
    resources: ["pods", "pods/log"]
    verbs: ["get", "list", "watch"]
---
# 3. RoleBinding（绑定 SA 与 Role）
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: read-pods
  namespace: default
subjects:
  - kind: ServiceAccount
    name: jenkins-sa
    namespace: default
roleRef:
  kind: Role
  name: pod-reader
  apiGroup: rbac.authorization.k8s.io
```

## Secret：存储敏感信息
### 三种类型
| 类型 | 用途 | 示例 |
|---|---|---|
| Opaque（默认） | 通用敏感数据 | DB 密码、API Token |
| kubernetes.io/dockerconfigjson | 私有仓库凭据 | registry.cn-aliyuncs.com |
| kubernetes.io/tls | TLS 证书 | Ingress HTTPS |

### 示例
```yaml
apiVersion: v1
kind: Secret
metadata:
  name: db-secret
type: Opaque
stringData:              # 明文写入，API Server 转为 base64 存储
  username: root
  password: "SuperSecret123"
# 也可以用 data 写 base64 后的值
# data:
#   username: cm9vdA==
#   password: U3VwZXJTZWNyZXQxMjM=
```

**注意**：Secret 默认 base64 编码**不是加密**——只是编码，安全性依赖 API Server 的 TLS、etcd 静态加密和 RBAC。生产要启用 etcd 加密，并严格限制 Secret 访问权限。

## NetworkPolicy：网络隔离
默认 K8s **所有 Pod 间互通**（无隔离）。NetworkPolicy 定义“谁能连我、我能连谁”的防火墙规则。
```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-ingress-controller
  namespace: frontend
spec:
  podSelector:           # 选择 frontend namespace 下所有 Pod
    matchLabels: {}
  policyTypes:
    - Ingress
  ingress:               # 只允许来自带 ingress-controller 标签的 Pod 访问 8080
    - from:
        - podSelector:
            matchLabels:
              role: ingress-controller
      ports:
        - protocol: TCP
          port: 8080
```

### NetworkPolicy 的关键
- **选择性默认拒绝**：一旦某 Pod 被带 Ingress 规则的策略选中，只有显式允许的入站流量能通过；空 ingress 列表表示拒绝所有入站。
- **CNI 要支持**：Calico/Cilium 支持，原生 Flannel 通常不提供 NetworkPolicy 执行能力。
- **与 Service 配合**：NetworkPolicy 作用在 Pod 网络层，Service 是 Pod 的逻辑分组，两者不同层次。
- 跨 Namespace 放行时通常要同时使用 namespaceSelector 与 podSelector，避免误选同命名空间 Pod。

## 面试易错点
1. RBAC 采用**白名单授权**——未授权不等于拥有 default 管理权限；ServiceAccount 的实际能力完全取决于 Role/ClusterRole 及 Binding，生产要最小授权。
2. Secret 的 **base64 不是加密**——安全性依赖 etcd 静态加密、API Server TLS 和访问控制。面试别简单说“已加密存储”。
3. NetworkPolicy 需要 **CNI 支持**——只创建 YAML 而插件不支持就不会生效。生产常用 Calico 或 Cilium。
4. **最小权限原则**——Pod 的 ServiceAccount 权限越小越好，不要所有 Pod 都使用有高权限的 ServiceAccount。', 'Kubernetes 官方 RBAC/Secret/NetworkPolicy 文档、Calico 官方 NetworkPolicy 文档');
