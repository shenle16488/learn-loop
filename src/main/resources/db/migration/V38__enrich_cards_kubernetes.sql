-- V38: Kubernetes 领域 11 张知识卡正文加厚
-- 背景：V19-V31 已执行且不可修改，这里用 UPDATE 覆盖 knowledge_card.content，把 1900-3500 字符的简略卡片扩写到 5000-6500 字符
-- 约定：content 为 MySQL 单引号字符串；正文中的英文单引号写成两个单引号，反斜杠写成两个反斜杠
-- 影响：每张卡 version 自增 1，正文按平台统一 10 章节模板重写

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：容器与镜像、kubelet 的职责、requests 的作用、YAML 缩进规则。

**概念地图**

```
Pod 调度（kube-scheduler）
├── 输入：未绑定 Pod、NodeInfo 快照、三个队列
├── 过滤 Filter
│   ├── NodeResourcesFit / NodeUnschedulable
│   ├── NodeAffinity：nodeSelector 与 nodeAffinity
│   ├── TaintToleration
│   ├── PodTopologySpread
│   └── InterPodAffinity
├── 打分 Score：LeastAllocated、ImageLocality、权重
├── 绑定 Bind：Assume 写缓存，异步 PATCH nodeName
└── 兜底：抢占 Preemption、预留 kube-reserved
```

学完能做什么：读懂 FailedScheduling，写出机型加污点加打散的组合约束，解释节点空闲内存够却 Pending 的原因。

## 一句话理解

生活化类比：分宿舍先用硬条件划掉不可能的楼栋（过滤），再按离食堂近、楼层低打分（打分），最后到宿管登记（绑定）；打分只决定选哪间，不保证有房。

技术定义：kube-scheduler 监听 nodeName 为空的 Pod，用 Filter 筛掉不满足硬约束的节点，再用 Score 加权打分选出最优，经 Assume 与 Bind 写入 nodeName。

## 为什么需要它

集群到几百台后人工指定节点不现实：机型混杂、GPU 昂贵、故障域要分散、部分节点只给特定业务。靠人分配会出现一个节点塞满其余闲置、一次机房故障带走同一服务全部副本。

调度器把规则变成声明式约束：新节点自动参与分配，失败自动重试，容量变化通过打分均衡。

## 核心概念逐个讲

**1. 调度队列与 Pending 的本质**

是什么：activeQ、backoffQ、unschedulableQ 三个队列，Pod 的 nodeName 为空即入队，失败写 Event 并退避重试。

生活例子：医院挂号，检查结果没出的先在旁边等通知。

实际中：`kubectl describe pod` 里的 `0/6 nodes are available: 3 Insufficient memory` 就是 Filter 的失败汇总。

**2. nodeSelector 与 nodeAffinity**

是什么：nodeSelector 只做标签等值匹配，全部命中才进入候选；nodeAffinity 的 required 段是硬约束，支持 In、NotIn、Exists、Gt、Lt，preferred 段带 weight 参与打分，IgnoredDuringExecution 表示运行后标签变化不驱逐 Pod。

生活例子：易碎行李只交给贴了轻拿轻放的搬运工，最好还能朝南摆放。

实际中：`nodeSelector: {disktype: ssd}`；required 里写 `topology.kubernetes.io/zone In [cn-hangzhou-h, cn-hangzhou-i]`；多个 nodeSelectorTerms 之间是「或」，同一 term 内是「与」。

**3. 污点与容忍**

是什么：节点打 taint（key、value、effect），Pod 声明 toleration 才能进入。effect 有 NoSchedule、PreferNoSchedule、NoExecute，后者会驱逐不容忍的已运行 Pod。

生活例子：小区门禁，住户刷卡才能进。

实际中：`kubectl taint nodes gpu-1 dedicated=gpu:NoSchedule`；容忍只是允许进入，不等于绑定，还要配 nodeSelector 定向。

**4. topologySpreadConstraints：按拓扑域打散**

是什么：按 topologyKey 统计同标签 Pod 分布，各域数量差不超过 maxSkew；DoNotSchedule 是硬约束，ScheduleAnyway 是软约束，minDomains 防止域数不足时误判均衡。

生活例子：分宿舍要求每层楼人数相差不超过一人。

实际中：labelSelector 必须匹配自身标签，否则统计不到自己，打散形同虚设。

**5. PriorityClass、抢占与资源预留**

是什么：PriorityClass 给 Pod 整型优先级，调度失败时触发抢占：删掉一批低优先级 Pod 后若放得下就驱逐并重调。预留指 kube-reserved、system-reserved 与 eviction-hard。

生活例子：救护车有优先通行权，但路上得真的有车可让。

实际中：抢占不走 Eviction API，PDB 不生效；也不保证成功。

## 它是怎么工作的

1. 监听：list-watch 收到 nodeName 为空的 Pod，放入 activeQ。
2. 预选：对 NodeInfo 快照并行跑 Filter，得到可行节点集合；为空则抢占或退避。
3. 优选：对可行节点跑 Score，按权重求和，最高者胜出。
4. 绑定：Reserve 预留资源，Assume 写缓存防超卖，异步 Bind 写 nodeName 后由 kubelet 启动容器。

```
kubectl apply
   └─► API Server 创建 Pod（nodeName 为空）
         └─► activeQ ──► Filter
                           ├─ 集合为空 ──► 抢占或退避重试
                           └─ 有可行节点 ──► Score 加权打分
                                              └─► Reserve / Assume
                                                    └─► Bind 写 nodeName
                                                          └─► kubelet 启动容器
```

## 完整示例一：最小可运行

```bash
kubectl label node node-1 disktype=ssd
kubectl taint node node-1 dedicated=ssd:NoSchedule
kubectl apply -f pod-sched.yaml
kubectl get pod demo-sched -o wide
```

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: demo-sched
spec:
  nodeSelector:
    disktype: ssd
  tolerations:
    - key: dedicated
      operator: Equal
      value: ssd
      effect: NoSchedule
  containers:
    - name: app
      image: nginx:1.27-alpine
      resources:
        requests:
          cpu: 100m
          memory: 128Mi
```

预期输出：

```
NAME         READY   STATUS    AGE   IP           NODE
demo-sched   1/1     Running   8s    10.244.1.7   node-1
```

逐段解释：nodeSelector 只在 ssd 节点上找，toleration 让它有资格进入带污点的节点，requests 决定能否放下。

## 完整示例二：真实项目场景

生产要求：固定机型、独占节点池、跨可用区打散、可被 PDB 保护。

```yaml
apiVersion: apps/v1
kind: Deployment
metadata: {name: payment-api, namespace: prod}
spec:
  replicas: 6
  selector: {matchLabels: {app: payment-api}}
  template:
    metadata: {labels: {app: payment-api}}
    spec:
      topologySpreadConstraints:
        - {maxSkew: 1, topologyKey: topology.kubernetes.io/zone, whenUnsatisfiable: DoNotSchedule, labelSelector: {matchLabels: {app: payment-api}}}
      affinity:
        nodeAffinity:
          requiredDuringSchedulingIgnoredDuringExecution:
            nodeSelectorTerms: [{matchExpressions: [{key: node-pool, operator: In, values: ["general-c"]}]}]
      containers:
        - name: app
          image: registry.example.com/payment/api:1.8.3
          resources: {requests: {cpu: "1", memory: 1Gi}, limits: {cpu: "2", memory: 2Gi}}
          livenessProbe: {httpGet: {path: /actuator/health/liveness, port: 8080}}
---
apiVersion: policy/v1
kind: PodDisruptionBudget
metadata: {name: payment-api-pdb, namespace: prod}
spec: {minAvailable: 5, selector: {matchLabels: {app: payment-api}}}
```

与示例一的区别：示例一只验证能落到某台机器；示例二用硬打散保证三个可用区都有副本，用亲和性锁定机型池，用 PDB 保证排空时至少留 5 个副本，用探针保证只有可服务的实例被计入。

## 版本演进与差异对比

| 版本/方案 | 时间或背景 | 关键变化 | 是否推荐 |
|---|---|---|---|
| 调度策略文件 Policy API | 1.15 之前 | JSON 配置 predicates 与 priorities | 否，1.23 已移除 |
| Scheduler Framework | 1.19 稳定 | 插件化，提供 Filter/Score/Bind 扩展点 | 是 |
| KubeSchedulerConfiguration v1 | 1.25 移除 v1beta3 | 用 profiles 与 pluginConfig 统一配置 | 是 |
| PodTopologySpread | 1.19 默认开启 | 单维度硬打散到多维度软硬结合 | 是 |

旧写法与新写法对比：早期用 `beta.kubernetes.io/os: linux`，1.14 起 beta 标签废弃，应写 `kubernetes.io/os: linux`；早期改调度行为要加 `--policy-config-file`，现在用 profiles 指定插件组合。

## 常见误区与自测

**误区一：节点剩余内存够就一定能调度。**

错误理解：看到还有 4Gi 空闲，就认为 requests 1Gi 的 Pod 必然能跑。

为什么错：调度只看 requests 汇总后的 Allocatable 余量，系统预留、已调度未运行 Pod 与资源碎片都会吃掉空间。

正确理解：用 `kubectl describe node` 看 Allocated resources，而不是看监控使用率。

**误区二：加了 toleration 就会调度到带污点的节点。**

错误理解：以为容忍等于绑定。

为什么错：容忍只是允许进入，节点仍要满足其他条件，调度器还会优先选不需要容忍的节点。

正确理解：容忍加 nodeSelector 或 affinity 一起用。

**误区三：配了 maxSkew 副本就完全均匀。**

错误理解：认为每个节点副本数相等。

为什么错：节点数少于 minDomains 或部分节点被排除时，均衡只在可行域内成立。

正确理解：硬打散配合足够副本数与 minDomains。

**误区四：抢占能解决所有 Pending。**

错误理解：给高优先级就一定能跑起来。

为什么错：节点上可能没有更低优先级的 Pod，或驱逐后资源仍不足；抢占直接删除 Pod，PDB 不生效。

正确理解：抢占是兜底，核心服务要留冗余并配 Cluster Autoscaler。

## 自测/面试问题及简答

**Q1：调度器何时写 nodeName？**
A：Bind 阶段通过 Binding 子资源写入，此前只是缓存中的 Assume 状态。

**Q2：为什么调度只看 requests？**
A：它是容量承诺，必须保证承诺总量不超 Allocatable。

**Q3：NoExecute 与 NoSchedule 的区别？**
A：前者驱逐已在运行且不容忍的 Pod，后者只阻止新 Pod 进入。

**Q4：IgnoredDuringExecution 是什么意思？**
A：调度时检查，运行后标签变化不再评估。

**Q5：打散与反亲和怎么选？**
A：反亲和是不要放一起的二元约束，打散是各域数量差不超过 N。

**Q6：多个 nodeSelectorTerms 是「与」还是「或」？**
A：terms 之间为「或」，同一 term 内为「与」。

**Q7：调度器如何避免并发超卖？**
A：Assume 先计入缓存，绑定失败再回滚。

**Q8：Pending 但 Events 为空可能是什么原因？**
A：schedulingGates 未解除、PriorityClass 缺失或调度器不可用。

**Q9：kube-reserved 解决什么问题？**
A：从 Allocatable 扣除系统资源，避免业务挤占导致节点失联。

**Q10：如何只用 GPU 节点又不浪费整卡？**
A：nodeAffinity 限定 gpu=true，污点隔离，requests 写 nvidia.com/gpu: 1 由 device plugin 分配。', version = version + 1 WHERE knowledge_point_id = 1541;

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：TCP/IP、iptables 或 nftables、HTTP 反向代理、DNS 解析、容器网络命名空间。

**概念地图**

```
Kubernetes 网络
├── 模型四原则：每 Pod 一 IP、Pod 互通、Node 与 Pod 互通、IP 不做 NAT
├── CNI 实现
│   ├── Overlay：Flannel VXLAN、Calico IPIP
│   ├── 路由：Calico BGP
│   └── eBPF：Cilium
├── Service 四类型
│   ├── ClusterIP：集群内 VIP
│   ├── NodePort：固定端口 30000-32767
│   ├── LoadBalancer：云厂商 LB
│   └── ExternalName：CNAME
├── kube-proxy：iptables / IPVS / nftables
├── DNS：CoreDNS 与 svc.cluster.local
└── 七层入口
    ├── Ingress：Host 与 Path
    └── Gateway API：GatewayClass / Gateway / HTTPRoute
```

学完能做什么：画出外部请求到 Pod 的完整路径，判断故障在 Service 选择器、Endpoints、kube-proxy 还是 Ingress，设计统一的七层入口。

## 一句话理解

生活化类比：Pod 是工位（各有分机号），Service 是前台总机（打总机转空闲工位），Ingress 是大厅导引牌（按公司名和楼层分流），CoreDNS 是电话簿，CNI 是布线施工队。

技术定义：K8s 要求每个 Pod 有集群内可直接路由的 IP，CNI 负责分配与跨节点转发，Service 用 VIP 加 kube-proxy 规则为一组 Pod 提供稳定入口，Ingress 在七层按 Host 与 Path 分发。

## 为什么需要它

Pod IP 随重建变化，滚动更新后集合不断变动，调用方无法维护实时 IP 列表；没有 Service 就只能自建注册中心与客户端负载均衡。没有 Ingress，每个对外服务都要单独买负载均衡器，证书与灰度规则无处统一。

CNI 把网络实现标准化，不同厂商插件遵循同一接口即可接入。三层抽象分别解决寻址、负载均衡与路由，缺一层复杂度就会外溢到业务代码。

## 核心概念逐个讲

**1. Pod 网络与 CNI**

是什么：kubelet 创建沙箱时调用 CNI，完成 veth、IP 分配与路由，配置在 /etc/cni/net.d。

生活例子：装修队按统一图纸给每个房间拉网线、编门牌。

实际中：Calico 用 BGP，跨网段用 IPIP；Flannel 用 VXLAN；Cilium 用 eBPF。

**2. Service 的四种类型**

是什么：ClusterIP 是集群内虚拟 IP；NodePort 在每节点开固定端口；LoadBalancer 让云厂商建外部 LB；ExternalName 只做 CNAME。

生活例子：内线分机、每栋楼的对外窗口、门口接待台、呼转外部号码。

实际中：selector 与 Pod 标签不一致时 Endpoints 为空，连接直接被拒绝。

**3. kube-proxy 的三种模式**

是什么：监听 Service 与 EndpointSlice，写入 DNAT 规则；iptables 线性匹配，IPVS 用哈希表，nftables 用集合。

生活例子：纸质通讯录越翻越慢，电子通讯录直接定位。

实际中：`ipvsadm -Ln` 看虚拟服务；externalTrafficPolicy 设为 Local 可保留源 IP。

**4. CoreDNS 与服务发现**

是什么：CoreDNS 以 Deployment 运行，按 `<service>.<namespace>.svc.cluster.local` 解析，Headless 直接返回 Pod IP。

生活例子：查号台，报公司名就能拿到分机号。

实际中：resolv.conf 的 nameserver 指向 CoreDNS，解析失败常表现为 5 秒超时。

**5. Ingress 与 Ingress Controller**

是什么：Ingress 只是路由声明，真正生效的是 Controller，它 watch 对象并热更新配置。

生活例子：墙上贴的是指引图，实际站岗的是引导员。

实际中：注解控制行为，如 rewrite-target、proxy-body-size、ssl-redirect。

**6. Gateway API**

是什么：Ingress 的继任标准，拆成 GatewayClass、Gateway、HTTPRoute，支持按 Header、权重路由。

生活例子：运营商、小区接入点、各户分线规则。

实际中：`kubectl get gatewayclass` 看实现方，backendRefs 可配权重做灰度。

## 它是怎么工作的

1. 建 Pod：kubelet 调 CNI 分配 IP 并写路由，跨节点流量走 overlay 或 BGP。
2. 建 Service：分配 ClusterIP，EndpointSlice 控制器把就绪 Pod 写入后端列表。
3. 下发规则：各节点 kube-proxy watch 变化后写入 iptables 或 IPVS。
4. 访问：内核命中规则做 DNAT 转发到后端 Pod，回包做 SNAT。
5. 解析：应用请求服务名，CoreDNS 返回 ClusterIP。
6. 入口：外部流量到 Controller，按 Host 与 Path 选中 Service 再转发。

```
外部 HTTPS → 云 LB / NodePort → Ingress Controller
   （TLS 终止、按 Host+Path 路由）→ Service VIP
   → kube-proxy DNAT → EndpointSlice 中的就绪 Pod
出站访问：Pod → CoreDNS 解析 → 目标服务
```

## 完整示例一：最小可运行

```bash
kubectl create deployment web --image=nginx:1.27-alpine --replicas=2
kubectl expose deployment web --port=80 --target-port=80 --name=web-svc
kubectl run curl --image=curlimages/curl:8.10.1 --restart=Never -- sleep 3600
kubectl exec -it curl -- curl -s -o /dev/null -w "%{http_code}" http://web-svc
kubectl get endpointslice -l kubernetes.io/service-name=web-svc
```

预期输出：

```
200
NAME            ADDRESSES        PORTS   AGE
web-svc-abc12   ["10.244.1.9"]   80      20s
```

逐段解释：expose 创建 ClusterIP 并自动取 Deployment 的标签；EndpointSlice 有地址说明就绪且选择器匹配；返回 200 说明 VIP 到后端的 DNAT 正常，若为空问题在选择器或就绪状态。

## 完整示例二：真实项目场景

```yaml
apiVersion: apps/v1
kind: Deployment
metadata: {name: order-api, namespace: prod}
spec:
  replicas: 4
  selector: {matchLabels: {app: order-api}}
  template:
    metadata: {labels: {app: order-api}}
    spec:
      affinity:
        podAntiAffinity:
          preferredDuringSchedulingIgnoredDuringExecution:
            - {weight: 100, podAffinityTerm: {topologyKey: kubernetes.io/hostname, labelSelector: {matchLabels: {app: order-api}}}}
      containers:
        - name: app
          image: registry.example.com/order/api:2.3.1
          ports: [{containerPort: 8080}]
          resources: {requests: {cpu: 500m, memory: 512Mi}, limits: {cpu: "1", memory: 1Gi}}
          readinessProbe: {httpGet: {path: /actuator/health/readiness, port: 8080}, periodSeconds: 5}
---
apiVersion: v1
kind: Service
metadata: {name: order-api, namespace: prod}
spec:
  selector: {app: order-api}
  ports: [{port: 80, targetPort: 8080}]
---
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: order-api
  namespace: prod
  annotations: {nginx.ingress.kubernetes.io/ssl-redirect: "true"}
spec:
  ingressClassName: nginx
  tls: [{hosts: ["api.example.com"], secretName: api-example-tls}]
  rules:
    - host: api.example.com
      http:
        paths:
          - {path: /order, pathType: Prefix, backend: {service: {name: order-api, port: {number: 80}}}}
---
apiVersion: policy/v1
kind: PodDisruptionBudget
metadata: {name: order-api-pdb, namespace: prod}
spec: {minAvailable: 3, selector: {matchLabels: {app: order-api}}}
```

与示例一的区别：示例一只有 ClusterIP，验证集群内连通；示例二增加 Ingress 做七层入口与 TLS 终止，用就绪探针保证只有可服务的 Pod 进入后端，用反亲和与 PDB 保证发布时的可用性。

## 版本演进与差异对比

| 版本/方案 | 时间或背景 | 关键变化 | 是否推荐 |
|---|---|---|---|
| Ingress v1beta1 | 1.19 之前 | backend 写 serviceName 与 servicePort | 否，1.22 已移除 |
| Ingress networking.k8s.io/v1 | 1.19 正式可用 | 引入 pathType、backend.service、ingressClassName | 是 |
| kube-proxy IPVS | 1.11 起可用 | 哈希表转发，大集群更稳 | 是，大集群优先 |
| kube-proxy nftables | 1.29 alpha 起 | 用集合替代线性 iptables 链 | 新集群可评估 |
| Gateway API | 2023 年发布 1.0 | 角色拆分，支持 Header 与权重 | 新项目推荐评估 |

旧写法与新写法对比：旧版在 Ingress 里写 `backend: {serviceName, servicePort}`，1.22 起该字段被移除，必须升级；新版用 `backend.service.name` 与 `backend.service.port.number`，并用 pathType 明确 Prefix 或 Exact。

## 常见误区与自测

**误区一：Service 能 ping 通才算正常。**

错误理解：进 Pod 里 ping ClusterIP 不通就认为 Service 坏了。

为什么错：ClusterIP 是虚拟地址，只做 TCP/UDP 的 DNAT，不响应 ICMP。

正确理解：用 curl 或 nc 测端口，用 EndpointSlice 确认后端。

**误区二：Pod 之间默认隔离。**

错误理解：不同命名空间不能互访。

为什么错：K8s 网络模型默认全通，命名空间只是逻辑隔离。

正确理解：需要隔离必须上 NetworkPolicy，且 CNI 支持策略执行。

**误区三：Ingress 改了 YAML 就立即生效。**

错误理解：apply 后马上访问新路径。

为什么错：Controller 需要 watch、渲染并 reload，注解写错还会被静默忽略。

正确理解：describe ingress 看 Events，查 Controller 日志确认下发。

**误区四：NodePort 在所有节点访问通就是高可用。**

错误理解：任意节点端口能通说明服务没问题。

为什么错：kube-proxy 还会再转发一次到后端，多一跳且丢失源 IP；节点故障入口也消失。

正确理解：生产用 Ingress 或 LoadBalancer，配合 externalTrafficPolicy 与健康检查。

## 自测/面试问题及简答

**Q1：ClusterIP 由谁分配？**
A：API Server 的 Service 分配器从 service-cluster-ip-range 分配并持久化，与 kube-proxy 无关。

**Q2：Endpoints 为空有哪些原因？**
A：选择器不匹配、Pod 未就绪、Pod 处于 Terminating、命名空间不一致。

**Q3：iptables 模式为何大集群慢？**
A：规则线性匹配，Service 越多遍历越久，更新时还要全量替换。

**Q4：IPVS 模式的前提？**
A：内核加载 ip_vs 模块，kube-proxy 以 ipvs 模式启动，通常配合 ipset。

**Q5：Headless Service 有什么用？**
A：clusterIP 为 None，DNS 直接返回全部 Pod IP，供 StatefulSet 与 gRPC 长连接使用。

**Q6：Ingress 与 Service 的边界？**
A：Service 做四层 VIP 与负载均衡，Ingress 做七层路由与 TLS 终止，后端仍是 Service。

**Q7：跨命名空间怎么写域名？**
A：`<service>.<namespace>.svc.cluster.local`，只写服务名只解析当前命名空间。

**Q8：curl 域名慢但 IP 快是什么问题？**
A：多半是 DNS，检查 CoreDNS 副本、search 域与 UDP 53 是否被策略拦截。

**Q9：Ingress 支持 TCP 或 UDP 吗？**
A：标准 Ingress 只覆盖 HTTP 与 HTTPS，其他协议要用 Controller 的 ConfigMap 扩展或 LoadBalancer。

**Q10：Gateway API 的核心优势？**
A：职责分层与可移植性，路由能力更强，可通过 Route 挂载做跨命名空间委派，减少厂商注解锁定。', version = version + 1 WHERE knowledge_point_id = 1542;

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：Deployment 与 ReplicaSet、requests、Prometheus 指标、QPS 与并发的关系。

**概念地图**

```
弹性伸缩
├── HPA（水平）
│   ├── 指标：Resource / ContainerResource / Pods / Object / External
│   ├── 周期：默认 15 秒一轮
│   ├── 算法：ceil(当前副本 × 当前值 / 目标值)
│   ├── 容差：默认 10%
│   └── 行为：扩容与缩容的窗口和速率
├── VPA（垂直）
│   ├── 组件：Recommender / Updater / Admission
│   ├── 模式：Off / Initial / Auto / Recreate
│   └── 局限：改 requests 通常要重建 Pod
├── 集群层：Cluster Autoscaler、Karpenter
└── 事件驱动：KEDA，ScaledObject，可缩到 0
```

学完能做什么：设计 HPA 指标与阈值，解释扩容为什么慢半拍，判断 HPA 不生效是 metrics-server、requests 缺失还是指标类型错误。

## 一句话理解

生活化类比：超市按排队人数开窗口，队伍长了多开一个（HPA）；VPA 不加窗口，而是把每个窗口加宽，改造期间窗口要暂停使用。

技术定义：HPA 周期拉取指标，按比例算法算出期望副本数，在容差与行为策略约束下修改 Scale 子资源；VPA 由推荐器给出合适 requests 并改写 Pod 模板，通常需要重建 Pod 才生效。

## 为什么需要它

固定副本只有两种结局：按峰值配置浪费钱，按均值配置高峰被打挂；人工扩容又依赖值班响应，夜间突增等不到人。

HPA 把容量决策变成闭环：指标超阈值加副本，低于阈值减副本，配合 PDB 与优雅下线保证缩容不丢请求。代价是回路有延迟，指标滞后与冷启动长会让扩容来不及。

## 核心概念逐个讲

**1. metrics-server 与资源指标**

是什么：通过 kubelet 的 Summary API 采集 CPU 与内存，注册为 metrics.k8s.io，供 HPA 与 kubectl top 使用，只保留近期采样。

生活例子：门口的体温计，只显示当前读数。

实际中：`kubectl top pod` 报 Metrics API not available 就是它没装或证书异常；HPA 的 TARGETS 显示 unknown 多半是这条链路断了。

**2. 扩容算法与容差**

是什么：期望副本等于 ceil(当前副本 × 当前值 / 目标值)，比值超出 1±0.1 才真正调整；多指标时取各自结果的最大值。

生活例子：空调设 26 度，25.8 到 26.2 度之间不启动压缩机。

实际中：目标 70%，6 个副本平均 90%，期望为 ceil(6×90/70) 等于 8；当前 72% 则在容差内不动。

**3. behavior：稳定窗口与速率**

是什么：scaleUp 与 scaleDown 各有 stabilizationWindowSeconds 与 policies；缩容默认窗口 300 秒并取窗口内最大值，扩容默认 0 秒。

生活例子：股市熔断，跌太快先观察再操作。

实际中：Java 服务缩容窗口设 300 到 600 秒，配合每分钟最多缩 50% 的速率策略。

**4. 自定义指标与 Prometheus Adapter**

是什么：Pods 类型按副本平均，Object 看某对象指标，External 来自集群外；Adapter 把 PromQL 注册为 custom.metrics.k8s.io。

生活例子：不只看收银员忙不忙，还看待发货订单堆了多少。

实际中：QPS、延迟、Kafka 积压更贴近真实压力，但要求指标随副本近似线性变化。

**5. VPA 的组成与局限**

是什么：Recommender 给推荐值，Updater 驱逐需调整的 Pod，Admission 在创建时注入；默认只调 requests，受 maxAllowed 限制。

生活例子：给工位换更合适的桌子，换的时候人得先离开。

实际中：VPA 与用 CPU 的 HPA 同时开会打架：抬高 requests 让利用率下降，HPA 误判后缩容。常见做法是 HPA 用自定义指标，VPA 只管内存。

**6. KEDA 与缩到零**

是什么：用 ScaledObject 定义 Kafka lag、队列长度、Cron 等触发器，无流量时缩到 0，有事件时通过 HPA 拉起。

生活例子：夜班公交没人不发车，站台有人立刻调度。

实际中：`kubectl get scaledobject` 看 READY 与 ACTIVE，缩到 0 时首个请求有冷启动延迟。

## 它是怎么工作的

1. 采集：metrics-server 从 kubelet 拉取用量，换算后写入 Metrics API。
2. 评估：HPA 默认每 15 秒 sync 一次，读取 Scale 子资源与当前副本。
3. 取指标：逐个查询，资源指标除以 requests 得到利用率，缺失则跳过本轮。
4. 计算：每个指标算期望值，取最大，限制在 min 与 max 之间，再过容差。
5. 稳定化与限速：缩容取窗口最大值，再按 policies 限制变动量。
6. 写入：PATCH Scale.replicas，由 Deployment 调整 ReplicaSet。

```
metrics-server → Metrics API → HPA（15s 一轮）
   → 期望副本 = ceil(当前 × 当前值 / 目标值)
   → 容差 10% → 稳定窗口 → 速率策略
   → PATCH Scale.replicas → Deployment 调整副本
```

## 完整示例一：最小可运行

```bash
kubectl create deployment web --image=nginx:1.27-alpine
kubectl set resources deployment web --requests=cpu=100m --limits=cpu=200m
kubectl autoscale deployment web --min=1 --max=5 --cpu-percent=50
kubectl get hpa web --watch
```

```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: web
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: web
  minReplicas: 1
  maxReplicas: 5
  metrics:
    - type: Resource
      resource:
        name: cpu
        target:
          type: Utilization
          averageUtilization: 50
```

预期输出：

```
NAME   REFERENCE        TARGETS   MINPODS   MAXPODS   REPLICAS   AGE
web    Deployment/web   3%/50%    1         5         1          40s
```

逐段解释：必须先有 requests 才能换算百分比，否则 TARGETS 为 unknown；minReplicas 为 1 表示空闲也留一个实例。

## 完整示例二：真实项目场景

```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: order-api
  namespace: prod
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: order-api
  minReplicas: 4
  maxReplicas: 24
  metrics:
    - type: ContainerResource
      containerResource:
        name: cpu
        container: app
        target:
          type: Utilization
          averageUtilization: 65
  behavior:
    scaleUp:
      stabilizationWindowSeconds: 30
      policies:
        - type: Percent
          value: 100
          periodSeconds: 60
      selectPolicy: Max
    scaleDown:
      stabilizationWindowSeconds: 600
      policies:
        - type: Percent
          value: 25
          periodSeconds: 120
      selectPolicy: Min
---
apiVersion: policy/v1
kind: PodDisruptionBudget
metadata:
  name: order-api-pdb
  namespace: prod
spec:
  minAvailable: 3
  selector:
    matchLabels:
      app: order-api
```

对应 Deployment 关键片段：

```yaml
containers:
  - name: app
    resources:
      requests:
        cpu: 500m
        memory: 768Mi
      limits:
        cpu: "1"
        memory: 1Gi
    readinessProbe:
      httpGet:
        path: /actuator/health/readiness
        port: 8080
      periodSeconds: 5
```

与示例一的区别：示例一用整 Pod 的 CPU 利用率，有 sidecar 时会被稀释；示例二用 ContainerResource 只算业务容器，缩容窗口拉到 10 分钟避免抖动，扩容每分钟最多翻倍，PDB 保证缩容与排空时仍有 3 个可用。

## 版本演进与差异对比

| 版本/方案 | 时间或背景 | 关键变化 | 是否推荐 |
|---|---|---|---|
| autoscaling/v1 | 早期版本 | 只有 targetCPUUtilizationPercentage | 否，仅兼容 |
| autoscaling/v2beta2 | 1.12 起 | 引入 behavior 与多指标目标 | 否，1.26 已移除 |
| autoscaling/v2 | 1.23 正式可用 | 统一多指标、behavior、ContainerResource | 是 |
| ContainerResource 指标 | 1.27 起 beta | 按容器计算，避免 sidecar 干扰 | 有 sidecar 时推荐 |
| HPAScaleToZero | 长期 alpha | 原生缩零能力受限 | 生产用 KEDA 替代 |

旧写法与新写法对比：旧版只写 `targetCPUUtilizationPercentage: 80`，没有行为控制；新版用 metrics 数组声明指标，并用 behavior 分别控制扩容与缩容速度。

## 常见误区与自测

**误区一：没设 requests 也能按 CPU 百分比扩容。**

错误理解：装了 metrics-server 就能算出利用率。

为什么错：利用率等于用量除以 requests，缺 requests 时分母为 0，控制器报 missing request for cpu。

正确理解：被引用的容器都要设 requests，且贴近真实用量。

**误区二：HPA 扩容是实时的。**

错误理解：流量一涨副本立刻到位。

为什么错：指标延迟加 15 秒周期，再加拉镜像与 Java 启动，常见 30 秒到 2 分钟。

正确理解：关键服务保留基线冗余，配合预扩容与就绪探针。

**误区三：HPA 与 VPA 一起开最省资源。**

错误理解：既加副本又自动调 requests。

为什么错：两者控制同一 CPU 指标时形成正反馈，VPA 抬高 requests 会让 HPA 误判负载下降。

正确理解：HPA 用 CPU 时 VPA 只调内存，或只做推荐。

**误区四：副本顶到 maxReplicas 说明配置够了。**

错误理解：到上限就代表业务撑住了。

为什么错：达到上限后无法继续扩容，性能会持续劣化。

正确理解：对 maxReplicas 设告警，并用 Cluster Autoscaler 保证节点容量。

## 自测/面试问题及简答

**Q1：HPA 扩容公式？**
A：ceil(当前副本数 × 当前指标值 / 目标指标值)，多指标取最大。

**Q2：默认容差是多少？**
A：10%，避免指标小幅波动造成抖动。

**Q3：缩容稳定窗口默认多长？**
A：300 秒，取窗口内最大推荐值。

**Q4：TARGETS 显示 unknown 怎么查？**
A：看 metrics-server 与 kubectl top，确认容器 requests，再看 HPA 的 Events。

**Q5：为什么用 QPS 比用 CPU 更合理？**
A：CPU 受 GC 与缓存命中率影响，与承载能力非线性，QPS 更接近真实压力。

**Q6：VPA 改 requests 后 Pod 会怎样？**
A：多数场景需要重建 Pod 才能生效，有中断风险，要配合 PDB 与多副本。

**Q7：VPA 三个组件的作用？**
A：Recommender 算推荐值，Updater 驱逐需变更的 Pod，Admission 注入推荐值。

**Q8：KEDA 与 HPA 的关系？**
A：KEDA 提供外部指标适配器与激活器，最终仍通过 HPA 调整副本，额外支持缩零。

**Q9：HPA 能控制节点数量吗？**
A：不能，节点扩缩由 Cluster Autoscaler 或 Karpenter 负责。

**Q10：如何验证 HPA 策略生效？**
A：describe hpa 看 Events 的 New size 与失败原因，配合压测观察副本变化曲线。', version = version + 1 WHERE knowledge_point_id = 1543;

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：Pod 生命周期、容器重启策略、HTTP 状态码、Spring Boot Actuator 的健康端点。

**概念地图**

```
容器探针
├── startupProbe：慢启动保护，成功前抑制其他探针
├── livenessProbe：失败重启容器
├── readinessProbe：失败摘流量，不重启
├── 检查方式：httpGet / tcpSocket / exec / grpc
└── 关键参数
    ├── periodSeconds：间隔，默认 10
    ├── timeoutSeconds：单次超时，默认 1
    ├── failureThreshold：失败次数，默认 3
    └── successThreshold：成功次数，默认 1
```

学完能做什么：为 Java 服务写出不会误杀的三探针配置，区分 0/1 Running 与 CrashLoopBackOff 各自对应哪个探针，设计不依赖下游的存活检查。

## 一句话理解

生活化类比：startupProbe 是试用期，没过不安排正式工作；livenessProbe 是心跳监测，停了就急救；readinessProbe 是接诊资格，器械没备好先不挂号。

技术定义：探针是 kubelet 周期性执行的健康检查。startup 只判断启动是否完成，成功后不再执行；liveness 判断是否还能自愈，失败重启；readiness 判断能否接流量，失败只影响 Service 后端。

## 为什么需要它

没有探针，K8s 只知道进程在不在。线程池打满、死锁、连接池耗尽时流量照样打进来，用户看到大量超时；应用还在加载缓存时就被打入请求，又引发雪崩式重启。

探针把「进程活着」升级为「业务可用」：就绪检查挡住未准备好的实例，存活检查重启无法自愈的实例，启动检查让慢启动的 Java 应用不必靠夸张的 initialDelaySeconds 硬等。

## 核心概念逐个讲

**1. 三种探针的分工**

是什么：startup 在启动阶段运行，成功一次即关闭；liveness 与 readiness 在启动成功后各自独立运行，互不影响。

生活例子：试用期考核、日常体检、上岗资格，三件事对应的后果完全不同。

实际中：`kubectl get pod` 的 READY 列反映 readiness，RESTARTS 列反映 liveness 与 startup 的失败次数。

**2. liveness 只应对进程级故障**

是什么：连续失败 failureThreshold 次后 kubelet 杀掉容器并按 restartPolicy 重启，表现为 CrashLoopBackOff。

生活例子：心跳停止才叫急救，血糖高低不该触发心肺复苏。

实际中：把数据库连通性写进 liveness 是事故源头：主从切换 30 秒，所有副本同时判死重启，恢复时间被拉长数倍。

**3. readiness 控制是否进入 Endpoints**

是什么：失败时 Pod 被标记为 NotReady，EndpointSlice 移除该 IP，容器不重启；恢复后自动加回。

生活例子：医生在岗但器械未消毒，挂号系统先不排号。

实际中：滚动更新时新 Pod 必须通过就绪检查才接流量，这是零停机发布的关键；只检查端口会在应用未初始化时放流量进来。

**4. 参数陷阱与初始延迟**

是什么：timeoutSeconds 默认 1 秒，对长 GC 的 JVM 太短；successThreshold 对 liveness 必须为 1；配了 startupProbe 后 initialDelaySeconds 应设为 0。

生活例子：闹钟设得太急，人还没醒就被判定迟到。

实际中：`failureThreshold × periodSeconds` 才是容忍时长；initialDelay 与 startup 叠加会让首次检查更晚，发布窗口被无谓拉长。

**5. 探针与优雅下线**

是什么：Pod 删除时先置 Terminating 并摘除 Endpoint，执行 preStop，等待 terminationGracePeriodSeconds 后发 SIGTERM，超时 SIGKILL。

生活例子：打烊先摘营业牌，送走最后一批客人，再关灯。

实际中：只配 readiness 不配 preStop 时，规则更新有延迟，会出现几百毫秒 502；加 sleep 5 的 preStop 可掩盖这段窗口。

## 它是怎么工作的

1. 容器创建后先跑 startupProbe，期间 readiness 视为失败，Pod 不进入 Endpoints。
2. startup 成功一次后关闭，liveness 与 readiness 各自按周期检查。
3. 每次检查必须在 timeoutSeconds 内返回，超时按失败计。
4. liveness 失败达阈值：杀死容器并重启，restartCount 加一并指数退避。
5. readiness 失败达阈值：只把 Ready 置为 False 并摘除 Endpoint，容器继续运行。
6. 结果写入容器状态，可从 Events 与 kubelet 指标观察。

```
容器启动 → startupProbe ─失败→ 重启
                │成功
       ┌────────┴────────┐
   liveness          readiness
   失败→重启          失败→摘流量
       └────────┬────────┘
            恢复后重新检查
```

## 完整示例一：最小可运行

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: probe-demo
spec:
  containers:
    - name: web
      image: nginx:1.27-alpine
      ports:
        - containerPort: 80
      readinessProbe:
        httpGet:
          path: /
          port: 80
        periodSeconds: 5
        failureThreshold: 2
      livenessProbe:
        tcpSocket:
          port: 80
        periodSeconds: 10
        failureThreshold: 3
```

```bash
kubectl apply -f probe-demo.yaml
kubectl get pod probe-demo
kubectl describe pod probe-demo | grep -A3 Conditions
```

预期输出：

```
NAME         READY   STATUS    RESTARTS   AGE
probe-demo   1/1     Running   0          12s
  Ready          True
  ContainersReady True
```

逐段解释：readiness 用 HTTP 确认真能响应，liveness 用 TCP 只验证端口，避免把业务逻辑耦合进存活判断；2 乘 5 秒意味着最多 10 秒不可用才摘流量。

## 完整示例二：真实项目场景

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: order-api
  namespace: prod
spec:
  replicas: 6
  selector:
    matchLabels:
      app: order-api
  template:
    metadata:
      labels:
        app: order-api
    spec:
      terminationGracePeriodSeconds: 45
      affinity:
        podAntiAffinity:
          preferredDuringSchedulingIgnoredDuringExecution:
            - weight: 100
              podAffinityTerm:
                topologyKey: kubernetes.io/hostname
                labelSelector:
                  matchLabels:
                    app: order-api
      containers:
        - name: app
          image: registry.example.com/order/api:2.3.1
          ports:
            - containerPort: 8080
          resources:
            requests:
              cpu: "1"
              memory: 1Gi
            limits:
              cpu: "2"
              memory: 2Gi
          startupProbe:
            httpGet:
              path: /actuator/health/liveness
              port: 8080
            periodSeconds: 5
            timeoutSeconds: 3
            failureThreshold: 24
          livenessProbe:
            httpGet:
              path: /actuator/health/liveness
              port: 8080
            periodSeconds: 10
            timeoutSeconds: 3
            failureThreshold: 3
          readinessProbe:
            httpGet:
              path: /actuator/health/readiness
              port: 8080
            periodSeconds: 5
            timeoutSeconds: 3
            failureThreshold: 2
          lifecycle:
            preStop:
              exec:
                command: ["sh", "-c", "sleep 8"]
---
apiVersion: policy/v1
kind: PodDisruptionBudget
metadata:
  name: order-api-pdb
  namespace: prod
spec:
  minAvailable: 5
  selector:
    matchLabels:
      app: order-api
```

与示例一的区别：示例一只验证端口；示例二把 120 秒启动预算交给 startup，存活组只含 livenessState，就绪组含 db，因此数据库抖动只摘流量不重启；超时放宽到 3 秒避免长 GC 误判，preStop 让规则先更新。

## 版本演进与差异对比

| 版本/方案 | 时间或背景 | 关键变化 | 是否推荐 |
|---|---|---|---|
| 仅 initialDelaySeconds | 早期唯一手段 | 只能猜启动时间，猜短反复重启，猜长发布变慢 | 否 |
| startupProbe | 1.16 alpha，1.20 正式可用 | 启动检查与存活检查解耦 | 是 |
| 探针级 terminationGracePeriodSeconds | 1.25 正式可用 | 探针失败可给优雅终止时间 | 视场景 |
| gRPC 探针 | 1.24 beta，1.27 正式可用 | 原生支持 gRPC 健康协议 | gRPC 服务推荐 |

旧写法与新写法对比：旧版写 `initialDelaySeconds: 120` 硬等启动，存活检查形同虚设；新版用 startupProbe 给 24 乘 5 秒预算，liveness 可以更敏感。

## 常见误区与自测

**误区一：同时配 initialDelaySeconds 与 startupProbe 更保险。**

错误理解：两个都写是双保险。

为什么错：startup 运行期间 readiness 视为失败，initialDelay 又让首次检查更晚，发布窗口被无谓拉长。

正确理解：有 startupProbe 时把其他探针的 initialDelaySeconds 设为 0。

**误区二：就绪探针失败会重启容器。**

错误理解：看到 READY 0/1 就以为容器要挂。

为什么错：readiness 只改变 Ready 条件并摘除 Endpoint，restartCount 不变。

正确理解：重启只由 liveness、startup 失败或 OOM 触发。

**误区三：存活探针检查数据库更全面。**

错误理解：把数据库连通性写进 liveness 能更快发现问题。

为什么错：下游故障会让全部副本同时判死重启，重启并不能修复数据库。

正确理解：liveness 只看进程内部状态，依赖检查放 readiness。

**误区四：探针超时用默认 1 秒就够。**

错误理解：健康检查接口应该毫秒级返回。

为什么错：JVM 长 GC 或 CPU 被节流会超过 1 秒，误判重启后形成恶性循环。

正确理解：按 P99 设 timeoutSeconds，通常 2 到 3 秒，并给足 CPU requests。

## 自测/面试问题及简答

**Q1：三种探针失败的后果？**
A：startup 与 liveness 重启容器，readiness 只摘流量。

**Q2：startup 成功后还会执行吗？**
A：不会，只运行到首次成功，之后由 liveness 与 readiness 接管。

**Q3：探针默认周期与超时？**
A：periodSeconds 10 秒，timeoutSeconds 1 秒，failureThreshold 3。

**Q4：liveness 的 successThreshold 能设 2 吗？**
A：不能，必须为 1，否则 API 校验报错。

**Q5：httpGet 对 3xx 算成功吗？**
A：200 到 399 都算成功，需要严格判断时让端点直接返回 200。

**Q6：就绪失败的 Pod 还能被访问吗？**
A：不能，EndpointSlice 会移除该 IP，除非用 Headless Service 按 Pod 域名直连。

**Q7：exec 探针有什么风险？**
A：每次检查都起进程，消耗 CPU 与 PID，且依赖镜像内有对应命令。

**Q8：如何排查探针导致的重启？**
A：describe pod 看 Liveness probe failed 与 restartCount，logs --previous 看被杀前日志。

**Q9：preStop 与优雅终止时长的关系？**
A：preStop 计入总时长，超时后 SIGKILL，因此 sleep 必须小于总时长。

**Q10：gRPC 服务怎么做健康检查？**
A：1.27 起用原生 grpc 探针，或用 grpc-health-probe 二进制配合 exec 探针。', version = version + 1 WHERE knowledge_point_id = 1544;

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：Deployment 滚动更新、Headless Service、PVC 与 StorageClass、cron 表达式。

**概念地图**

```
工作负载控制器
├── StatefulSet
│   ├── 稳定标识：Pod 名序号、DNS、存储
│   ├── serviceName 指向 Headless Service
│   ├── podManagementPolicy：OrderedReady / Parallel
│   ├── volumeClaimTemplates：每副本独立 PVC
│   └── 更新：RollingUpdate 逆序 / OnDelete
├── DaemonSet：每节点一个，RollingUpdate 分批
├── Job：completions / parallelism / backoffLimit
└── CronJob：schedule、timeZone、concurrencyPolicy
```

学完能做什么：为 MySQL、Kafka 选对控制器，写有序部署与滚动升级，设计不重复执行、不并发踩踏的定时任务。

## 一句话理解

生活化类比：StatefulSet 是有门牌号的宿舍，床位与柜子固定，按 1 号到 N 号依次入住；DaemonSet 是每层必配的灭火器；Job 是一次性搬家，干完收工；CronJob 是每周一早上响的闹钟。

技术定义：StatefulSet 为每个副本提供稳定唯一的网络标识与存储，保证有序创建、逆序删除与更新；DaemonSet 保证每个符合条件的节点跑一个 Pod；Job 运行到成功完成指定次数；CronJob 按 cron 周期创建 Job。

## 为什么需要它

Deployment 的 Pod 完全可替换：名字随机、IP 随机、存储临时。数据库集群里每个节点有角色、有独立数据目录、要按固定地址互相发现，用 Deployment 无法表达。

批处理需要跑完即止的语义，Deployment 会一直维持副本；定时任务需要同一时刻只跑一份，否则备份重叠会写满磁盘。三类工作负载分别解决身份、覆盖与终态问题。

## 核心概念逐个讲

**1. StatefulSet 的三重稳定**

是什么：稳定网络标识（name-0 配合 Headless Service 得到固定 DNS）、稳定存储（每个副本独立 PVC，重建后仍挂同一个）、稳定顺序（0 到 N-1 依次创建，逆序删除与更新）。

生活例子：酒店长包房，房号固定、行李柜固定，退房再入住还是同一间。

实际中：`kubectl get pod -l app=mysql` 看到 mysql-0、mysql-1、mysql-2，`kubectl get pvc` 看到 data-mysql-0 等独立卷。

**2. podManagementPolicy 与就绪判断**

是什么：OrderedReady 要求前一个 Ready 才创建下一个，Parallel 同时创建全部。就绪判断用 readinessProbe，没配时只要 Running 就算就绪。

生活例子：接力赛必须等上一棒交棒，或者各跑各的。

实际中：成员需互相发现时用 OrderedReady 并配严格就绪探针；按分片独立处理时可用 Parallel 加快启动。

**3. DaemonSet 的调度与更新**

是什么：为每个匹配节点创建一个 Pod，靠 nodeAffinity 固定，新节点自动补、节点删除自动清理。RollingUpdate 按 maxUnavailable 分批替换，OnDelete 需手动删 Pod。

生活例子：每层楼的灭火器，楼层新增就补一个。

实际中：日志采集要挂 hostPath 的 /var/log，通常加 `tolerations: [{operator: Exists}]` 覆盖所有污点，否则控制面节点采集不到。

**4. Job 的完成语义与退避**

是什么：completions 是需要的成功数，parallelism 是并发数，backoffLimit 是失败重试上限（默认 6），activeDeadlineSeconds 是总时长上限；restartPolicy 只能是 Never 或 OnFailure；Indexed 模式注入 JOB_COMPLETION_INDEX。

生活例子：搬 100 箱货，可以 4 人同时搬，某箱摔了重搬，超次数就停工。

实际中：`kubectl get job` 显示 3/10 说明还需 7 次成功；达到 backoffLimit 后 Job 标记 Failed，需要人工或上层重跑。

**5. CronJob 的调度与并发**

是什么：五段 cron 加 timeZone；concurrencyPolicy 为 Allow 允许重叠、Forbid 跳过本次、Replace 杀掉上次再启动；startingDeadlineSeconds 限制错过多久内仍补跑。

生活例子：每天凌晨备份，昨天没跑完就跳过今天，避免两份同时写磁盘。

实际中：控制器每分钟检查，错过多个窗口又没设 deadline 时会批量补跑，务必配 Forbid。

**6. 存储与生命周期细节**

是什么：StatefulSet 缩容不删 PVC，扩容复用同名 PVC，因此缩容再扩容能拿回数据；persistentVolumeClaimRetentionPolicy 可声明删除或缩容时是否清理 PVC。

生活例子：退宿不退柜子，下次回来还能用原来的。

实际中：误删 StatefulSet 后 PVC 仍在，重建同名对象即可恢复；策略设为 Delete 则删对象即丢数据。

## 它是怎么工作的

1. StatefulSet 按序号创建 Pod，并为每个 Pod 生成 `<模板>-<名称>-<序号>` 的 PVC，等待 Ready。
2. Pod 通过 Headless Service 获得稳定 DNS，成员按序号域名互相发现并组集群。
3. 滚动更新从最大序号开始逆序重建，新 Pod Ready 后再处理下一个。
4. DaemonSet 监听 Node 事件，为每个匹配节点创建 Pod 并用 nodeAffinity 固定。
5. Job 创建 Pod 统计成功数，失败按指数退避重建，超限置为 Failed。
6. CronJob 到点创建 Job，按并发策略决定跳过、替换或并行。

```
StatefulSet → mysql-0 创建 PVC → Ready
           → mysql-1 → mysql-2（逐个）
DNS：mysql-0.mysql-headless
滚动更新：2 → 1 → 0 逆序替换
```

## 完整示例一：最小可运行

```yaml
apiVersion: v1
kind: Service
metadata:
  name: web-headless
spec:
  clusterIP: None
  selector:
    app: web
  ports:
    - port: 80
---
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: web
spec:
  serviceName: web-headless
  replicas: 3
  selector:
    matchLabels:
      app: web
  template:
    metadata:
      labels:
        app: web
    spec:
      containers:
        - name: app
          image: nginx:1.27-alpine
          ports:
            - containerPort: 80
          volumeMounts:
            - name: data
              mountPath: /usr/share/nginx/html
  volumeClaimTemplates:
    - metadata:
        name: data
      spec:
        accessModes: ["ReadWriteOnce"]
        storageClassName: standard
        resources:
          requests:
            storage: 1Gi
```

```bash
kubectl apply -f web-sts.yaml
kubectl get pod -l app=web
kubectl get pvc
kubectl run dns --image=busybox:1.36 --restart=Never -- nslookup web-0.web-headless
```

预期输出：

```
NAME    READY   STATUS    AGE
web-0   1/1     Running   20s
web-1   1/1     Running   35s
web-2   1/1     Running   52s
```

逐段解释：clusterIP None 才能提供稳定的 Pod 域名；volumeClaimTemplates 让每个副本拥有独立卷；创建时间递增说明 OrderedReady 正在逐个创建。

## 完整示例二：真实项目场景

```yaml
apiVersion: apps/v1
kind: StatefulSet
metadata: {name: mysql, namespace: prod}
spec:
  serviceName: mysql-headless
  replicas: 3
  selector: {matchLabels: {app: mysql}}
  template:
    metadata: {labels: {app: mysql}}
    spec:
      affinity:
        podAntiAffinity:
          requiredDuringSchedulingIgnoredDuringExecution:
            - {topologyKey: kubernetes.io/hostname, labelSelector: {matchLabels: {app: mysql}}}
      containers:
        - name: mysql
          image: mysql:8.4
          ports: [{containerPort: 3306}]
          resources:
            requests: {cpu: "2", memory: 4Gi}
            limits: {cpu: "4", memory: 8Gi}
          readinessProbe:
            exec: {command: ["sh", "-c", "mysqladmin ping -h 127.0.0.1"]}
            periodSeconds: 10
          volumeMounts: [{name: data, mountPath: /var/lib/mysql}]
  volumeClaimTemplates:
    - metadata: {name: data}
      spec:
        accessModes: ["ReadWriteOnce"]
        storageClassName: fast-ssd
        resources: {requests: {storage: 100Gi}}
---
apiVersion: policy/v1
kind: PodDisruptionBudget
metadata: {name: mysql-pdb, namespace: prod}
spec:
  maxUnavailable: 1
  selector:
    matchLabels:
      app: mysql
```

与示例一的区别：示例一只验证有序创建与独立存储；示例二用硬反亲和保证三个副本不同节点，用就绪探针确保数据库可服务，用 maxUnavailable 1 的 PDB 限制中断。

## 版本演进与差异对比

| 版本/方案 | 时间或背景 | 关键变化 | 是否推荐 |
|---|---|---|---|
| apps/v1beta1 StatefulSet | 1.9 之前 | 缺少稳定语义与部分字段 | 否，已移除 |
| apps/v1 StatefulSet | 1.9 正式可用 | 引入 selector 与完整更新策略 | 是 |
| Indexed Job | 1.21 beta，1.27 正式可用 | 注入完成序号，天然支持分片 | 分片任务推荐 |
| TTL-after-finished | 1.23 正式可用 | ttlSecondsAfterFinished 自动清理 | 是 |
| CronJob timeZone | 1.27 正式可用 | 显式指定时区 | 是 |

旧写法与新写法对比：旧版并行 Job 靠脚本自己算分片；新版用 completionMode: Indexed，脚本只读 JOB_COMPLETION_INDEX。CronJob 旧版依赖控制面时区，新版加 timeZone 显式声明。

## 常见误区与自测

**误区一：StatefulSet 的 Pod 删了数据就没了。**

错误理解：Pod 删除等于数据丢失。

为什么错：volumeClaimTemplates 生成的 PVC 独立于 Pod 生命周期，删 Pod 与缩容都不删 PVC。

正确理解：只有删 PVC 或 retentionPolicy 为 Delete 才丢数据。

**误区二：DaemonSet 天然覆盖所有节点。**

错误理解：每个节点都会有一个 DaemonSet Pod。

为什么错：带 NoSchedule 污点的控制面节点需要显式容忍，nodeSelector 不匹配也会跳过。

正确理解：需要全覆盖时加 `tolerations: [{operator: Exists}]` 并检查选择器。

**误区三：Job 的 Pod 可以设 restartPolicy Always。**

错误理解：和 Deployment 一样配 Always 更稳。

为什么错：Always 会导致容器退出后反复重启，永远无法判定完成，API 直接拒绝。

正确理解：用 Never 或 OnFailure，由 backoffLimit 与 activeDeadlineSeconds 控制。

**误区四：CronJob 一定会按点执行一次。**

错误理解：写了 schedule 就万无一失。

为什么错：控制器可能停机错过窗口，多个窗口错过时会批量补跑，Allow 策略还会重叠。

正确理解：用 Forbid 加 startingDeadlineSeconds，并监控 Job 创建。

## 自测/面试问题及简答

**Q1：StatefulSet 的稳定标识有哪些？**
A：稳定 Pod 名含序号、稳定 Headless DNS、独立 PVC。

**Q2：为什么必须配 Headless Service？**
A：普通 Service 只有 VIP，无法给出单个 Pod 的稳定域名。

**Q3：缩容会删 PVC 吗？**
A：默认不删，扩容时复用；可用 retentionPolicy 改变。

**Q4：DaemonSet 的更新策略？**
A：RollingUpdate 按 maxUnavailable 分批，OnDelete 需手动删旧 Pod。

**Q5：backoffLimit 与 activeDeadlineSeconds 的区别？**
A：前者限制失败重试次数，后者限制总时长。

**Q6：Indexed Job 如何知道分片号？**
A：读环境变量 JOB_COMPLETION_INDEX。

**Q7：CronJob 三种并发策略？**
A：Allow 重叠、Forbid 跳过、Replace 替换。

**Q8：如何自动清理完成的 Job？**
A：设置 ttlSecondsAfterFinished，由 TTL 控制器删除。

**Q9：StatefulSet 为什么逆序更新？**
A：先更新从节点、最后更新核心节点，降低整体不可用风险。

**Q10：CronJob 时间不准怎么排查？**
A：确认 timeZone、控制面时区、startingDeadlineSeconds 是否跳过，以及是否有多个控制器实例。', version = version + 1 WHERE knowledge_point_id = 1545;

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：kubectl apply、多文档 YAML、Go Template 基本语法、语义化版本、环境差异管理。

**概念地图**

```
Helm
├── 三个对象
│   ├── Chart：模板加默认值加元数据
│   ├── Values：可覆盖的配置
│   └── Release：一次安装实例，带 revision
├── Chart 结构
│   ├── Chart.yaml：名称、版本、依赖
│   ├── values.yaml：默认值
│   ├── templates/：渲染为 YAML
│   ├── templates/_helpers.tpl：命名模板
│   └── charts/：子 Chart
├── 模板对象：.Values .Release .Chart .Capabilities
└── 生命周期：install / upgrade / rollback / uninstall
```

学完能做什么：写可参数化 Chart，说清 values 覆盖优先级，安全升级与回滚，在 Helm 与 Kustomize 之间选型。

## 一句话理解

生活化类比：Chart 是家具图纸，values 是你选的尺寸颜色，release 是在你家装好的那一套，升级是换部件，回滚是按图纸退回上一版。

技术定义：Helm 是 K8s 包管理器，把一组资源抽象为 Chart，用 Go Template 渲染并结合 values 生成清单，以 Release 为单位记录版本并支持安装、升级、回滚与卸载。

## 为什么需要它

一个 Java 服务常有 Deployment、Service、Ingress、ConfigMap、Secret、HPA、PDB 十几个对象，手工维护意味着大量复制粘贴，环境差异靠手改，改错一个字段就可能引发事故。

Helm 把资源集合与参数固化成可版本化的包：同一 Chart 用不同 values 部署到测试与生产，升级自动记录快照，一条命令回滚；公共中间件直接从仓库拉取。

## 核心概念逐个讲

**1. Chart 的目录职责**

是什么：Chart.yaml 描述元信息与依赖，values.yaml 提供默认值，templates 放模板，_helpers.tpl 放命名模板，charts 放子 Chart，.helmignore 控制打包排除。

生活例子：书的版权页、目录、正文、附录，缺一不可。

实际中：`helm create demo` 生成标准骨架，`helm lint` 校验结构，`helm package` 打成 tgz。

**2. Go Template 与内置对象**

是什么：`{{ }}` 内求值，.Values 取配置，.Release 取名称、命名空间与版本，.Chart 取元信息，.Capabilities 取集群版本；常用 include、toYaml、nindent。

生活例子：填空式合同，括号里填什么取决于签约方。

实际中：`{{ include "demo.fullname" . }}` 生成资源名，`{{- toYaml .Values.resources | nindent 12 }}` 输出嵌套块，`{{-` 会吃掉前面的空白。

**3. values 的覆盖优先级**

是什么：默认 values 最低，其次父 Chart 传递值，再是多个 -f 文件后者覆盖前者，--set 最高。

生活例子：出厂设置、门店设置、用户自定义，越靠后越优先。

实际中：`helm upgrade app ./chart -f values.yaml -f values-prod.yaml --set image.tag=2.3.1`；排查时用 `helm get values app` 看实际生效值。

**4. 渲染与 Release 记录**

是什么：install 先本地渲染并校验，再提交给 API Server，把渲染结果与 values 存入同命名空间 Secret，升级生成新 revision。

生活例子：每次装修都拍照存档，出问题按上一张照片复原。

实际中：`helm history app` 看版本，`helm rollback app 3` 回滚，`helm get manifest app` 看渲染后的完整 YAML。

**5. 钩子与依赖**

是什么：用注解 helm.sh/hook 定义 pre-install、pre-upgrade、post-delete、test 等钩子，可配 hook-weight 与 hook-delete-policy；依赖写入 Chart.yaml 的 dependencies。

生活例子：开业前先验消防，开业后发传单。

实际中：数据库迁移常用 pre-upgrade Job，失败即阻断发布；`helm dependency update` 拉取子 Chart，OCI 仓库用 `helm push` 上传。

**6. Helm 与 Kustomize 的取舍**

是什么：Helm 是模板加包管理，适合分发与多环境参数化；Kustomize 是 patch 覆盖，无模板，kubectl 内置。

生活例子：定制家具与买成品再改尺寸。

实际中：对外分发的中间件用 Helm，内部应用简单差异用 Kustomize，也可用 Helm 渲染后交给 Kustomize 打补丁。

## 它是怎么工作的

1. 解析参数：读取 Chart.yaml、values.yaml 与命令行覆盖，合并成最终 values。
2. 校验：检查 Chart 结构、API 版本兼容与模板语法。
3. 渲染：执行模板生成清单，按 Namespace、CRD、ConfigMap、Service、Deployment 顺序排序。
4. 提交：调用 API Server 创建或更新，可选 --wait 等待就绪。
5. 记录：渲染结果与 values 写入 Secret，revision 加一。
6. 失败处理：加 --atomic 时自动回滚到上一版本。

```
values.yaml ─┐
-f prod.yaml ┼─► 合并 values → 渲染 → 排序 → 提交
--set k=v ───┘                          │
                                        ▼
                          Release Secret（revision+1）
                               └─ 失败且 --atomic → 回滚
```

## 完整示例一：最小可运行

```bash
helm create demo
helm install demo ./demo --namespace demo-ns --create-namespace
helm list -n demo-ns
helm upgrade demo ./demo -n demo-ns --set replicaCount=3
helm history demo -n demo-ns
helm rollback demo 1 -n demo-ns
helm uninstall demo -n demo-ns
```

模板片段：

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ include "demo.fullname" . }}
spec:
  replicas: {{ .Values.replicaCount }}
  template:
    spec:
      containers:
        - name: {{ .Chart.Name }}
          image: "{{ .Values.image.repository }}:{{ .Values.image.tag }}"
```

预期输出：

```
REVISION   STATUS     CHART        DESCRIPTION
1          superseded demo-0.1.0   Install complete
2          deployed   demo-0.1.0   Upgrade complete
```

逐段解释：install 记录第 1 版；upgrade 生成第 2 版并把第 1 版标记为 superseded；rollback 会把旧清单重新提交并生成新的 revision。

## 完整示例二：真实项目场景

```yaml
# values-prod.yaml
replicaCount: 6
image:
  repository: registry.example.com/order/api
  tag: "2.3.1"
resources:
  requests:
    cpu: "1"
    memory: 1Gi
  limits:
    cpu: "2"
    memory: 2Gi
autoscaling:
  enabled: true
  minReplicas: 6
  maxReplicas: 24
podDisruptionBudget:
  enabled: true
  minAvailable: 5
affinity:
  podAntiAffinity:
    preferredDuringSchedulingIgnoredDuringExecution:
      - weight: 100
        podAffinityTerm:
          topologyKey: kubernetes.io/hostname
          labelSelector:
            matchLabels:
              app: order-api
```

```yaml
# templates/deployment.yaml（节选）
spec:
  {{- if not .Values.autoscaling.enabled }}
  replicas: {{ .Values.replicaCount }}
  {{- end }}
  template:
    spec:
      affinity:
        {{- toYaml .Values.affinity | nindent 8 }}
      containers:
        - name: {{ .Chart.Name }}
          image: "{{ .Values.image.repository }}:{{ .Values.image.tag }}"
          resources:
            {{- toYaml .Values.resources | nindent 12 }}
          readinessProbe:
            httpGet:
              path: /actuator/health/readiness
              port: 8080
```

```yaml
# templates/migrate-job.yaml（节选）
metadata:
  name: {{ include "order.fullname" . }}-migrate
  annotations:
    helm.sh/hook: pre-upgrade
    helm.sh/hook-weight: "-5"
    helm.sh/hook-delete-policy: before-hook-creation
```

```bash
helm upgrade --install order ./order -n prod -f values.yaml -f values-prod.yaml --atomic --timeout 10m --wait
```

与示例一的区别：示例一验证安装与回滚；示例二用分层 values 管环境差异，用 --atomic 与 --wait 保证失败即回滚，用条件渲染避免 HPA 与 replicas 冲突，用 pre-upgrade 钩子跑迁移，失败阻断发布。

## 版本演进与差异对比

| 版本/方案 | 时间或背景 | 关键变化 | 是否推荐 |
|---|---|---|---|
| Helm 2 | 2016 至 2020 | 服务端 Tiller，Release 存 ConfigMap，权限过大 | 否，已停止维护 |
| Helm 3 | 2019 起 | 去掉 Tiller，Release 存 Secret，支持 OCI | 是 |
| Chart apiVersion v1 | Helm 2 时代 | 依赖写 requirements.yaml | 否 |
| Chart apiVersion v2 | Helm 3 标准 | 依赖写入 Chart.yaml，支持 condition | 是 |
| values.schema.json | Helm 3.0 起 | JSON Schema 校验 values | 推荐 |

旧写法与新写法对比：Helm 2 用 requirements.yaml 声明依赖，Helm 3 改为 Chart.yaml 的 dependencies 并支持 condition 开关。

## 常见误区与自测

**误区一：升级会保留模板中已删除的资源。**

错误理解：把某个 Service 从模板删掉，升级后它还在也没关系。

为什么错：Helm 3 按两次渲染的差异删除资源，模板里移除的对象会被卸载。

正确理解：删除前确认数据依赖，必要时加 `helm.sh/resource-policy: keep`。

**误区二：uninstall 会删掉所有数据。**

错误理解：卸载就彻底清空。

为什么错：uninstall 只删 Release 记录中的资源，PVC 与 CRD 通常保留。

正确理解：需要清理时手动删 PVC 与 CRD，并确认已备份。

**误区三：--set 与 -f 同时用时 -f 优先。**

错误理解：后写的文件覆盖命令行。

为什么错：优先级固定为 --set 高于 -f，与参数顺序无关。

正确理解：结构化配置写 values 文件，临时覆盖才用 --set。

**误区四：Chart 版本与 appVersion 是一回事。**

错误理解：改了镜像版本就等于 Chart 升级。

为什么错：version 是 Chart 自身版本，appVersion 只是应用版本标签，不影响依赖解析。

正确理解：模板或默认值变化要升 version，应用升级改 appVersion。

## 自测/面试问题及简答

**Q1：Helm 3 为什么去掉 Tiller？**
A：Tiller 拥有集群级高权限且是单点，改为客户端直接调用 API Server。

**Q2：Release 信息存在哪里？**
A：默认以 Secret 形式存在 Release 所在命名空间。

**Q3：values 的优先级顺序？**
A：默认 values 最低，其次父 Chart 传递值，再是多个 -f 后者覆盖前者，--set 最高。

**Q4：helm template 有什么用？**
A：本地渲染不提交集群，用于 CI 校验与 GitOps 提交渲染结果。

**Q5：rollback 是怎么实现的？**
A：把指定 revision 的清单重新提交并生成新 revision，不回退历史。

**Q6：--atomic 与 --wait 的区别？**
A：--wait 等待就绪，--atomic 在等待基础上失败自动回滚。

**Q7：hook-delete-policy 有哪些值？**
A：before-hook-creation、hook-succeeded、hook-failed。

**Q8：Helm 与 Kustomize 的核心差异？**
A：前者模板加包管理，适合分发；后者 patch 覆盖，适合基于基线做差异。

**Q9：如何给 Chart 做测试？**
A：用 helm unittest 断言渲染结果，或在 CI 中 helm template 后跑 kubeconform。

**Q10：升级时如何避免迁移失败导致不可用？**
A：用 pre-upgrade 钩子执行迁移并设 backoffLimit，失败阻断，配合 --atomic 回滚。', version = version + 1 WHERE knowledge_point_id = 1546;

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：Pod 生命周期、kubectl 常用子命令、容器退出码含义、Deployment 与 Service 的关系。

**概念地图**

```
故障排查 SOP
├── 四类信号
│   ├── 状态：get 的 STATUS 与 READY
│   ├── 事件：describe 末尾的 Events
│   ├── 日志：logs 与 logs --previous
│   └── 资源：top 与 describe 的 Requests/Limits
├── 五步流程
│   ├── 看状态 → 看事件 → 看日志 → 进容器 → 查节点
│   └── 每一步都有明确的进入与退出条件
├── 四类高频故障
│   ├── Pending：调度失败
│   ├── ImagePullBackOff：镜像拉取失败
│   ├── CrashLoopBackOff：进程反复退出
│   └── Running 但不 Ready：探针失败
└── 深挖工具：kubectl debug、临时容器、节点侧 crictl 与 journalctl
```

学完能做什么：60 秒内判断故障属于调度、拉镜像、启动还是就绪阶段，用固定顺序取到根因证据，而不是反复重启碰运气。

## 一句话理解

生活化类比：查 Pod 像查快递，先看物流状态（STATUS），再看异常录（Events），再看开箱视频（logs），还不行就亲手拆包裹（exec），最后确认是不是仓库（Node）本身出了事。

技术定义：K8s 故障排查 SOP 是一套由外到内、由现象到证据的固定顺序：get 定阶段、describe 读事件、logs 找报错、exec 或 debug 复现，最后把结论收敛到调度、镜像、配置、依赖、资源五类根因之一。

## 为什么需要它

一个 Pod 不工作，界面只给你一句 CrashLoopBackOff，但背后可能是配置写错、依赖未就绪、内存超限、权限不足或镜像没有正确入口。凭感觉删 Pod、重启 Deployment 会让证据消失，问题反复出现。

固定 SOP 的价值是让所有人按同一顺序取到同一批证据，把“它又挂了”变成可执行的事实：退出码 137、上一次运行被 OOMKilled、requests 是 512Mi 而堆上限写了 1G。

## 核心概念逐个讲

**1. 状态字段是第一层筛选**

是什么：STATUS 指出 Pod 卡在生命周期的哪一段，READY 表示通过就绪探针的容器数量。

生活例子：快递单上的已揽收、运输中、派送异常，一眼看出卡在哪一环。

实际中：`kubectl get pod -o wide` 看 STATUS、READY、NODE 与 IP，加 -w 持续观察。

**2. Events 是第二层，也最容易被忽略**

是什么：describe 末尾的 Events 记录了调度失败、拉镜像失败、探针失败与 OOMKill 的直接原因。

生活例子：监控录像，谁在几点几分对这个 Pod 做了什么。

实际中：`kubectl describe pod api-xxx | tail -30`；事件只保留一小时，跨时段用 `kubectl get events --sort-by=.lastTimestamp`。

**3. 日志要分当前与上一次**

是什么：容器重启后原日志消失，必须用 --previous 看上一实例；多容器要加 -c。

生活例子：事故现场已清理，只能调上一班记录。

实际中：`kubectl logs api-xxx --previous`，`kubectl logs -f deploy/api --tail=200`。

**4. 退出码是最硬的证据**

是什么：137 表示 SIGKILL，多为 OOMKilled 或节点驱逐；143 是优雅终止；1 是应用异常退出。

生活例子：体检指标比一句我不舒服可靠。

实际中：用 jsonpath 取 lastState 的 exitCode，再看 reason 是否为 OOMKilled。

**5. exec 与 debug 是第三层**

是什么：exec 进容器看进程、环境变量、挂载与网络；debug 可复制 Pod、加临时容器或进节点命名空间。

生活例子：进仓库亲手翻货架，而不是只看报表。

实际中：`kubectl exec -it api-xxx -- sh`，`kubectl debug -it api-xxx --image=busybox --target=app`。

**6. 节点侧与集群侧要分开看**

是什么：同样的 CrashLoop 也可能是节点磁盘压力、kubelet 异常或仓库不可达。

生活例子：不是店员态度差，是整条街停电了。

实际中：`kubectl describe node worker-1` 看 Pressure 条件，`kubectl top node` 看水位。

## 它是怎么工作的

排查是按阶段剪枝的过程，一旦命中证据就停止下探。

1. get 拿到 STATUS，判断属于 Pending、Waiting 还是 Running 不 Ready。
2. Pending 直接进调度分支：describe 看 FailedScheduling 的 reasons，核对 requests、nodeSelector、污点与 PVC。
3. Waiting 分支看 Events，区分 ImagePullBackOff 与 CrashLoopBackOff。
4. CrashLoopBackOff 用 logs --previous 加退出码，区分应用异常、OOMKill 与配置缺失。
5. Running 但不 Ready 只看探针相关事件与端口，不必先翻业务日志。
6. 以上都不成立，用 top 与 Node Conditions 查资源与节点健康。

```
Pod 异常
├── Pending → describe → FailedScheduling
│   ├── Insufficient cpu/memory → 调 requests 或扩节点
│   ├── affinity 或 selector 不匹配 → 改约束
│   └── unbound PVC → 查 StorageClass 与容量
├── Waiting
│   ├── ImagePullBackOff → 镜像名、tag、imagePullSecret、仓库连通性
│   └── CrashLoopBackOff → logs --previous → 退出码 137/1/143
└── Running 不 Ready → 探针路径、端口、启动耗时、initialDelaySeconds
```

## 完整示例一：最小可运行

一个必现 CrashLoop 的最小复现，用来练 SOP 前四步。

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: crash-demo
spec:
  containers:
    - name: app
      image: busybox:1.36
      command: ["sh", "-c", "echo start; exit 1"]
      resources:
        requests:
          memory: "64Mi"
          cpu: "50m"
        limits:
          memory: "64Mi"
```

```bash
kubectl apply -f crash-demo.yaml
kubectl get pod crash-demo
kubectl describe pod crash-demo | tail -20
kubectl logs crash-demo --previous
```

预期输出：get 里 STATUS 从 Running 很快变成 CrashLoopBackOff，RESTARTS 递增；describe 的 Events 出现 Back-off restarting failed container；logs --previous 打印 start。

逐段解释：command 用 sh 立即 exit 1，制造应用异常退出；logs --previous 能读到上一个实例的唯一一行输出，说明日志没丢，只是要换参数；事件里没有 OOMKilled，可以先排除内存问题。

## 完整示例二：真实项目场景

生产更常见的是 Deployment 的 Pod 全部 Running 但 0/1 Ready，此时要区分探针配错与依赖未就绪。

```yaml
apiVersion: apps/v1
kind: Deployment
metadata: {name: order-api}
spec:
  replicas: 30
  strategy: {rollingUpdate: {maxUnavailable: 0, maxSurge: 3}}
  selector: {matchLabels: {app: order-api}}
  template:
    metadata: {labels: {app: order-api}}
    spec:
      terminationGracePeriodSeconds: 45
      containers:
        - name: app
          image: registry.example.com/order-api:2.7.3
          ports: [{containerPort: 8080}]
          resources:
            requests: {cpu: "500m", memory: "768Mi"}
            limits: {cpu: "1", memory: "1Gi"}
          startupProbe:
            httpGet: {path: /actuator/health/liveness, port: 8080}
            periodSeconds: 5
            failureThreshold: 24
          readinessProbe:
            httpGet: {path: /actuator/health/readiness, port: 8080}
            periodSeconds: 5
            failureThreshold: 2
          livenessProbe:
            httpGet: {path: /actuator/health/liveness, port: 8080}
            periodSeconds: 10
            failureThreshold: 3
        - name: sidecar
          image: registry.example.com/log-agent:1.4
```

配套排查命令：

```bash
kubectl get pod -l app=order-api
kubectl describe pod order-api-7c9f-abc | grep -A10 Events
kubectl logs order-api-7c9f-abc -c app --tail=100
kubectl exec -it order-api-7c9f-abc -c app -- curl -s localhost:8080/actuator/health/readiness
kubectl top pod order-api-7c9f-abc --containers
```

预期：describe 出现 Readiness probe failed: connection refused，说明端口没起或路径写错；exec 里 curl 返回 HTTP 200 但内容为 DOWN，说明探针判的是依赖状态，应去查数据库连接与下游；top 显示内存贴着 1Gi 且 RESTARTS 有 137，说明堆上限超过 limit，需要把 -Xmx 压到 limit 的七成。

与示例一的区别：示例一是单容器、单原因、秒级复现；这里是多容器、三种探针、滚动更新加资源限制，故障面从进程退出扩展到就绪判定与资源水位，必须先用 -c 区分容器，再用 top 与退出码交叉验证。

## 版本演进与差异对比

| 时间或背景 | 关键变化 | 是否推荐 |
|---|---|---|
| 1.16 之前 | 日志只有 --container，多容器靠逐个试错 | 不再使用 |
| 1.18 | kubectl debug 进入 beta，支持临时容器与副本 Pod | 推荐 |
| 1.23 | 临时容器 GA，ephemeralContainers 稳定 | 推荐 |
| 1.24 | dockershim 移除，节点排障从 docker ps 改为 crictl ps | 必须迁移 |
| 1.27 | kubectl events 独立子命令，可排序与按类型过滤 | 推荐 |
| 1.30+ | kubectl debug 支持 profile 直接进节点 PID 与网络命名空间 | 推荐 |

旧写法与新写法对比：过去进节点靠 ssh 加 docker ps、docker logs，现在统一用 `kubectl debug node/<node> -it --image=busybox` 加 crictl；过去查事件靠 describe 文本翻找，现在用 `kubectl events --for pod/api-xxx --types=Warning` 结构化过滤。

## 常见误区与自测

误区一：Pod 一直 CrashLoop 就删掉重建。错误理解是重建能自愈。为什么错：重建只换了实例，镜像、配置、资源限制都没变，问题原样复现，旧日志还被清掉。正确理解：先看 logs --previous 与退出码定位，再改清单。

误区二：只看应用日志不看 Events。错误理解是日志没报错就说明应用没问题。为什么错：镜像拉不到、探针失败、OOMKill 都发生在容器外，日志根本不会写。正确理解：Events 优先级高于日志。

误区三：把 Running 当作可用。错误理解是 STATUS 为 Running 就说明服务正常。为什么错：READY 才是就绪探针通过的数量，0/1 时流量不会进来。正确理解：同时看 READY、Endpoints 与 Service 后端。

误区四：用 exec 进容器改文件来修复。错误理解是改完就好了。为什么错：容器重建后改动全部丢失，且与 Git 中的清单不一致，形成漂移。正确理解：改清单重新发布，临时验证只在 debug 副本上做。

## 自测/面试问题及简答

**Q1：Pod 一直 Pending，第一步做什么？**
A：describe 看 FailedScheduling，按资源不足、亲和性不匹配、PVC 未绑定三条分支走。

**Q2：CrashLoopBackOff 与 ImagePullBackOff 的本质区别？**
A：前者容器已创建但进程反复退出；后者镜像没拉下来，看镜像名、tag 与凭证。

**Q3：退出码 137 一定是 OOM 吗？**
A：不一定，137 是 SIGKILL，也可能是节点驱逐或人为 kill，要结合 reason 判断。

**Q4：怎么确认是探针把 Pod 判死而不是应用崩了？**
A：describe 有 Liveness probe failed 且容器无异常日志，exec 手动请求同一路径却成功。

**Q5：多容器 Pod 的日志怎么取？**
A：logs 加 -c 指定容器，重启过再加 --previous，可配 -f 与 --tail。

**Q6：镜像拉取失败有哪些常见原因？**
A：tag 不存在、未配 imagePullSecrets、节点访问不到仓库、镜像名拼错、仓库限流。

**Q7：节点 NotReady 时 Pod 会怎样？**
A：默认五分钟内不驱逐，超时后标记 Terminating 并在其他节点重建，受 PDB 约束。

**Q8：kubectl debug 的典型场景？**
A：镜像没有 shell 或工具、要看节点侧进程与网络、想加临时调试容器。

**Q9：一条命令找出所有异常 Pod？**
A：`kubectl get pods -A --field-selector=status.phase!=Running`，再配合 Warning 事件。

**Q10：排查完如何避免复发？**
A：把根因写进告警与发布检查单，例如内存水位告警与 startupProbe。', version = version + 1 WHERE knowledge_point_id = 1547;

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：容器与 cgroup、Pod 与容器关系、kubectl describe 的字段含义、Deployment 基本写法。

**概念地图**

```
资源限制与 QoS
├── 两个数值
│   ├── requests：调度与保障，节点按它预留
│   └── limits：运行时上限，CPU 限流、内存被杀
├── QoS 三类
│   ├── Guaranteed：每容器 requests 等于 limits
│   ├── Burstable：有 requests 但不完全相等
│   └── BestEffort：全都没写
├── 四种机制
│   ├── 调度：只看 requests，不看真实用量
│   ├── CPU：超 limit 被 CFS 限流，变慢但不死
│   ├── 内存：超 limit 被 OOMKilled，退出码 137
│   └── 驱逐：节点压力时按 QoS 与用量排序
└── 两个策略对象：LimitRange 设默认与区间，ResourceQuota 设总量
```

学完能做什么：为一个 Java 服务算出合理的 requests 与 limits，解释为什么 Pod 没超 limit 却被限流，用 LimitRange 与 ResourceQuota 管住整个命名空间。

## 一句话理解

生活化类比：requests 是你订座时报的人数，餐厅按这个给你留位；limits 是这桌最多能坐几人，超了要么被请出去（内存），要么挤着吃（CPU 限流）。

技术定义：K8s 用 requests 参与调度并映射为 cgroup 保障值，用 limits 作为 cgroup 上限；两者的填写方式决定 Pod 的 QoS 等级，进而决定节点压力时的驱逐顺序。

## 为什么需要它

不写 requests，调度器认为 Pod 不占资源，会把几十个 Pod 塞到同一节点，运行时互相抢 CPU、互相触发 OOM；写了过大的 limits，节点明明还有很多空闲，Pod 却因为单容器封顶而频繁重启。

资源声明是把“够不够用”这件事从运行时争吵提前到调度时计算：集群按 requests 记账，节点按 limits 执行，QoS 决定出事时谁先被牺牲。

## 核心概念逐个讲

**1. requests 与 limits 的分工**

是什么：requests 是调度器记账单位，也是 cgroup 的 cpu.shares 与 memory.low 依据；limits 是 cpu.max 与 memory.max，属于硬上限。

生活例子：酒店按预订人数备餐，按餐厅容量限制同时就餐。

实际中：`limits` 不写时默认继承 LimitRange 或等于 requests；`requests` 不写时容器获得最低保障，容易被挤。

**2. QoS 三类的判定规则**

是什么：所有容器都写了 requests 与 limits 且两者相等，是 Guaranteed；至少一个容器写了 requests 或 limits，是 Burstable；全部没写，是 BestEffort。

生活例子：头等舱、经济舱、站票，出问题时先请站票下车。

实际中：`kubectl get pod api-xxx -o jsonpath="{.status.qosClass}"` 直接看等级；Guaranteed 也不能免于节点整体内存耗尽。

**3. CPU 限流与内存 OOM 的本质差异**

是什么：CPU 是可压缩资源，超 limit 被 CFS 按 100ms 周期切片限流，表现为延迟升高；内存不可压缩，超 limit 直接触发 cgroup OOM，进程被 SIGKILL。

生活例子：CPU 像限速，开不快但能到；内存像行李箱，塞不下就得扔东西。

实际中：`kubectl top pod` 显示 CPU 只有 0.6 核但 limit 是 1 核，仍可能被限流，要查 `container_cpu_cfs_throttled_seconds_total`。

**4. LimitRange 管单个对象**

是什么：命名空间级策略，为没写 resources 的容器注入默认 requests/limits，并可限制单容器的上下界与 requests 与 limits 的比例。

生活例子：公司报销制度，规定单笔上限与必填项。

实际中：LimitRange 只影响创建时的准入，已运行的 Pod 不会被改写；默认值写小了会导致上线即 OOM。

**5. ResourceQuota 管总量**

是什么：限制命名空间内 requests.cpu、limits.memory、Pod 数量、PVC 容量等总和，超出直接拒绝创建。

生活例子：部门预算，不是单笔限制而是总额封顶。

实际中：设了 cpu 的 quota 后，所有 Pod 必须写 requests.cpu，否则创建被拒；配合 LimitRange 提供默认值最稳。

**6. 资源碎片与装箱**

是什么：大 Pod 需要连续的可分配额度，小 Pod 把节点切碎后，剩余总量够但凑不出一个大 Pod，表现为 Pending 而节点看似空闲。

生活例子：停车场剩三个分散车位，停不下一辆大巴。

实际中：把大内存服务单独放一个节点池，或用 topologySpreadConstraints 与节点池标签隔离规格。

## 它是怎么工作的

一条链路从提交到运行，资源在三个环节被使用。

1. 准入阶段：LimitRange 补默认值，ResourceQuota 校验总量，超限直接拒绝。
2. 调度阶段：按 requests 求和过滤节点，忽略实时用量，只看已分配的账。
3. 运行阶段：kubelet 把 requests 与 limits 写入 cgroup，CPU 用权重与上限，内存用硬上限。
4. 压力阶段：kubelet 按 QoS 与超出 requests 的程度打分，先驱逐 BestEffort 与用量远超 requests 的 Pod。

```
提交 Pod
├── 准入：LimitRange 注入默认 → ResourceQuota 校验 → 通过或拒绝
├── 调度：Σ requests ≤ Allocatable → 打分选节点
└── 运行（kubelet 写 cgroup）
    ├── CPU：shares 按 requests，max 按 limits → 超限被限流
    ├── 内存：max 按 limits → 超限 OOMKilled（137）
    └── 节点内存压力 → 按 QoS 排序驱逐
```

## 完整示例一：最小可运行

两个 Pod 对比同一条内存限制下的不同结局。

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: mem-hog
spec:
  containers:
    - name: app
      image: polinux/stress
      command: ["stress"]
      args: ["--vm", "1", "--vm-bytes", "300M", "--vm-hang", "0"]
      resources:
        requests:
          memory: "128Mi"
          cpu: "100m"
        limits:
          memory: "256Mi"
          cpu: "200m"
```

```bash
kubectl apply -f mem-hog.yaml
kubectl get pod mem-hog
kubectl describe pod mem-hog | tail -15
kubectl get pod mem-hog -o jsonpath="{.status.containerStatuses[0].lastState.terminated.reason}"
```

预期输出：STATUS 变为 OOMKilled 后进入 CrashLoopBackOff；describe 的 Last State 显示 Reason: OOMKilled、Exit Code: 137；jsonpath 输出 OOMKilled。

逐段解释：stress 申请 300M 超过 256Mi 的硬上限，cgroup 直接杀进程；requests 写 128Mi 只影响调度，不影响被杀；QoS 为 Burstable，节点压力时也会优先于 Guaranteed 被驱逐。

## 完整示例二：真实项目场景

一个 Java 服务的生产规格，配合命名空间级 LimitRange 与 ResourceQuota。

```yaml
apiVersion: v1
kind: LimitRange
metadata: {name: default-limits, namespace: prod}
spec:
  limits:
    - type: Container
      defaultRequest: {cpu: "200m", memory: "256Mi"}
      default: {cpu: "1", memory: "512Mi"}
      max: {cpu: "4", memory: "8Gi"}
---
apiVersion: v1
kind: ResourceQuota
metadata: {name: prod-quota, namespace: prod}
spec:
  hard: {requests.cpu: "40", requests.memory: "80Gi", limits.cpu: "80", limits.memory: "160Gi", pods: "200"}
---
apiVersion: apps/v1
kind: Deployment
metadata: {name: order-api, namespace: prod}
spec:
  replicas: 6
  selector: {matchLabels: {app: order-api}}
  template:
    metadata: {labels: {app: order-api}}
    spec:
      containers:
        - name: app
          image: registry.example.com/order-api:2.7.3
          env: [{name: JAVA_TOOL_OPTIONS, value: "-XX:MaxRAMPercentage=70 -XX:InitialRAMPercentage=40"}]
          resources:
            requests: {cpu: "1", memory: "1500Mi"}
            limits: {cpu: "2", memory: "2Gi"}
          readinessProbe:
            httpGet: {path: /actuator/health/readiness, port: 8080}
            periodSeconds: 5
```

```bash
kubectl -n prod describe quota prod-quota
kubectl -n prod describe limitrange default-limits
kubectl -n prod top pod -l app=order-api --containers
```

预期输出：describe quota 的 Used 与 Hard 两列显示当前占用与上限；top 显示单 Pod 内存稳定在 1.2Gi 左右，低于 2Gi 且高于 requests，说明处于 Burstable 的安全区。

与示例一的区别：示例一只验证单容器的硬上限与退出码；这里用 MaxRAMPercentage 让 JVM 感知容器 limit，避免堆外内存把总量顶破，同时用 LimitRange 兜住忘写 resources 的 Pod，用 ResourceQuota 防止某个团队把整集群额度吃光。

## 版本演进与差异对比

| 时间或背景 | 关键变化 | 是否推荐 |
|---|---|---|
| 1.12 之前 | 只有 requests/limits，无 QoS 驱逐排序的细化 | 不再使用 |
| 1.25 | cgroup v2 达到 GA，memory.max 与 cpu.max 成为主流 | 推荐 |
| 1.27 | InPlacePodVerticalScaling 进入 alpha，可就地改资源 | 观望 |
| 1.32 | 引入 Pod 级 resources，支持容器间共享额度 | 观望 |
| 1.33 | 就地垂直扩缩进入 beta 并默认开启 | 可用 |
| 1.34+ | 就地调整与 Pod 级资源继续演进，仍需配合运行时 | 按集群评估 |

旧写法与新写法对比：过去调大内存要改 Deployment 触发滚动重建，现在 beta 能力下可直接 `kubectl edit` 改 limits，由 kubelet 原地调整 cgroup；过去用 -Xmx 写死堆大小，现在用 MaxRAMPercentage 跟随 limit 变化。

## 常见误区与自测

误区一：不写 requests 也能跑。错误理解是省事且不影响功能。为什么错：调度器按零计算，节点被超卖，QoS 落到 BestEffort，压力时第一个被驱逐。正确理解：至少写 requests，关键服务写满 limits 做成 Guaranteed。

误区二：limits 越大越安全。错误理解是给足上限就不会 OOM。为什么错：limit 是单容器上限，写太大等于允许它吃掉节点内存，反而让邻居遭殃，也降低装箱率。正确理解：按压测的 P99 用量加三成余量设定。

误区三：CPU 没跑满 limit 就不会被限流。错误理解是平均值低就没问题。为什么错：CFS 按 100ms 周期配额，突发流量在周期内瞬间用完配额就会被节流。正确理解：看 throttled 指标，必要时提高 limit 或拆小周期负载。

误区四：LimitRange 能改已运行的 Pod。错误理解是加上就生效。为什么错：它只在准入时作用，已有 Pod 不受影响。正确理解：改完策略要滚动重启工作负载。

## 自测/面试问题及简答

**Q1：调度看 requests 还是 limits？**
A：只看 requests，limits 不参与调度记账。

**Q2：QoS 三类怎么判定？**
A：全部容器 requests 等于 limits 为 Guaranteed；全部未写为 BestEffort；其余为 Burstable。

**Q3：为什么内存超限是 137 而 CPU 超限只是变慢？**
A：内存不可压缩，超出 cgroup 硬上限触发 OOMKill；CPU 可压缩，由 CFS 按周期限流。

**Q4：Java 服务 limits 2Gi，堆该设多少？**
A：留出元空间、线程栈、直接内存与堆外缓存，堆通常设 limit 的六到七成，用 MaxRAMPercentage 表达。

**Q5：节点内存够但 Pod Pending 是为什么？**
A：可能是 requests 总和超 Allocatable、亲和性不满足、污点未容忍，或大规格 Pod 遇到资源碎片。

**Q6：LimitRange 与 ResourceQuota 的区别？**
A：前者管单个容器的默认值与上下界，后者管命名空间内资源总量。

**Q7：Guaranteed 的 Pod 会被驱逐吗？**
A：会，节点整体内存耗尽时仍可能被驱逐，只是排序最后。

**Q8：如何发现 CPU 被限流？**
A：看 container_cpu_cfs_throttled_seconds_total 与 throttled_periods 占比，持续偏高说明 limit 偏低。

**Q9：就地调整资源有什么限制？**
A：缩容内存通常不支持，扩容受节点剩余额度限制，且需要运行时与特性门控支持。

**Q10：如何评估 requests 该写多少？**
A：按生产压测的 P95 用量取整，再叠加二十到三十个百分点，定期用 top 与监控回看校准。', version = version + 1 WHERE knowledge_point_id = 1548;

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：HTTP 与 REST、YAML 资源清单、JWT 与证书基本概念、控制器与调和循环的直觉。

**概念地图**

```
集群架构与 API Server
├── 控制面
│   ├── kube-apiserver：唯一入口，认证 → 鉴权 → 准入 → 写 etcd
│   ├── etcd：唯一可信存储，Raft 选主与多数派提交
│   ├── kube-scheduler：为未绑定 Pod 选节点
│   └── kube-controller-manager：跑内置控制器，持续调和
├── 数据面（每个节点）
│   ├── kubelet：管 Pod 生命周期，调用 CRI
│   ├── kube-proxy：实现 Service 转发
│   └── 容器运行时：containerd 或 CRI-O
├── 通信模型
│   ├── 声明式：提交期望状态，控制器负责收敛
│   └── list-watch：先 list 建缓存，再 watch 增量
└── 扩展点：CRD 定义类型，Operator 写控制器，APF 控流
```

学完能做什么：画出一次 kubectl apply 从客户端到 etcd 再回到 Pod 运行的完整链路，解释 401、403、422、409 分别卡在哪一环，说清 Operator 与 CRD 的关系。

## 一句话理解

生活化类比：API Server 是政务大厅的唯一窗口，认证是查身份证，鉴权是查你有没有办这事的资格，准入是填表格式审核，etcd 是档案柜；scheduler 与 controller-manager 是只会盯着档案、主动补办手续的办事员。

技术定义：K8s 是围绕 etcd 中声明式状态构建的控制循环系统，所有组件只通过 API Server 读写对象，通过 list-watch 感知变化，各自把实际状态推向期望状态。

## 为什么需要它

如果每个组件都直连 etcd 并自带一套逻辑，权限、审计、版本兼容、并发冲突都会失控；如果靠人发命令启动容器，节点宕机后没人补，状态永远追不上期望。

集中式 API 加多个独立控制器，让集群具备自愈能力：任何组件挂了只影响自己那部分调和，重启后从 etcd 读回期望状态继续干活，人工只需描述想要的终态。

## 核心概念逐个讲

**1. API Server 是唯一入口**

是什么：所有读写都要经过它，它无状态、可水平扩展，前面挂负载均衡；它负责编解码、默认值填充、版本转换、校验与持久化。

生活例子：只有一扇门的档案馆，进出都要登记。

实际中：`kubectl get --raw /readyz` 探活，`/livez` 区分是否该重启，多实例时用 --etcd-servers 指向同一集群。

**2. 请求四道关：认证、鉴权、变更准入、校验准入**

是什么：认证解决你是谁，鉴权解决你能不能做，变更准入（Mutating）可改对象，校验准入（Validating）只能拒绝；全部通过才写入 etcd。

生活例子：进楼刷卡、查权限、保安帮你补填表格、主管最后签字。

实际中：401 是认证失败，403 是 RBAC 拒绝，422 多来自准入或字段校验，409 是 resourceVersion 冲突。

**3. etcd 是唯一可信源**

是什么：基于 Raft 的键值存储，写需多数派确认；只允许 API Server 直连，其他组件一律走 API。

生活例子：公证处底档，其他部门只能看复印件。

实际中：单个对象上限约 1.5MB，ConfigMap 塞大文件会写失败；etcd 延迟升高会直接拖慢整个集群的写操作。

**4. 控制器与调和循环**

是什么：控制器 watch 一类对象，比较期望与实际，执行动作后再观察，直到一致；它不关心事件历史，只关心当前状态。

生活例子：空调按设定温度反复微调，不记录每次温差。

实际中：Deployment 控制器管 ReplicaSet，ReplicaSet 管 Pod，节点控制器管 Node 心跳与驱逐。

**5. list-watch 与本地缓存**

是什么：客户端先 list 全量并记住 resourceVersion，再 watch 增量事件；断线后用该版本续传，版本过期则重新 list。

生活例子：先拿一份完整通讯录，之后只接收变更通知。

实际中：client-go 的 Informer 维护本地索引，避免每次查询都打到 API Server；大量 watch 会占用 API Server 连接与内存。

**6. CRD 与 Operator**

是什么：CRD 只是注册新的资源类型与 schema，让 API Server 能存取；Operator 是配套的自定义控制器，把运维知识写成调和逻辑。

生活例子：CRD 是新增一种表格，Operator 是专门处理这种表格的办事员。

实际中：`kubectl get crd` 看已注册类型，`kubectl explain order.shop.example.com` 看字段说明，Operator 通常用 RBAC 加 Deployment 部署。

## 它是怎么工作的

一次 apply 的完整链路。

1. kubectl 读本地清单，做客户端校验，向 API Server 发起请求。
2. API Server 认证身份，交给 RBAC 鉴权，再依次跑变更与校验准入。
3. 版本转换与默认值填充后写入 etcd，返回对象与 resourceVersion。
4. scheduler watch 到未绑定 Pod，过滤打分后写回绑定的节点。
5. 目标节点 kubelet watch 到绑定，调用 CRI 拉镜像起容器，再回写 Pod 状态。
6. 各控制器持续 watch，发现副本数或状态不符就继续调和。

```
kubectl apply
   ↓ HTTPS
API Server ── 认证 ── 鉴权 ── Mutating ── Validating ──→ etcd（多数派提交）
   ↓ watch 事件
scheduler ── 选出节点，写 spec.nodeName
   ↓ watch
kubelet ── CRI 起容器 ── 回写 status
   ↓ watch
controller-manager ── 比对期望与实际 ── 继续调和
```

## 完整示例一：最小可运行

观察声明式写入后对象上多出来的服务端字段。

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: demo-config
data:
  mode: prod
```

```bash
kubectl apply -f demo-config.yaml
kubectl get cm demo-config -o yaml
kubectl get --raw /readyz
kubectl auth can-i create pods -n default
```

预期输出：get 结果里出现 uid、resourceVersion、creationTimestamp 与 managedFields；readyz 返回 ok；auth can-i 返回 yes 或 no。

逐段解释：uid 由服务端生成，是对象终身不变的身份；resourceVersion 是乐观锁版本，更新时带上可避免覆盖；managedFields 记录谁管理哪些字段，是服务端 apply 做字段归属的基础；readyz 走的是 API Server 自身健康检查，不经过业务逻辑。

## 完整示例二：真实项目场景

用一个 CRD 加自定义控制器实现“自动为订单创建配套的 ConfigMap”，这是 Operator 的最小骨架。

```yaml
apiVersion: apiextensions.k8s.io/v1
kind: CustomResourceDefinition
metadata: {name: orders.shop.example.com}
spec:
  group: shop.example.com
  scope: Namespaced
  names: {kind: Order, plural: orders, singular: order}
  versions:
    - name: v1
      served: true
      storage: true
      schema:
        openAPIV3Schema:
          type: object
          properties:
            spec:
              type: object
              required: ["sku", "replicas"]
              properties:
                sku: {type: string}
                replicas: {type: integer, minimum: 1, maximum: 10}
---
apiVersion: v1
kind: ServiceAccount
metadata: {name: order-operator, namespace: shop}
---
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata: {name: order-operator, namespace: shop}
rules:
  - apiGroups: ["shop.example.com"]
    resources: ["orders"]
    verbs: ["get", "list", "watch"]
  - apiGroups: [""]
    resources: ["configmaps"]
    verbs: ["get", "list", "watch", "create", "update"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata: {name: order-operator, namespace: shop}
subjects: [{kind: ServiceAccount, name: order-operator, namespace: shop}]
roleRef: {kind: Role, name: order-operator, apiGroup: rbac.authorization.k8s.io}
---
apiVersion: apps/v1
kind: Deployment
metadata: {name: order-operator, namespace: shop}
spec:
  replicas: 2
  selector: {matchLabels: {app: order-operator}}
  template:
    metadata: {labels: {app: order-operator}}
    spec:
      serviceAccountName: order-operator
      containers:
        - name: operator
          image: registry.example.com/order-operator:1.2.0
          resources:
            requests: {cpu: "100m", memory: "128Mi"}
            limits: {cpu: "500m", memory: "512Mi"}
          livenessProbe:
            httpGet: {path: /healthz, port: 8080}
            periodSeconds: 10
```

```bash
kubectl apply -f order-crd.yaml
kubectl get crd orders.shop.example.com
kubectl -n shop apply -f order-sample.yaml
kubectl -n shop get orders,configmaps
```

预期输出：crd 的 ESTABLISHED 变为 True；创建 Order 后，Operator 观察到事件并生成同名 ConfigMap；把 Order 的 replicas 改成 5，ConfigMap 随之更新。

与示例一的区别：示例一只验证基础写入与元数据；这里涉及自定义类型注册、schema 校验、RBAC 最小授权、控制器身份与水平冗余。注意 schema 写错会导致整个 CRD 拒绝创建，RBAC 漏 verbs 会让 Operator 一直报 403 而不报错退出。

## 版本演进与差异对比

| 时间或背景 | 关键变化 | 是否推荐 |
|---|---|---|
| 1.16 | CRD 与 AdmissionRegistration 升到 v1，废弃 beta | 必须迁移 |
| 1.18 | 服务端 apply 进入 beta，APF 进入 beta | 推荐 |
| 1.20 | APF 达到 GA，替代旧限流参数 | 推荐 |
| 1.22 | 服务端 apply GA，字段归属进入 managedFields | 推荐 |
| 1.24 | 大量 beta API 被移除，旧清单直接报错 | 必须迁移 |
| 1.30+ | 结构化鉴权配置与 CRD 校验表达式更成熟 | 推荐 |

旧写法与新写法对比：过去用 kubectl create 加 kubectl patch 逐条改，现在统一 kubectl apply 或 `kubectl apply --server-side` 声明终态；过去 CRD 用 v1beta1 加 validation 字段，现在必须用 v1 加 openAPIV3Schema 与 CEL 规则。

## 常见误区与自测

误区一：kubelet 会直接连 etcd 读配置。错误理解是节点自己查档案。为什么错：只有 API Server 能访问 etcd，kubelet 通过 kubeconfig 走 API。正确理解：所有组件都以 API Server 为唯一入口。

误区二：API Server 是有状态的单点。错误理解是它存数据所以不能多副本。为什么错：数据在 etcd，API Server 无状态，可水平扩展并挂负载均衡。正确理解：后端 etcd 才是需要奇数副本与低延迟盘的部分。

误区三：控制器一收到事件就处理一次。错误理解是事件驱动、错过就丢。为什么错：控制器以当前状态为准反复调和，事件只是触发时机。正确理解：漏事件不影响收敛，重事件也不重复生效。

误区四：CRD 装好业务就能跑。错误理解是注册类型等于实现功能。为什么错：CRD 只定义数据结构，没有控制器就没人处理这些对象。正确理解：CRD 加 Operator 才构成完整扩展。

## 自测/面试问题及简答

**Q1：一次 kubectl apply 经过哪些环节？**
A：认证、鉴权、变更准入、校验准入、版本转换与持久化到 etcd，之后由调度器与 kubelet 接力。

**Q2：401 与 403 分别代表什么？**
A：401 是身份没通过认证，403 是身份有效但 RBAC 未授权。

**Q3：为什么 etcd 要用奇数节点？**
A：Raft 需要多数派，奇数在同样容忍故障数下成本最低，三节点可容忍一台故障。

**Q4：list-watch 中 resourceVersion 有什么用？**
A：标记进度，watch 携带它可从断点续传，版本过期时需重新 list。

**Q5：API Server 无状态，那它重启会丢数据吗？**
A：不会，数据在 etcd，重启后重新建立 watch 缓存即可。

**Q6：controller-manager 与 scheduler 的职责边界？**
A：调度器只为未绑定 Pod 选节点，其余副本数、端点、节点状态等调和由各控制器负责。

**Q7：CRD 与 Operator 的区别？**
A：CRD 定义类型与 schema，Operator 是处理该类型的控制器，封装运维逻辑。

**Q8：声明式与命令式的核心差异？**
A：命令式描述怎么做且不幂等，声明式描述终态且可重复执行收敛。

**Q9：API Server 被打爆如何保护？**
A：用 APF 按优先级与并发数分配令牌，限制大请求与列表请求，配合客户端限速与缓存。

**Q10：节点上的 kubelet 挂了会怎样？**
A：节点心跳超时后标记 NotReady，控制器在容忍期后驱逐其 Pod 并在别处重建。', version = version + 1 WHERE knowledge_point_id = 1549;

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：Pod 与容器文件系统、挂载概念、块存储与文件存储的区别、StatefulSet 基本写法。

**概念地图**

```
存储卷与 PV/PVC
├── 临时卷
│   ├── emptyDir：随 Pod 创建销毁，可作缓存与共享目录
│   └── hostPath：挂节点目录，Pod 漂移后数据留在原节点
├── 持久卷三件套
│   ├── PV：集群级存储资源，由管理员或供给者创建
│   ├── PVC：用户的申请，按容量与访问模式匹配 PV
│   └── StorageClass：模板，动态创建 PV
├── 关键字段
│   ├── accessModes：RWO、ROX、RWX、RWOP
│   ├── reclaimPolicy：Delete 与 Retain
│   └── volumeBindingMode：Immediate 与 WaitForFirstConsumer
└── 生态：CSI 驱动、快照、卷扩容、StatefulSet 的 volumeClaimTemplates
```

学完能做什么：给无状态服务选临时卷、给数据库选持久卷，写 StorageClass 与 PVC，解释为什么 PVC 一直 Pending，说清 RWO 为什么不等于只能一个 Pod 读写。

## 一句话理解

生活化类比：PV 是酒店房间，PVC 是订房单，StorageClass 是房型目录；你只写要什么房型住多久，系统按目录自动开房，退房时收拾还是保留看退房政策。

技术定义：K8s 用 PV 抽象存储资源、用 PVC 表达使用需求，二者由控制器绑定；StorageClass 描述如何动态供给，CSI 负责把云盘、NFS、分布式存储接入统一接口。

## 为什么需要它

容器文件系统随容器重建而清空，数据库、上传文件、消息队列的数据不能丢；直接挂节点目录又会让 Pod 与节点绑死，调度与故障迁移全部受阻。

PV 与 PVC 把“存储在哪、怎么给”和“我要多大、怎么用”分开：开发只声明需求，平台按 StorageClass 自动供给，迁移时由 CSI 重新挂载，应用无需改配置。

## 核心概念逐个讲

**1. emptyDir 与 hostPath 的边界**

是什么：emptyDir 在 Pod 调度后创建，Pod 删除即清理，可放缓存、临时文件或容器间共享；hostPath 挂节点路径，Pod 重建数据仍在，但换节点就看不到。

生活例子：emptyDir 是酒店房间的便签纸，退房就撕；hostPath 是把东西塞进这家酒店的前台抽屉，换酒店就找不到。

实际中：emptyDir 加 medium: Memory 可作内存盘，但计入内存用量，容易触发 OOM；hostPath 仅用于日志采集与节点级 Agent。

**2. PV 与 PVC 的解耦**

是什么：PV 描述真实存储（容量、访问模式、回收策略、后端类型），PVC 只描述需求；绑定是一对一且带 claimRef 保护。

生活例子：房源与租房合同，签了合同别人就不能再租。

实际中：`kubectl get pv,pvc` 看 STATUS 是否 Bound；PVC Pending 时 describe 看是否没有匹配的 PV 或 StorageClass 不存在。

**3. StorageClass 与动态供给**

是什么：StorageClass 声明 provisioner、参数与回收策略，PVC 指定 storageClassName 后由供给者自动建 PV，省去手工创建。

生活例子：按房型目录自动开房，不用管理员一间间分配。

实际中：`kubectl get sc` 看是否有 default 标记；`volumeBindingMode: WaitForFirstConsumer` 让 PV 等到 Pod 调度后再创建，避免跨可用区挂载失败。

**4. accessModes 的真实语义**

是什么：RWO 表示单节点读写，不是单 Pod；ROX 表示多节点只读；RWX 表示多节点读写，需要 NFS 或 CephFS 这类共享文件系统；RWOP 表示单 Pod 读写，1.29 起 GA。

生活例子：RWO 是一把只能插一个门锁的钥匙，但屋里可以进多个人。

实际中：同一节点上的多个 Pod 可以同时挂 RWO 云盘；跨节点扩容副本前必须确认存储支持 RWX，否则第二个 Pod 会卡在挂载失败。

**5. 回收策略与扩容**

是什么：Delete 在 PVC 删除后销毁后端存储，Retain 保留数据需人工处理，Recycle 已废弃；扩容需 StorageClass 开启 allowVolumeExpansion 且驱动支持。

生活例子：退房时清空房间还是封存物品，取决于政策。

实际中：生产数据库用 Retain，防止误删 PVC 连带删盘；扩容只改 PVC 的 requests.storage，文件系统在线扩容由 kubelet 完成。

**6. StatefulSet 与 CSI**

是什么：volumeClaimTemplates 为每个副本生成独立 PVC，命名带序号，Pod 重建后仍挂回原盘；CSI 是容器存储接口标准，树内插件已逐步外置。

生活例子：每个员工固定工位与抽屉，换班次也不换位置。

实际中：`kubectl get pvc` 看到 data-mysql-0 这类名字；缩容到 0 不会删除 PVC，需要手工清理。

## 它是怎么工作的

从提交 PVC 到容器看到目录。

1. PVC 创建后进入 Pending，等待匹配的 PV 或可用的 StorageClass。
2. 静态供给时控制器按容量与访问模式找 PV 并绑定；动态供给时调用 provisioner 建后端存储与 PV。
3. 若为 WaitForFirstConsumer，绑定推迟到 Pod 调度，调度器把可用区纳入打分。
4. kubelet 在节点上执行挂载，CSI Node 插件把设备格式化并挂到 Pod 目录。
5. 容器启动后看到的是普通目录；Pod 删除时卷按 reclaimPolicy 处理。

```
PVC 创建（Pending）
   ├── 有匹配 PV → 静态绑定
   └── 有 StorageClass → provisioner 建盘 → 生成 PV → 绑定
        ↓（WaitForFirstConsumer 时等调度）
Pod 调度到节点
   ↓
CSI Node 插件：attach → format → mount
   ↓
容器内可见目录
   ↓ Pod 删除
reclaimPolicy：Delete 销毁 / Retain 保留
```

## 完整示例一：最小可运行

一个 Pod 同时使用临时卷与节点目录，观察生命周期差异。

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: volume-demo
spec:
  containers:
    - name: app
      image: busybox:1.36
      command: ["sh", "-c", "echo hello > /cache/a.txt; echo node > /host/b.txt; sleep 3600"]
      volumeMounts:
        - name: cache
          mountPath: /cache
        - name: host
          mountPath: /host
  volumes:
    - name: cache
      emptyDir: {}
    - name: host
      hostPath:
        path: /var/tmp/k8s-demo
        type: DirectoryOrCreate
```

```bash
kubectl apply -f volume-demo.yaml
kubectl exec volume-demo -- ls -l /cache /host
kubectl delete pod volume-demo
kubectl apply -f volume-demo.yaml
kubectl exec volume-demo -- ls /cache
```

预期输出：第一次 exec 两个目录都有文件；删除重建后 /cache 为空，/host 里 b.txt 仍在。

逐段解释：emptyDir 随 Pod 生命周期创建与销毁，适合缓存与容器间共享；hostPath 把数据留在节点磁盘上，重建后还能读到，但 Pod 换节点就读不到，因此不能用于需要漂移的业务数据。

## 完整示例二：真实项目场景

一个有状态服务的持久化方案：StorageClass 加 PVC 加 Deployment 加 PDB 加 initContainer 权限修复。

```yaml
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata: {name: fast-ssd}
provisioner: disk.csi.cloud.example.com
parameters: {type: ssd, zone: cn-east-1a}
reclaimPolicy: Retain
allowVolumeExpansion: true
volumeBindingMode: WaitForFirstConsumer
---
apiVersion: v1
kind: PersistentVolumeClaim
metadata: {name: upload-data, namespace: prod}
spec:
  accessModes: ["ReadWriteOnce"]
  storageClassName: fast-ssd
  resources: {requests: {storage: 200Gi}}
---
apiVersion: apps/v1
kind: Deployment
metadata: {name: upload-api, namespace: prod}
spec:
  replicas: 3
  selector: {matchLabels: {app: upload-api}}
  template:
    metadata: {labels: {app: upload-api}}
    spec:
      securityContext: {fsGroup: 1000}
      initContainers:
        - name: fix-perm
          image: busybox:1.36
          command: ["sh", "-c", "chown -R 1000:1000 /data"]
          volumeMounts: [{name: data, mountPath: /data}]
      containers:
        - name: app
          image: registry.example.com/upload-api:3.1.4
          volumeMounts: [{name: data, mountPath: /data}]
          resources:
            requests: {cpu: "500m", memory: "512Mi"}
            limits: {cpu: "1", memory: "1Gi"}
---
apiVersion: policy/v1
kind: PodDisruptionBudget
metadata: {name: upload-api, namespace: prod}
spec:
  minAvailable: 2
  selector: {matchLabels: {app: upload-api}}
```

```bash
kubectl -n prod get sc fast-ssd
kubectl -n prod get pvc upload-data -w
kubectl -n prod describe pvc upload-data | tail -15
kubectl -n prod exec deploy/upload-api -- df -h /data
```

预期输出：PVC 先 Pending，Pod 调度后变为 Bound，VOLUME 列显示动态生成的 PV 名；describe 的 Events 显示 provisioning succeeded 与 attach succeeded。

与示例一的区别：示例一只演示临时卷与节点卷；这里引入动态供给、可用区绑定、数据保留与权限治理。三个副本共用同一 RWO 盘只在同一节点可行，跨节点必须改用 RWX 存储或每副本独立 PVC，这一点是上线前最容易踩的坑。

## 版本演进与差异对比

| 时间或背景 | 关键变化 | 是否推荐 |
|---|---|---|
| 1.13 | CSI 达到 GA，开始替代树内驱动 | 推荐 |
| 1.20 起 | 树内存储插件陆续废弃并外置 | 必须迁移 |
| 1.24 | 卷扩容 GA，前提是驱动支持与 SC 开启 | 推荐 |
| 1.23 | 通用临时卷 GA，按 Pod 生命周期自动创建 PVC | 推荐 |
| 1.29 | ReadWriteOncePod 达到 GA，单 Pod 强约束 | 推荐 |
| 1.30+ | CSI 迁移基本完成，快照与克隆成为常规能力 | 推荐 |

旧写法与新写法对比：过去手写 PV 加 hostPath 或 NFS 直接挂，现在用 StorageClass 动态供给；过去靠 ReadWriteOnce 猜语义，现在需要单 Pod 独占时显式用 ReadWriteOncePod。

## 常见误区与自测

误区一：RWO 表示只能一个 Pod 挂载。错误理解是单 Pod 独占。为什么错：RWO 约束的是节点，同节点多 Pod 可以同时挂。正确理解：要单 Pod 独占请用 RWOP。

误区二：删除 Pod 数据就没了。错误理解是卷跟着 Pod 走。为什么错：PVC 与 PV 独立于 Pod 生命周期，只有 reclaimPolicy 为 Delete 且删了 PVC 才会销毁后端。正确理解：区分临时卷与持久卷，删前确认回收策略。

误区三：StorageClass 改了参数会影响已存在的卷。错误理解是改完所有盘都变。为什么错：参数只在供给新 PV 时生效，已有 PV 不再回读。正确理解：已有卷要改规格需走驱动支持的扩容或迁移。

误区四：hostPath 可以用来存业务数据。错误理解是本地盘快又省钱。为什么错：Pod 重建可能调度到别的节点，数据不可达，且没有容量与配额约束。正确理解：只用于节点级 Agent 与日志目录，业务数据走 PV。

## 自测/面试问题及简答

**Q1：PV 与 PVC 的关系？**
A：PV 是存储资源，PVC 是申请，二者一对一绑定，由控制器完成匹配。

**Q2：PVC 一直 Pending 的常见原因？**
A：没有匹配的 PV、storageClassName 不存在、容量或访问模式不满足、WaitForFirstConsumer 时 Pod 无法调度。

**Q3：RWO、ROX、RWX、RWOP 的区别？**
A：分别对应单节点读写、多节点只读、多节点读写、单 Pod 读写。

**Q4：Delete 与 Retain 怎么选？**
A：无状态或可重建数据用 Delete，数据库与关键文件用 Retain，防止误删连带销毁后端。

**Q5：WaitForFirstConsumer 解决什么问题？**
A：避免 PV 先建在 A 可用区而 Pod 被调度到 B 可用区，导致挂载失败。

**Q6：emptyDir 的 Memory 模式有什么风险？**
A：占用节点内存并计入容器用量，写满会触发 OOM 或驱逐。

**Q7：StatefulSet 的 PVC 会随缩容删除吗？**
A：不会，PVC 保留，需要人工确认后清理，这正好保护了数据。

**Q8：卷扩容的步骤？**
A：确认驱动支持且 StorageClass 开启 allowVolumeExpansion，再改 PVC 的 requests.storage，等待文件系统在线扩容完成。

**Q9：CSI 解决了什么问题？**
A：把存储接入标准化为接口，厂商实现驱动即可，无需把代码合进 K8s 主仓库。

**Q10：多个副本要共享上传目录怎么选存储？**
A：选支持 RWX 的 NFS、CephFS 或对象存储网关，RWO 块设备不适合跨节点共享。', version = version + 1 WHERE knowledge_point_id = 1550;

UPDATE knowledge_card SET content = '## 零基础导读

前置知识：命名空间、ServiceAccount 概念、Linux 用户与文件权限、TCP 与端口、命名空间标签选择器。

**概念地图**

```
集群安全三件事
├── 能不能调 API
│   ├── Role：命名空间内的权限集合
│   ├── ClusterRole：集群级或跨命名空间复用
│   ├── RoleBinding：把 Role 授予主体
│   └── ClusterRoleBinding：集群范围授权
├── 数据怎么放
│   ├── Secret：仅 base64 编码，不是加密
│   ├── 加密静态数据：EncryptionConfiguration
│   └── 外部方案：SealedSecret 与外部密钥管理
├── 流量能不能通
│   ├── NetworkPolicy：默认全通，加了策略才隔离
│   ├── 默认拒绝：先 deny all 再按需放行
│   └── 依赖 CNI 支持，否则策略不生效
└── 容器怎么跑
    ├── securityContext：非 root、只读根、丢能力
    └── Pod Security Admission：替代 PSP 的三档标准
```

学完能做什么：为一个服务写最小 RBAC，判断 Secret 是否真的安全，配出默认拒绝加白名单的 NetworkPolicy，用 PSA 与 securityContext 收紧容器权限。

## 一句话理解

生活化类比：RBAC 是门禁卡权限表，ServiceAccount 是员工工牌，Secret 是写着密码的便签（只是装进信封，不是保险箱），NetworkPolicy 是楼层之间的门禁，默认全开，装了门禁才按名单放行。

技术定义：K8s 安全由认证、授权、数据保护、网络隔离与容器运行时约束共同组成，分别由 RBAC、Secret 与加密配置、NetworkPolicy、securityContext 与 PSA 落地。

## 为什么需要它

默认配置下，Pod 里的进程拿着自动挂载的 ServiceAccount token 就能调 API，任何 Pod 都能访问任何 Pod，镜像以 root 运行且根文件系统可写，一旦某个服务被攻破，横向移动几乎无阻力。

安全的目标不是把所有东西锁死，而是把权限收窄到刚好够用：服务只能读写自己需要的资源，只能与声明的对端通信，密钥不以明文落在镜像与 Git 里。

## 核心概念逐个讲

**1. RBAC 四个对象**

是什么：Role 与 ClusterRole 定义对哪些资源做哪些动作，Binding 把角色授予 User、Group 或 ServiceAccount。

生活例子：岗位职责说明书加任命书，缺一个都不生效。

实际中：`kubectl auth can-i list pods --as=system:serviceaccount:prod:order-sa -n prod` 可快速验证。

**2. ServiceAccount 与 Token**

是什么：Pod 的身份；1.24 起不再自动创建长期 Secret，改用有有效期与受众限制的投影 token。

生活例子：临时工牌，过期自动失效，丢在外面的风险小。

实际中：不需要调 API 的 Pod 设 `automountServiceAccountToken: false`。

**3. Secret 不是加密**

是什么：Secret 只是 base64 编码，能 get secrets 的人都能解出明文。

生活例子：密码装进信封再放进没锁的抽屉。

实际中：`kubectl get secret db -o jsonpath="{.data.password}" | base64 -d` 就能还原，靠 etcd 加密与最小权限兜底。

**4. NetworkPolicy 的默认语义**

是什么：默认全通；一旦 Pod 被选中且策略声明了方向，该方向转为白名单。

生活例子：大楼本来所有门都开着，装了门禁后只认名单。

实际中：先建 podSelector 为空的 deny all，再逐条放行；Flannel 默认不支持，需 Calico 或 Cilium。

**5. securityContext 与 PSA**

是什么：securityContext 控制非 root、只读根、禁止提权与能力集；PSA 用命名空间标签 enforce 三档标准。

生活例子：员工手册规定必须戴工牌、不能自带设备。

实际中：`pod-security.kubernetes.io/enforce: restricted` 不合规直接拒绝；PSP 已在 1.25 移除。

**6. 镜像与供应链**

是什么：固定 digest、私有仓库凭证、只允许可信仓库、定期扫描，都属于安全边界。

生活例子：只从指定供应商进货，并核对批次号。

实际中：用 `image: repo/app@sha256:...` 锁定内容，准入策略拒绝 latest 与未签名镜像。

## 它是怎么工作的

一次被拒绝的请求与一次被放行的流量，走的都是同一条判定链。

1. 请求带 ServiceAccount token 到 API Server，认证阶段确认身份为对应 SA。
2. 鉴权阶段把请求的资源与动词和 RoleBinding 聚合出的规则比对，不匹配即 403。
3. 准入阶段检查 PSA 标签与安全上下文，不合规直接拒绝创建。
4. Pod 启动后，kubelet 按 securityContext 设置用户、能力与只读根。
5. 数据包进出时，CNI 按选中该 Pod 的策略逐条匹配，没有匹配规则就丢弃。

```
请求 / 流量
├── API 请求：token 认证 → RBAC 鉴权 → PSA 准入 → 写入
└── 网络流量：进入 Pod 网卡
    ├── 有策略选中该 Pod？否 → 放行
    └── 是 → 匹配 ingress 规则
        ├── 命中 from 中的 namespaceSelector 与 podSelector → 放行
        └── 未命中 → 丢弃
```

## 完整示例一：最小可运行

一个只能读本命名空间 Pod 与 ConfigMap 的身份，并验证权限边界。

```yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: reader-sa
  namespace: demo
---
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: pod-reader
  namespace: demo
rules:
  - apiGroups: [""]
    resources: ["pods", "configmaps"]
    verbs: ["get", "list", "watch"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: pod-reader-binding
  namespace: demo
subjects:
  - kind: ServiceAccount
    name: reader-sa
    namespace: demo
roleRef:
  kind: Role
  name: pod-reader
  apiGroup: rbac.authorization.k8s.io
```

```bash
kubectl -n demo apply -f reader.yaml
kubectl auth can-i list pods -n demo --as=system:serviceaccount:demo:reader-sa
kubectl auth can-i delete pods -n demo --as=system:serviceaccount:demo:reader-sa
kubectl auth can-i list pods -n default --as=system:serviceaccount:demo:reader-sa
```

预期输出：第一条 yes，第二条 no，第三条 no。

逐段解释：Role 只给了 get、list、watch，没有 delete 所以第二条被拒；RoleBinding 的作用范围限于 demo 命名空间，跨命名空间访问 default 自然为 no；`--as` 是模拟身份，不产生真实凭证，适合上线前自检。

## 完整示例二：真实项目场景

承接示例一的最小 RBAC，再加默认拒绝的流量策略与 PSA 安全上下文。

```yaml
apiVersion: v1
kind: Namespace
metadata:
  name: prod
  labels: {pod-security.kubernetes.io/enforce: restricted}
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: default-deny, namespace: prod}
spec:
  podSelector: {}
  policyTypes: ["Ingress", "Egress"]
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: allow-order, namespace: prod}
spec:
  podSelector: {matchLabels: {app: order-api}}
  policyTypes: ["Ingress", "Egress"]
  ingress:
    - from: [{namespaceSelector: {matchLabels: {kubernetes.io/metadata.name: ingress-nginx}}}]
      ports: [{protocol: TCP, port: 8080}]
  egress:
    - to: [{namespaceSelector: {matchLabels: {kubernetes.io/metadata.name: db}}}]
      ports: [{protocol: TCP, port: 3306}]
    - to: [{namespaceSelector: {}}]
      ports: [{protocol: UDP, port: 53}]
---
apiVersion: apps/v1
kind: Deployment
metadata: {name: order-api, namespace: prod}
spec:
  replicas: 3
  selector: {matchLabels: {app: order-api}}
  template:
    metadata: {labels: {app: order-api}}
    spec:
      serviceAccountName: order-sa
      securityContext: {runAsNonRoot: true, runAsUser: 10001, seccompProfile: {type: RuntimeDefault}}
      containers:
        - name: app
          image: registry.example.com/order-api:2.7.3
          securityContext: {allowPrivilegeEscalation: false, readOnlyRootFilesystem: true, capabilities: {drop: ["ALL"]}}
          volumeMounts: [{name: tmp, mountPath: /tmp}]
          resources:
            requests: {cpu: "500m", memory: "768Mi"}
            limits: {cpu: "1", memory: "1Gi"}
      volumes: [{name: tmp, emptyDir: {}}]
```

```bash
kubectl -n prod get networkpolicy
kubectl -n prod auth can-i get configmaps --as=system:serviceaccount:prod:order-sa
kubectl -n prod describe pod -l app=order-api | grep -i seccomp
kubectl -n prod exec deploy/order-api -- wget -qO- --timeout=3 http://other-svc
```

预期输出：auth can-i 为 yes 但只能取 order-config 这一个对象；describe 显示 seccomp 为 RuntimeDefault；最后一条访问未放行的服务超时，证明默认拒绝生效。

与示例一的区别：示例一只演示读权限与命名空间边界；这里叠加了资源级限制、关闭自动挂载 token、静态数据与流量隔离、非 root 与只读根。注意 NetworkPolicy 依赖 CNI 实现，策略写完必须用实际请求验证，否则容易误以为已隔离。

## 版本演进与差异对比

| 时间或背景 | 关键变化 | 是否推荐 |
|---|---|---|
| 1.8 | NetworkPolicy 升到 networking.k8s.io/v1 | 推荐 |
| 1.21 | PodSecurityPolicy 废弃，开始迁移到 PSA | 必须迁移 |
| 1.23 | PSA 进入 beta，三档标准可用 | 推荐 |
| 1.24 | ServiceAccount 不再自动创建长期 Secret | 必须迁移 |
| 1.25 | PSP 被移除，PSA 达到 GA | 必须迁移 |
| 1.30+ | 结构化鉴权配置与细粒度授权继续完善 | 推荐 |

旧写法与新写法对比：过去用 PSP 加 RBAC 控制 Pod 规格，现在用命名空间标签加 PSA；过去从挂载的 Secret 里读长期 token，现在用 TokenRequest 投影卷拿短期凭证；过去把所有服务塞进 default 命名空间共用一个 SA，现在按命名空间与工作负载拆分 SA 与 Role。

## 常见误区与自测

误区一：Secret 是加密存储。错误理解是存进去就安全了。为什么错：它只是 base64，能读 Secret 的人就能解出明文。正确理解：靠 etcd 加密、最小权限与外部密钥管理，而不是靠编码。

误区二：ClusterRoleBinding 只授予本命名空间。错误理解是名字带 Cluster 只是复用方便。为什么错：ClusterRoleBinding 是集群范围的，会作用于所有命名空间。正确理解：只在本命名空间授权时用 RoleBinding 引用 ClusterRole。

误区三：加了 NetworkPolicy 就自动隔离。错误理解是写了策略流量就断。为什么错：策略需要 CNI 支持，且只对选中的 Pod 生效，未选中的仍然全通。正确理解：先 deny all 覆盖全命名空间，再逐条放行并实测。

误区四：runAsNonRoot 写了就安全。错误理解是声明即生效。为什么错：镜像里进程若已是 root，容器会直接启动失败；只读根还需为日志与临时文件准备挂载点。正确理解：镜像本身以非 root 构建，并配合只读根与空目录挂载。

## 自测/面试问题及简答

**Q1：Role 与 ClusterRole 的区别？**
A：Role 只在命名空间内生效，ClusterRole 是集群级或可复用的权限集合。

**Q2：RoleBinding 能引用 ClusterRole 吗？**
A：能，权限只在该 Binding 所在命名空间内生效。

**Q3：ServiceAccount 和 User 的区别？**
A：前者是 Pod 的身份，token 由集群自动挂载；后者是集群外身份，靠证书或 OIDC 提供。

**Q4：Secret 与 ConfigMap 的安全差异？**
A：Secret 在存储与传输上有特殊处理，但内容仍是 base64，不是加密。

**Q5：NetworkPolicy 默认行为？**
A：默认全部放行，只有被选中且声明了方向的 Pod 才转为白名单。

**Q6：如何实现默认拒绝？**
A：建 podSelector 为空、policyTypes 含 Ingress 与 Egress 的策略，再按需放行。

**Q7：PSP 为什么被移除？**
A：授权与准入耦合、难以渐进落地，PSA 用命名空间标签分档更简单。

**Q8：如何防止 Pod 拿到 API 权限？**
A：设 automountServiceAccountToken 为 false，确需调用时用最小 Role 加短期 token。

**Q9：restricted 档位的主要要求？**
A：非 root、禁止提权、丢弃全部能力、RuntimeDefault 以上 seccomp、只读根。

**Q10：如何验证安全策略真的生效？**
A：用 auth can-i 验证授权，用实际请求验证隔离，用不合规清单验证 PSA 拒绝。', version = version + 1 WHERE knowledge_point_id = 1551;
