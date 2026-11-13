-- V24: 新增领域 78（DDD 领域驱动设计），解决复杂业务建模
INSERT INTO knowledge_domain (id, name, tech_stack, sort_order) VALUES
(78, 'DDD 领域驱动设计', 'java', 78);

INSERT INTO knowledge_point (id, domain_id, parent_id, name, difficulty, frequency, description) VALUES
(1522, 78, 0, 'DDD 战略设计：限界上下文与上下文映射', 5, 5, '划清业务边界、避免大泥球、团队协作对齐'),
(1523, 78, 0, 'DDD 战术设计：实体、值对象、聚合根', 4, 5, '建模核心概念、不可变值对象、聚合一致性边界'),
(1524, 78, 0, '领域服务、应用服务与领域事件', 4, 4, '三种服务定位、事件驱动解耦、Spring Event 实现'),
(1525, 78, 0, 'DDD 在分布式系统中的落地', 5, 5, '微服务拆分、跨上下文调用、分布式事务替代方案'),
(1526, 78, 0, 'CQRS、ES 与 DDD 联合使用', 4, 4, '读写分离、事件溯源、Event Sourcing 实现'),
(1527, 78, 0, 'DDD 落地反模式与避坑', 4, 4, '伪 DDD、贫血模型、过度设计、中小型项目何时用 DDD');

INSERT INTO knowledge_card (knowledge_point_id, title, content, source_ref) VALUES
(1522, 'DDD 战略设计：限界上下文才是核心', '## 为什么需要限界上下文
没有限界上下文的系统就是“大泥球”（Big Ball of Mud）——所有代码揉在一起，改一个功能牵一发而动全身，没人敢改。限界上下文（Bounded Context）的核心价值：**把大业务切成多个独立、自治的小块，每个块有自己的模型、自己的语言、自己的团队**。

## 限界上下文 vs 微服务
很多人混淆两者。限界上下文是**业务概念**（模型边界），微服务是**部署形态**。一个限界上下文可以实现为：
- 一个单体应用内的一个模块（早期）。
- 一个独立微服务（中期）。
- 多个微服务（后期，上下文进一步拆分）。

战略设计产出的核心是**上下文映射图**（Context Map），描述限界上下文之间的关系：
| 关系模式 | 说明 | 典型场景 |
|---|---|---|
| 共享内核（Shared Kernel） | 两个上下文共享一小块代码 | 订单和支付共享金额计算工具类 |
| 客户-供应商（Customer-Supplier） | 上游供应，下游消费，下游需求向上游反馈 | 商品中心提供商品数据给订单中心 |
| 遵奉者（Conformist） | 下游只能遵从上游模型，没法改 | 接入外部支付渠道 |
| 防腐层（Anticorruption Layer, ACL） | 在两个模型间加一层转换适配器 | 老系统（数据库模型）→ 新系统（DDD 模型） |
| 开放主机服务（Open Host Service） | 上游通过标准协议暴露服务 | 用户中心提供 OpenID Connect 登录 |
| 发布-订阅（Published Language） | 通过消息/事件异步解耦 | 订单创建事件 → 物流、库存、积分各自响应 |

## 划边界的方法
- **事件风暴（Event Storming）**：拉业务方 + 技术方一起，把业务中所有“发生了什么”事件列出来，按时间排列，聚类出领域边界。
- **统一语言（Ubiquitous Language）**：限界上下文内的代码、表结构、API、文档都用业务方的语言，**不要用技术术语**。比如订单领域里不要叫 User，要叫 Customer。
- **一个团队负责一个限界上下文**：康威定律——“组织结构决定系统架构”。反过来，让一个小团队（5-9 人）负责一个限界上下文，他们自然会把边界守住。

## 实践案例：电商系统
```
限界上下文         团队            核心模型
─────────────────────────────────────────────
商品中心           商品团队         Product、Category、Sku
订单中心           交易团队         Order、OrderItem、Payment
库存中心           供应链团队       Stock、Warehouse、Reservation
支付中心           支付团队         Payment、Refund、Transaction
用户中心           用户团队         Customer、Address、Preference
营销中心           运营团队         Coupon、Promotion、Campaign
```
每个上下文都有自己的模型，Order 里的 ProductId 只是个引用，不需要完整 Product 对象——**边界就是不让你跨边界直接操作别人的模型**。

## 面试易错点
1. 限界上下文和微服务的关系：先划业务边界（限界上下文），再决定部署形态（微服务或模块），反过来就变成“为了拆服务而拆业务”。
2. 防腐层 ACL 非常重要——对接老系统或外部系统时，不要让脏模型污染你的领域模型，用 ACL 做隔离转换。
3. 共享内核不是“大家一起改”——共享内核的修改必须和所有消费者团队协商，否则就是定时炸弹。', '《领域驱动设计》Eric Evans、阿里云开发者社区 DDD 落地、SegmentFault 战略设计实践'),

(1523, 'DDD 战术设计：实体、值对象、聚合根', '## 四种核心概念
| 概念 | 特征 | 可变性 | 示例 |
|---|---|---|---|
| **实体（Entity）** | 有唯一 ID，生命周期可追踪 | 可变 | Order（订单号 O20240101001）、User（用户 ID） |
| **值对象（Value Object）** | 没有 ID，靠属性值判断相等 | 不可变 | Money（100 元、人民币）、Address（北京朝阳区XX路XX号） |
| **聚合根（Aggregate Root）** | 聚合的入口和边界，唯一对外暴露的根 | 可变 | Order（Order 是聚合根，OrderItem 是内部实体） |
| **领域服务（Domain Service）** | 不适合放在实体/值对象里的业务逻辑 | 无状态 | TransferService（跨账户转账逻辑） |

## 值对象为什么不可变
值对象没有 ID，两个 Money(100, "CNY") 就是相等的——这意味着一旦创建就不能改。好处：
- 天然线程安全。
- 可以安全地在方法间传递。
- 可以放心地缓存和复用。
```java
// ✅ 好的值对象：不可变
public record Money(BigDecimal amount, Currency currency) {
    public Money add(Money other) {
        return new Money(this.amount.add(other.amount), this.currency);  // 返回新对象
    }
}

// ❌ 坏的值对象：可变
public class Money {
    private BigDecimal amount;
    public void setAmount(BigDecimal amount) { this.amount = amount; }  // 破坏不可变性
}
```

## 聚合根与一致性边界
**聚合是一组相关实体和值对象的集合**，聚合根是聚合的唯一入口。核心规则：
- **外部只能通过聚合根访问内部对象**——不能直接 OrderRepository.updateOrderItem()。
- **一个聚合内的修改必须事务性一致**——修改 Order 状态和 OrderItem 数量必须在一个事务里。
- **聚合之间通过 ID 引用**——Order 里有 customerId，但不持有 Customer 对象。
- **一个事务只修改一个聚合根**——这是事务边界的最自然粒度。

```java
// ✅ 正确：通过聚合根操作
public class Order {
    private List<OrderItem> items;

    public void addItem(Sku sku, int count) {
        this.items.add(new OrderItem(sku, count));   // 内部操作
        if (this.items.size() > MAX_ITEMS) {
            throw new DomainException("订单商品不能超过" + MAX_ITEMS + "项");
        }
    }
}

// ❌ 错误：外部直接操作内部对象
order.getItems().add(item);  // 绕过聚合根，业务校验可能被跳过
```

## 领域模型 vs 贫血模型
- **贫血模型**：只有 getter/setter，业务逻辑全在 Service 里，**反模式**——对象变成了数据袋子，业务规则散落在各处。
- **充血模型**：实体和值对象内部封装业务逻辑，Service 只编排调用，是 **DDD 的目标**。

## 面试易错点
1. 别把所有实体都搞成聚合根——**聚合根是少数**，一个限界上下文可能只有 2-3 个聚合根。聚合根太多 = 没有边界。
2. 值对象用 Java record 实现最方便（Java 16+），自动生成不可变性、equals、hashCode。
3. 聚合之间只能通过 ID 引用 = 不做 JOIN 查询？不是——DAO 层可以 JOIN 多个表，**领域对象层面**不做关联。', '《领域驱动设计》实现篇、SegmentFault DDD 应用服务设计、掘金 DDD 实战'),

(1524, '领域服务、应用服务与领域事件', '## 三种服务的定位
| 类型 | 定位 | 放什么 | 不放什么 |
|---|---|---|---|
| **应用服务（Application Service）** | 用例编排层（业务流程导演） | 事务控制、DTO 转换、权限校验、调用领域对象 + 基础设施 | 业务规则 |
| **领域服务（Domain Service）** | 领域逻辑层（业务规则执行） | 不属于任何实体或值对象的业务逻辑 | 事务管理、IO |
| **基础设施服务（Infrastructure Service）** | 技术支撑层 | Repository 实现、MQ、外部 API 调用 | 领域知识 |

## 为什么需要领域服务
有些业务逻辑不属于任何实体：转账需要同时操作两个 Account（都是实体），那“转账”这个逻辑放哪？
```java
// ❌ 放在 Account 上：账户不应该知道转账给别人
accountA.transferTo(accountB, money);  // 哪个账户扣钱哪个加钱？

// ✅ 放在 TransferService（领域服务）
transferService.transfer(accountA, accountB, money);
// TransferService 知道完整的转账规则：余额充足、不跨行、手续费...
```

## 领域事件（Domain Event）
领域事件是**限界上下文内发生的有业务意义的事实**，用过去时态命名：OrderPlaced（已下单）、PaymentSucceeded（支付成功）、StockReserved（库存已预留）。

### 价值
- **解耦**：下单成功后，订单领域不直接调用积分服务、短信服务、物流服务——而是发布 OrderPlaced 事件，各领域自己订阅。
- **审计追踪**：事件天然带时间戳，构成完整的业务时间线。
- **CQRS 基础**：事件溯源需要完整的事件流。

### Spring Event 实现
```java
// 1. 定义事件（不可变，用 record）
public record OrderPlacedEvent(
    Long orderId,
    Long customerId,
    List<Long> skuIds,
    Money totalAmount
) {}

// 2. 在聚合根里发布事件（通过 ApplicationEventPublisher）
public class Order {
    private final ApplicationEventPublisher eventPublisher;

    public void confirm() {
        this.status = OrderStatus.CONFIRMED;
        // 发布事件
        eventPublisher.publishEvent(new OrderPlacedEvent(
            this.id, this.customerId, this.items.stream().map(i -> i.skuId).toList(), this.totalAmount
        ));
    }
}

// 3. 监听者（不同限界上下文各自处理）
@Component
public class PointsListener {
    @EventListener
    public void onOrderPlaced(OrderPlacedEvent event) {
        pointsService.add(event.customerId(), event.totalAmount().multiply(new BigDecimal("0.01")));
    }
}
```

### 与 MQ 的区别
Spring Event 是同步（默认）、进程内的，适合单应用内解耦；跨限界上下文/跨服务的事件用 RocketMQ/Kafka。**同一个事件可以同时用 Spring Event + MQ**——本地监听者快速响应，远程消费者靠 MQ 推送。

## 面试易错点
1. 领域事件命名用**过去时态**（OrderPlaced 不是 OrderPlace），因为它描述的是“已经发生了的事实”。
2. 应用服务负责事务，领域服务不负责——`@Transactional` 标注在 Application Service 上，Domain Service 方法不要加。
3. 不要滥用领域事件——简单的 CRUD 内部调用就行，领域事件用于**跨聚合或跨上下文**的解耦场景。', 'Spring Event 官方文档、SegmentFault DDD 应用服务、掘金 DDD 事件驱动'),

(1525, 'DDD 在分布式系统中的落地', '## 微服务 = 限界上下文的部署
DDD 战略设计产出的限界上下文图，就是微服务拆分的蓝图：
- 一个限界上下文 → 一个微服务（理想情况）。
- 大的限界上下文可拆成多个微服务（按子域继续切分）。
- 共享内核 → 独立的 Shared Library 或平台服务。

## 跨限界上下文调用
| 场景 | 方案 | 优缺点 |
|---|---|---|
| **同步查询**（订单服务需要商品名展示） | Open Feign + HTTP/2 或 Dubbo RPC | 优点：简单；缺点：强依赖、下游挂了上游也挂 |
| **异步解耦**（订单创建 → 物流发货） | RocketMQ/Kafka | 优点：解耦、削峰；缺点：最终一致、消息可能重复或丢失 |
| **数据复制**（订单需要用户部分信息做查询） | 事件 + Materialized View（物化视图） | 优点：查询本地完成、无跨服务依赖；缺点：数据有延迟 |

## 分布式事务的替代方案
DDD 天然不推荐用 2PC 跨服务搞分布式事务——**每个限界上下文内部保证一致性，跨上下文用最终一致性**。
```
下单流程（实际执行顺序）：
① 订单服务：创建订单（PENDING）→ 本地事务提交
② 订单服务：发布 OrderCreated 事件
③ 库存服务：订阅事件 → 预留库存 → 成功则发布 StockReserved 事件，失败则发布 StockReservedFailed 事件
④ 订单服务：订阅 StockReserved → 订单状态变 CONFIRMED；订阅 StockReservedFailed → 订单状态变 CANCELLED
⑤ 支付服务：订阅 OrderConfirmed → 创建支付单
```
每一步都是**单服务单事务**，不存在跨服务的大事务。这就是 SAGA 模式——每个步骤有对应的补偿操作。

## 数据复制的典型模式
**Materialized View 模式**：服务 A 需要服务 B 的数据做查询，但不想每次都 RPC。解决方案：
1. B 发布数据变更事件（如 ProductPriceChanged）。
2. A 订阅事件，把需要的字段存到本地表（或 Elasticsearch 索引）。
3. 查询直接查本地，无需 RPC。
4. 如果 A 消费事件失败，要有重放机制从 B 或 Binlog 补数据。

## 面试深挖
- **限界上下文 ID（BCID）贯穿请求链路**：类似 Trace ID，但更关注业务上下文归属。每个请求从哪个限界上下文来、经过哪些限界上下文，可以用 BCID 追踪。
- **防腐层 ACL 在跨服务时特别重要**：如果老系统是单体数据库模型，新系统是 DDD 模型，ACL 就是新系统访问老系统的唯一入口，做模型转换。
- 不要为了 DDD 而 DDD——**如果你的系统只有 2 个限界上下文、10 个实体，上 DDD 就是过度设计**。DDD 是复杂度管理工具，复杂度没到那一步别硬上。', '阿里云开发者社区 DDD 分布式落地、SegmentFault 上下文映射、《DDD 实战》Vladimir Khorikov'),

(1526, 'CQRS、ES 与 DDD 的联合使用', '## CQRS：读写分离
CQRS（Command Query Responsibility Segregation）把系统分成两条独立管道：
- **命令侧（Command）**：写操作，走领域模型（聚合根 + Repository），保证业务规则和一致性。
- **查询侧（Query）**：读操作**不走领域模型**，直接查优化过的查询表（或 Elasticsearch、Redis），做关联查询、聚合统计。

## 为什么需要 CQRS
- **模型复杂性**：一个 Order 聚合既要处理下单/取消/退款的写逻辑，又要支持按用户/时间/商品的灵活查询，两个需求把模型拉得很臃肿。
- **性能**：写操作追求事务一致性（锁行），读操作追求低延迟和灵活查询（可能需要 JOIN 多张表），传统单模型顾此失彼。
- **扩展性**：读操作通常是写操作的 100 倍以上，CQRS 让查询侧可以独立水平扩展。

## 事件溯源（Event Sourcing）
传统持久化：保存当前状态（如 Order 表一行数据）。事件溯源：保存**从创建到现在发生的所有领域事件**，状态是事件重放的结果。
```java
// 传统：只存当前状态
orderRepository.save(order);  // UPDATE orders SET status = ? WHERE id = ?

// 事件溯源：存事件，状态由事件重放得出
eventStore.save(new OrderStatusChangedEvent(orderId, OrderStatus.CONFIRMED));
// 恢复聚合时：
List<DomainEvent> events = eventStore.load(orderId);
order.replay(events);
```

## CQRS + ES + DDD 的组合架构
```
用户下单（写侧）：
Controller → Command → Application Service → Aggregate Root → Domain Event → Event Store

查询订单列表（读侧）：
Controller → Query → Query Service → Materialized View（Elasticsearch）→ 返回
                                            ↑
                         Event Store 事件异步同步过来
```

## 实现要点
### Event Store 选型
- **MySQL + 事件表**：够用，事件可以存 JSON。
- **Axon Framework**：Java 社区最成熟的 CQRS/ES 框架，和 Spring Boot 集成好。
- **Apache Kafka**：Kafka 本身就是一个 Event Store（Topic 就是事件日志）。

### 事件重放
```java
// 从事件存储加载所有事件并重放恢复聚合状态
public class OrderRepository {
    public Order load(Long orderId) {
        List<DomainEvent> events = eventStore.load(orderId);
        Order order = Order.empty(orderId);       // 创建空聚合
        for (DomainEvent event : events) {
            order.apply(event);                   // 应用每个事件
        }
        return order;
    }
}
```

## 面试易错点
1. CQRS 不是“搞两个数据库”——命令侧和查询侧可以用同一个数据库的不同表，关键是**读不走领域模型**。
2. 事件溯源**不要改字段**：已经存储的事件不能修改 schema，只能新增字段（向后兼容）。旧版本消费者读到新字段应该忽略。
3. Event Store 的 TTL：事件不能无限保留，生产环境通常保留 1-3 年的完整事件，更早的归档。
4. CQRS/ES 适合**读多写少、查询复杂、需要完整审计链**的场景（订单、金融、物流）；简单 CRUD 别搞 CQRS，反而增加复杂度。', 'Axon Framework 文档、SegmentFault CQRS + DDD、掘金 Event Sourcing 实践'),

(1527, 'DDD 落地反模式：90% 的团队都踩过的坑', '## 反模式 1：伪 DDD（DDD Lite）
**症状**：Repository 就是 MyBatis Mapper 的包装、Entity 只有 getter/setter、Service 里堆所有业务逻辑——用了 DDD 的名词但没学到 DDD 的实质。
**原因**：团队对 DDD 的理解停留在“类怎么分层”，没理解“限界上下文”和“聚合”才是核心。
**解法**：先划限界上下文（事件风暴），再建模，再写代码。不要反过来。

## 反模式 2：贫血模型（Anemic Domain Model）
**症状**：Entity 全是 getter/setter（数据袋子），业务规则全在 Application Service 里——Service 类几百行，Entity 类几十行。
**解法**：让聚合根承担业务逻辑，Service 只做编排。判断标准：如果你的 Entity 里没有一个 public 方法超过 3 行，那就是贫血模型。

## 反模式 3：聚合根泛滥
**症状**：User、Order、OrderItem、Payment、Refund 每个都是聚合根，每个都有 Repository。
**解法**：一个限界上下文通常只有 2-3 个聚合根。问自己一个问题：**这个对象的生命周期和一致性边界是什么？** 如果 OrderItem 不能独立于 Order 存在，那它就是 Order 聚合内部的实体，不是聚合根。

## 反模式 4：过度设计
**症状**：项目只有 5 个实体，却用了 CQRS + ES + 领域事件 + ACL + 防腐层 + 多模型——杀鸡用牛刀。
**解法**：**DDD 是应对复杂度的工具**。如果业务逻辑简单（比如一个管理后台 CRUD），别用 DDD。什么时候开始用？当你系统里有 5+ 个限界上下文、聚合之间有复杂协作、业务规则经常变动时，再上 DDD。

## 反模式 5：跨聚合调用实体方法
**症状**：Order 的 Service 直接 `user.getCreditScore()`，绕过了 User 聚合根。
**解法**：聚合之间只能通过聚合根交互，不能直接操作对方的内部对象。如果需要 User 的信用分，应该通过 UserService.getUserCredit(userId) 或事件推送的数据副本获取。

## 反模式 6：Repository 做了太多
**症状**：Repository 里有十几个方法（findByXxx、findByYyy、countByZzz...），快成 DAO 了。
**解法**：Repository 只提供聚合的**持久化和重建**（load/save），复杂查询用 Query Service 或直接 Mapper。Repository 的本质是**聚合的集合语义抽象**，不是 DAO。

## 反模式 7：忽略统一语言
**症状**：代码里叫 User，但业务方说 Customer；代码里叫 Status，但业务方说 State。同一概念用不同词。
**解法**：限界上下文内**所有文档、代码、表结构、API、对话**都用同一个词。如果发现命名和业务语言对不上，**先改命名再改代码**。

## 中小型项目到底用不用 DDD
**结论**：看复杂度，不看团队大小。判断标准：
- 如果你的业务只有 1-2 个限界上下文、核心实体 < 10、核心流程 < 3 个 → **不用 DDD**，用传统分层架构。
- 如果业务有 5+ 限界上下文、聚合之间复杂协作、业务规则经常变 → **上 DDD**。
- 中间地带 → **简化版 DDD**：用限界上下文 + 充血模型 + 聚合根，但不上 CQRS/ES/防腐层。', '《重构：改善既有代码的设计》、阿里云 DDD 落地避坑、SegmentFault 对 DDD 批判、掘金中小型 DDD 实践');
