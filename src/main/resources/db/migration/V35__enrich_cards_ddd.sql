-- V35: DDD 加厚，覆盖 kp 1522-1527（原 V24，现有卡片约 1300-2000 字符）
-- 每张卡按平台统一 10 章节模板重写为 5000-6500 字符，UPDATE 原行并 version+1

UPDATE knowledge_card SET content = '## 零基础导读
- 这张卡片将带你理解 DDD 战略设计的核心——**限界上下文**，学会怎么把一个复杂业务系统切成可独立维护的小块。
- 前置知识：面向对象、微服务、软件工程基本概念。
- **概念地图**：
  - DDD
    - 战略设计
      - 限界上下文（Bounded Context）
      - 上下文映射（Context Map）
      - 统一语言（Ubiquitous Language）
      - 事件风暴（Event Storming）
    - 战术设计（见 kp 1523）

## 一句话理解
- 限界上下文就像一栋写字楼里的独立公司：每家有自己的业务语言、自己的账本、自己的规矩，跨公司协作走前台（防腐层）。
- 技术定义：**限界上下文是 DDD 战略层面的核心构件，它划清了业务模型的边界、明确了模型内的统一语言，并定义了与其他上下文的协作模式**。

## 为什么需要它
没有限界上下文的系统就是「大泥球」——改一个需求牵一发而动全身，没人敢动。限界上下文的价值：
1. **让一个团队对一个上下文全链路负责**——康威定律告诉我们组织结构决定系统架构，反过来利用这点能让边界自然守住。
2. **模型内统一语言**——代码、表结构、API、文档都用业务方的原话（不要用 User 要用 Customer，不要用 ProductId 要用 SkuCode）。
3. **明确上下文之间的协作模式**——ACL、OHS、Published Language，让跨边界的调用有章可循，不是到处乱引。

## 核心概念逐个讲

1. **限界上下文（Bounded Context）**
   - 是什么：业务模型的自治单元，内部有独立的统一语言和模型，对外通过明确定义的契约协作。
   - 生活例子：电商的「订单中心」和「支付中心」是两个限界上下文。订单里的「待支付」和支付里的「待支付」是两个不同的状态枚举，各自演进互不干扰。
   - 代码里/实际中长什么样：
   ```
   订单上下文           支付上下文
   Order{status}       Payment{status}
     PENDING_PAYING      PENDING_CONFIRM
     PAID                SUCCESS
     CANCELED            FAILED
   ```
   两边都有「状态」，但含义、状态机、触发条件全不一样——这就是限界上下文存在的意义。

2. **上下文映射（Context Map）**
   - 是什么：描述限界上下文之间关系的图，核心是 9 种关系模式。
   - 生活例子：商品中心 → 订单中心 是 Customer-Supplier；老用户系统 → 新用户中心 中间加 ACL；外部支付渠道 → 我们 是 Conformist。
   - 代码里/实际中长什么样：
   | 模式 | 说明 | 典型场景 |
   |---|---|---|
   | Shared Kernel | 两个上下文共享一小块代码 | 订单和支付共享 Money 值对象 |
   | Customer-Supplier | 上游供应、下游反馈需求 | 商品中心提供商品数据 |
   | Conformist | 下游只能遵从上游 | 接入外部支付渠道 |
   | Anticorruption Layer | 中间加转换层 | 老 DB 模型 → 新 DDD 模型 |
   | Open Host Service | 标准协议暴露 | 用户中心 OpenID Connect |
   | Published Language | 消息事件异步解耦 | 订单创建事件 → 物流、积分 |
   | Separate Ways | 完全不交互 | 极少，极少 |
   | Big Ball of Mud | 边界混乱 | 遗留系统，重构目标 |
   | Partnership | 深度协作 | 两个团队一起迭代 |

3. **统一语言（Ubiquitous Language）**
   - 是什么：限界上下文内所有制品使用的业务语言。
   - 生活例子：订单上下文里叫 Order 和 OrderItem，不叫 SaleRecord 和 SaleDetail；表名叫 t_order 不叫 t_sale；API 叫 /api/orders 不叫 /api/sales。
   - 代码里/实际中长什么样：
   ```java
   // ❌ 技术语言污染
   class ProductDO { Long productId; String productName; }

   // ✅ 业务统一语言
   class Product { SkuCode skuCode; ProductName name; Money price; }
   ```

4. **事件风暴（Event Storming）**
   - 是什么：拉业务方和技术方一起，把业务中「发生了什么」事件列出来、按时间排列、聚类出限界边界的工作坊。
   - 生活例子：电商结算流程的事件：选品 → 加购 → 提交订单 → 支付成功 → 订单发货 → 订单完成。按事件聚类：选品/加购属于购物车上下文；提交/支付/发货属于订单上下文；库存扣减属于库存上下文。
   - 代码里/实际中长什么样：事件风暴的产出直接决定代码包结构——`com.xxx.order`、`com.xxx.payment`、`com.xxx.inventory`。

## 它是怎么工作的
分步骤讲 DDD 战略设计的完整流程：
1. **拉齐团队**：业务 + 技术 + 产品一起，没有业务方参与的 DDD 一定失败。
2. **事件风暴**：把业务事件列出来，聚成几个逻辑簇。
3. **识别限界上下文**：每个事件簇对应一个候选上下文，评估是否真的有独立语言、独立模型、独立团队。
4. **画上下文映射图**：明确上下文之间的 9 种关系模式。
5. **确定统一语言**：为每个上下文定义业务术语表，让所有人都讲同一种语言。
6. **选择部署形态**：一个限界上下文 → 一个模块（早期）或一个微服务（中期）。

**文字版流程图**：
```
[业务事件全集]
     │
     ▼
[事件风暴聚类]  ← 业务+技术一起做
     │
     ▼
[候选限界上下文] → 评估独立性 → 最终上下文集合
     │
     ▼
[上下文映射图] ← 9 种关系模式
     │
     ▼
[统一语言 + 代码包结构 + API 契约]
```

## 完整示例一：最小可运行

```java
// 假设电商系统战略设计划了 6 个限界上下文
// 1. 商品中心：com.example.product
// 2. 购物车：com.example.cart
// 3. 订单中心：com.example.order
// 4. 支付中心：com.example.payment
// 5. 库存中心：com.example.inventory
// 6. 用户中心：com.example.user

// 商品中心暴露 OHS（Open Host Service）给订单中心
@RestController
@RequestMapping("/api/products")
public class ProductController {

    private final ProductService productService;

    @GetMapping("/{skuCode}")
    public ProductDTO getBySku(@PathVariable String skuCode) {
        // 只返回订单中心需要的字段，不暴露完整 Product 模型
        return productService.findBySku(SkuCode.of(skuCode));
    }
}

// 订单中心调用商品中心，通过 ACL（这里只是一个简单的 RestClient，实际复杂时加转换层）
@Component
public class ProductACL {

    private final RestClient restClient;

    public ProductSnapshot fetch(SkuCode skuCode) {
        ProductDTO dto = restClient.get()
                .uri("http://product-service/api/products/{code}", skuCode.value())
                .retrieve()
                .body(ProductDTO.class);
        // 外部 DTO → 内部值对象，隔离变化
        return new ProductSnapshot(
                SkuCode.of(dto.skuCode()),
                new ProductName(dto.name()),
                Money.of(dto.price(), Currency.of(dto.currency())));
    }
}
```

运行结果：订单上下文只知道 ProductSnapshot 值对象，商品中心字段变化时只改 ACL，不改订单领域模型。解释：这是 Customer-Supplier 关系 + ACL 的最小落地。

## 完整示例二：真实项目场景
真实项目里战略设计产出物更多：
- 上下文映射图（用 DDDD 或 Context Mapper 工具画）
- 每个上下文的术语表
- 每个上下文的 API 契约（OpenAPI 规范）
- 跨上下文的事件定义（Avro/Protobuf Schema 或 AsyncAPI）

```yaml
# 真实项目的 AsyncAPI 片段，Published Language 模式
channels:
  order.created:
    publish:
      message:
        $ref: ''#/components/messages/OrderCreated''
  order.cancelled:
    publish:
      message:
        $ref: ''#/components/messages/OrderCancelled''

components:
  messages:
    OrderCreated:
      payload:
        type: object
        required: [orderId, customerId, totalAmount, items]
        properties:
          orderId: { type: string, format: uuid }
          customerId: { type: string, format: uuid }
          totalAmount: { $ref: ''#/components/schemas/Money'' }
          items:
            type: array
            items: { $ref: ''#/components/schemas/OrderItem'' }
```

与示例一的区别：示例一是「直接 REST 调用」的 OHS 模式，真实项目大量使用「事件异步解耦」的 Published Language 模式，更可扩展。

## 版本演进与差异对比

| 阶段 | 背景 | 关键变化 | 是否推荐 |
|---|---|---|---|
| Evans 2003 原版 | 面向单体架构 | 战略 + 战术一体 | 理解概念 |
| VDD 2016 演进 | 面向微服务时代 | 战略设计独立，上下文物化 | 生产推荐 |
| Event Storming 2013+ | 拉齐业务语言 | 事件驱动的边界识别 | 强烈推荐 |

**旧写法（单体内揉在一起）**：
```java
// 订单里直接引用完整 Product 对象
class Order { Product product; Customer customer; Payment payment; }
// 改一个 Product 字段影响所有地方
```

**新写法（限界上下文隔离）**：
```java
// 订单里只有值对象引用
class Order { SkuCode sku; Money amount; }
// Product 模型独立存在于商品上下文，互不影响
```

升级注意：从单体揉在一起改成限界上下文，不是「拆代码」，是「先画边界图再拆」。跳过战略直接拆微服务叫「为拆而拆」，大概率失败。

## 常见误区与自测
1. **误区：限界上下文 = 微服务**。错：限界上下文是业务边界，微服务是部署形态。一个限界上下文早期可能是单体里的一个模块，后期再拆微服务。正确理解：先划业务边界，再决定部署。
   - 错误代码：先拆微服务，再给每个微服务随便塞一堆业务。
   - 正确做法：先事件风暴画出限界上下文，再把一个上下文部署成一个模块/微服务。

2. **误区：ACL 一定要加**。错：如果上下游模型高度一致（比如都是 RESTful + JSON），直接调用也行，ACL 是「隔离脏模型污染」用的。正确理解：跨系统调用原则上要有隔离层，但隔离层不一定复杂，一个 RestTemplate 调用类就是最小 ACL。
   - 错误：为了「显得 DDD」，所有调用都建一个 10 层的 ACL 包。
   - 正确：简单调用用一个组件类封装即可，外部模型变复杂时再演变成真正的 ACL。

3. **误区：统一语言 = 英文命名**。错：统一语言是「用业务方说的话」，不是英文。订单叫 Order 是因为业务方说「订单」，不是因为 Order 是英文。正确理解：术语表要让业务方能看懂。
   - 错误代码：`class SaleRecord { Long userId; }`（业务方只说订单、不说 Sale）。
   - 正确代码：`class Order { CustomerId customerId; }`。

4. **误区：战略设计只做一次**。错：限界上下文不是一成不变的，业务演进时旧上下文可能需要拆分或合并。正确理解：战略设计要定期复盘（每季度），让模型随业务演化。
   - 错误：刚画了上下文图就定死，后续业务变了但代码模型不改。
   - 正确：每季度拉业务+技术复盘一次，调整上下文划分和映射关系。

## 自测/面试问题及简答

Q：限界上下文和微服务是什么关系？
A：限界上下文是业务模型边界，微服务是部署形态。一个限界上下文可以是单体模块、微服务、也可以是多个微服务。先划边界再选部署。

Q：上下文映射的 9 种关系模式，最常用的 3 种是什么？
A：Customer-Supplier（上下游）、Anticorruption Layer（老/脏模型隔离）、Published Language（事件异步解耦）。

Q：防腐层 ACL 什么时候必须加？什么时候可以不加？
A：跨系统调用时原则上要有隔离层。以下场景必须加：① 对接遗留老系统（DB 模型、REST 契约都很脏）；② 对接外部第三方 API（随时可能变）；③ 多版本 API 兼容时。调用自家刚用 OHS 暴露的干净 API 可以先不加，但建议封装一层 RestClient 调用类。

Q：事件风暴怎么做？
A：Step1：业务方列出关键业务事件（「发生了什么」）。Step2：按时间顺序排列。Step3：用参与者（Actor）和读写模型（读模型/写模型）标注事件簇。Step4：每个事件簇就是候选限界上下文。Step5：评估独立性、合并或拆分、画上下文映射。

Q：如果两个限界上下文共享了一个值对象（比如 Money），这算不算 Shared Kernel？
A：算。共享值对象是 Shared Kernel 的最轻量形态——两个上下文共享一小块模型，但各自独立演进。要注意：共享对象的修改必须和所有消费者协商。

Q：为什么说「康威定律」是 DDD 战略设计的理论基础？
A：康威定律说「任何组织设计的系统，其结构都是该组织沟通结构的复制」。反过来说：让一个小团队（5-9 人）对一个限界上下文全链路负责，边界自然守住；大团队揉成一团，边界必然混乱。

Q：没有业务方参与能做 DDD 战略设计吗？
A：不能。统一语言、限界边界、事件风暴全部需要业务方的业务知识。没有业务方参与的 DDD 只是技术自嗨，画出来的「上下文边界」大概率和真实业务不符。

Q：Saga 和 Outbox 模式分别解决什么问题？
A：Saga 解决跨上下文分布式事务（长流程编排）；Outbox 解决「发完本地事务后再发消息但消息可能丢」的一致性问题（本地事务表+定时扫 → 发消息）。

Q：限界上下文的 package 包结构应该怎么组织？
A：`com.example.<context_name>` 一个根包。内部按战术层分：`domain`（实体/值对象/聚合/领域服务/事件）、`application`（应用服务）、`infrastructure`（Repository 实现/MQ 适配器/REST Client）、`interfaces`（Controller/DTO）。不要按包名带上下文：`com.example.order` 而不是 `com.example.ddd.order`。

Q：战略设计产物有哪些必须交付给后续战术开发？
A：① 限界上下文清单（命名、业务职责、团队负责）；② 上下文映射图（9 种关系模式标注）；③ 每个上下文的业务术语表（统一语言）；④ 跨上下文 API 契约（OpenAPI/AsyncAPI）；⑤ 上下文间共享的值对象清单（Shared Kernel）。', version = version + 1 WHERE knowledge_point_id = 1522;

UPDATE knowledge_card SET content = '## 零基础导读
- 这张卡片带你理解 DDD 战术设计的四大核心：**实体、值对象、聚合根、领域服务**，是限界上下文内部建模的基本单元。
- 前置知识：Java 面向对象、Spring 数据层（JPA/MyBatis）、事务概念。
- **概念地图**：
  - 领域模型元素
    - 实体：有 ID，可变，独立生命周期
    - 值对象：无 ID，不可变，靠属性判等
    - 聚合根：聚合入口 + 一致性边界
    - 领域服务：无状态业务逻辑（跨实体场景）
    - 工厂：复杂对象创建
    - Repository：聚合持久化接口

## 一句话理解
- 实体像人（有身份证号、会变老、会换工作）；值对象像人民币 100 元（没有 ID、100 块就是 100 块、不可变）；聚合根像公司（对外唯一代表、内部部门归它管）。
- 技术定义：**战术设计是限界上下文内部的建模活动，产出能够表达业务语义、维护业务不变量的代码结构**。

## 为什么需要它
没有战术设计，代码就是一张「贫血模型」——只有字段没有行为，业务逻辑全堆 Service。战术设计让：
1. **值对象天然线程安全**——不可变就没并发问题。
2. **聚合根维护业务不变量**——外部只能通过聚合根操作，内部状态始终合法。
3. **领域逻辑内聚**——行为在模型上，改业务规则只改模型，不是到处找 Service。

## 核心概念逐个讲

1. **实体 vs 值对象**
   判定标准：**两个对象相等是看 ID 还是看值？**
   | 类型 | 相等判定 | 可变性 | 示例 |
   |---|---|---|---|
   | 实体 | ID 相同 = 同一个 | 可变 | Order（订单号 O20250101）、User（UUID） |
   | 值对象 | 所有属性值相同 = 相等 | 不可变 | Money(100,CNY)、Address、Email |
   实操技巧：如果对象没有独立 ID、属性全同就视为相等，就该是值对象。

2. **聚合根与聚合**
   聚合是一组实体+值对象的集合，**聚合根是对外唯一暴露的入口**。外部不能直接操作子实体。聚合根负责维护业务不变量——比如「订单总金额 = 所有订单项金额之和」、「库存不能为负」。
   ```java
   // ✅ 正确：外部只能通过 Order 加订单项
   public class Order {
       private List<OrderItem> items;
       public void addItem(Product product, int qty) {
           items.add(new OrderItem(product, qty));
           recalcTotal(); // 聚合根内维护不变量
       }
   }
   // ❌ 错误：外部直接操作 OrderItem 绕过聚合根
   order.getItems().get(0).setQuantity(1000);
   ```

3. **聚合设计三原则**
   - 聚合**尽量小**——1 根 + 0-2 个子实体 + 若干值对象。大聚合锁冲突多、性能差。
   - **跨聚合用 ID 引用**，不要嵌对象。Order 里用 CustomerId customerId，不持有 Customer 完整对象。
   - 聚合之间**不做本地事务**，用 Saga/事件实现最终一致性。

4. **值对象不可变 + record**
   ```java
   // ✅ 不可变值对象
   public record Money(BigDecimal amount, Currency currency) {
       public Money {
           if (amount.compareTo(BigDecimal.ZERO) < 0) throw new IllegalArgumentException();
       }
       public Money add(Money other) {
           if (!this.currency.equals(other.currency)) throw new IllegalArgumentException();
           return new Money(this.amount.add(other.amount), this.currency);
       }
   }
   // 好处：① 线程安全；② 可安全缓存；③ 业务规则内聚
   ```

5. **领域服务 vs 应用服务**
   领域服务：领域层、有业务规则、无状态、不依赖 infrastructure（不直接调 Repository/MQ）。跨实体操作（转账）、复杂计算（运费/保费）。
   应用服务：应用层、编排流程、不写业务规则、负责事务边界、持有 Repository/Domain Service 引用。

6. **工厂与 Repository**
   工厂：复杂对象创建逻辑（比如 Order 创建要同时初始化订单项、算优惠、生成订单号）。
   Repository：领域层接口，暴露聚合根的增删改查。内部可以用 MyBatis/JPA 实现，但接口定义在 domain 包。

## 它是怎么工作的
1. 识别实体和值对象——所有业务概念过一遍，问「有 ID 吗？独立生命周期吗？」。
2. 设计聚合边界——从聚合根出发，画「这个聚合维护哪些不变量？」。
3. 为值对象写不可变 record、构造器里写业务校验（币种、邮箱格式）。
4. 为聚合根写状态变更方法（addItem、cancel、pay），末尾维护不变量。
5. 为聚合根写 Repository 接口，实现放 infrastructure 层。
6. 应用服务编排聚合根，调用 Repository，不写业务规则。

**文字版流程图**：
```
[业务需求] → 识别实体/值对象
     │           │
     ▼           ▼
[聚合边界]   [不可变值对象（record）]
     │           │
     ▼           ▼
[聚合根状态变更方法] → Repository 接口 → MyBatis/JPA 实现
     │
     ▼
[应用服务编排] → Controller → DTO
```

## 完整示例一：最小可运行

```java
// 值对象
public record Money(BigDecimal amount, Currency currency) {
    public Money {
        if (amount == null || currency == null) throw new IllegalArgumentException();
        if (amount.compareTo(BigDecimal.ZERO) < 0) throw new IllegalArgumentException();
    }
    public Money add(Money other) {
        if (!this.currency.equals(other.currency)) throw new IllegalArgumentException();
        return new Money(this.amount.add(other.amount), this.currency);
    }
}

// 实体（聚合根）
public class Order {
    public enum Status { CREATED, PAID, SHIPPED, COMPLETED, CANCELLED }
    private OrderId orderId;
    private CustomerId customerId;
    private List<OrderItem> items = new ArrayList<>();
    private Money totalAmount;
    private Status status;

    public void addItem(SkuCode sku, Money unitPrice, int qty) {
        items.add(new OrderItem(sku, unitPrice, qty));
        recalcTotal();
    }

    public void cancel() {
        if (status == Status.PAID || status == Status.SHIPPED)
            throw new IllegalStateException(\"已支付/已发货的订单不能取消\");
        this.status = Status.CANCELLED;
    }

    private void recalcTotal() {
        Money sum = Money.ZERO(Currency.CNY);
        for (OrderItem item : items) sum = sum.add(item.lineTotal());
        this.totalAmount = sum; // 维护不变量：总金额 = 订单项之和
    }
}
```

运行结果：Order 聚合根的 addItem 内部自动算总金额，不变量永远成立。cancel 里校验状态，已支付/发货的订单不能取消。

## 完整示例二：真实项目场景
真实项目还要处理 Repository 持久化、并发乐观锁、Outbox 事件。

```java
// Repository 接口（领域层）
public interface OrderRepository {
    Optional<Order> findById(OrderId id);
    void save(Order order);
}

// Repository 实现（基础设施层，内部用 MyBatis）
@Repository
public class OrderRepositoryImpl implements OrderRepository {
    private final OrderMapper orderMapper;
    private final OrderItemMapper itemMapper;

    @Override
    public Optional<Order> findById(OrderId id) {
        OrderDO orderDo = orderMapper.findById(id.value());
        if (orderDo == null) return Optional.empty();
        List<OrderItemDO> itemDos = itemMapper.findByOrderId(id.value());
        return Optional.of(OrderAssembler.toDomain(orderDo, itemDos));
    }

    @Override
    public void save(Order order) {
        orderMapper.upsert(OrderAssembler.toDO(order));
        itemMapper.deleteByOrderId(order.getOrderId().value());
        itemMapper.insertBatch(order.getItems().stream()
                .map(item -> OrderAssembler.toDO(order.getOrderId(), item)).toList());
    }
}
```

与示例一的区别：示例一只有领域模型，示例二有 Repository + Assembler + MyBatis 实现，可直接上生产。Assembler 负责 DO ↔ Domain 转换，隔离持久化细节。

## 版本演进与差异对比

| 阶段 | 背景 | 关键变化 | 是否推荐 |
|---|---|---|---|
| Evans 2003 | 面向 EJB2 时代 | Aggregate/Entity/Value Object/Repository 概念提出 | 理解概念 |
| JPA 2.0+ | ORM 普及 | Entity 既做领域又做持久化 → 贫血模型泛滥 | 避免直接用 JPA Entity 当领域模型 |
| Java 16 record | 值对象 | record 天然不可变、构造器校验、equals 自动生成 | 强烈推荐值对象全用 record |

**贫血模型（反模式）**：
```java
// ❌ Entity 只有字段，行为全堆 Service
@Entity public class OrderDO { @Id Long id; String status; BigDecimal total; }
// 业务逻辑全堆 Service，绕过了业务不变量
@Service public class OrderService {
    public void addItem(Long orderId, ...) {
        OrderDO order = repo.findById(orderId);
        order.setTotal(order.getTotal().add(...)); // 不变量被绕过
    }
}
```

**充血模型（战术设计）**：
```java
// ✅ 领域模型包含业务行为，不变量在模型内维护
public class Order {
    public void addItem(SkuCode sku, Money price, int qty) {
        items.add(new OrderItem(sku, price, qty));
        recalcTotal(); // 不变量维护在聚合根内部
    }
}
```

## 常见误区与自测
1. **误区：值对象必须是 record**。错：Java 16 前用 class 也能写不可变（所有字段 final + 构造器初始化 + 不提供 setter + equals/hashCode 按属性）。record 更简洁但不是强制。正确理解：record 是 Java 16+ 的推荐写法。
2. **误区：聚合要尽可能大**。错：聚合越大、锁范围越大、并发越差。生产上一个聚合最好 1 根 + 0-2 个子实体。正确理解：如果聚合有 5 个以上实体，大概率该拆了。
3. **误区：Repository 就是 DAO**。错：Repository 返回完整聚合（领域对象），DAO 返回 DO（数据对象）。Repository 接口在 domain 包，实现放 infrastructure 包。正确理解：Repository 是领域层的抽象，DAO 是持久化层的工具。
4. **误区：所有字段都要在构造器里校验**。错：实体的可变状态字段会在业务流程中被改变，构造器只校验创建时的初始状态。聚合根的状态变更方法要各自校验业务不变量。

## 自测/面试问题及简答

Q：实体和值对象怎么区分？
A：看相等判定。两个对象相等是看「ID 相同」就是实体；是看「所有属性值相同」就是值对象。实操上：业务上有独立生命周期、需要单独查询、需要单独持久化的是实体；只是另一个对象的附属属性、无独立 ID 的是值对象。

Q：为什么值对象要不可变？
A：① 天然线程安全；② 可安全做 equals/hashCode 判等；③ 避免「共享引用后被意外修改」的 bug；④ GC 友好。Java 16+ record 是最佳实践。

Q：聚合根和聚合是什么关系？
A：聚合是一组实体+值对象的集合，维护一组业务不变量；聚合根是这个集合对外唯一暴露的入口。外部代码不能直接操作聚合内的子实体，必须通过聚合根。

Q：跨聚合能不能直接引用子实体？
A：绝对不能。跨聚合引用必须用聚合根的 ID（比如 Order 里只有 CustomerId customerId），不能嵌 Customer 完整对象，更不能引用 Customer.Address。

Q：Repository 接口应该放在哪个 package？
A：domain 层。实现放 infrastructure 层。依赖倒置——高层领域层定义接口、底层基础设施层提供实现。

Q：贫血模型和充血模型的本质区别是什么？
A：贫血模型把业务逻辑堆在 Service 里、Model 只有字段；充血模型把业务逻辑写在领域模型（实体/聚合根）上。本质区别：业务规则放在哪里。

Q：Record 的 canonical constructor 可以加校验吗？
A：可以。在 compact constructor（`{ ... }`）里写校验逻辑，比如 `if (amount.compareTo(ZERO) < 0) throw new IllegalArgumentException()`。

Q：Spring Data JPA 的 Repository 和 DDD 的 Repository 是什么关系？
A：Spring Data JPA 的 Repository 是技术工具，直接操作 JPA Entity；DDD 的 Repository 是领域层接口，负责持久化完整聚合。可以用 Spring Data JPA 作为 DDD Repository 的内部实现，但接口定义在 domain 层。

Q：聚合的乐观锁 Version 字段放在哪里？
A：放在持久化 DO（OrderDO）上，不要放在领域对象 Order 上。Version 是持久化并发控制细节，不是业务概念。领域层不需要关心它。

Q：一个聚合里可以有多个实体吗？
A：可以。典型的 Order 聚合：Order（聚合根）+ OrderItem（内部实体）+ Money、Address（值对象）。内部实体之间的不变量由聚合根维护，外部不能直接操作它们。', version = version + 1 WHERE knowledge_point_id = 1523;

UPDATE knowledge_card SET content = '## 零基础导读
- 这张卡片带你搞清楚三个容易混淆的概念：**领域服务、应用服务、领域事件**。三者是战术设计中组织业务逻辑、解耦模型与业务流程的关键。
- 前置知识：实体/值对象/聚合根（kp 1523）、限界上下文（kp 1522）。
- **概念地图**：
  - DDD 服务三层
    - 领域服务（Domain Service）：领域层、业务规则、无状态
    - 应用服务（Application Service）：应用层、用例编排、不写业务规则
    - 基础设施服务：infrastructure 层、技术支撑（Repository/MQ/Rest）
  - 领域事件
    - 定义：领域中发生的重要业务事实
    - 发布：聚合根状态变更时
    - 消费：当前上下文（同步）或跨上下文（异步 Outbox）

## 一句话理解
- 领域服务像「银行」——它不是某个账户本身，但它知道怎么把钱从 A 账户转到 B 账户（跨实体、有业务规则、无状态）。应用服务像「柜台」——帮你完成一次完整业务流程（签到→查账户→填转账单→叫银行），自己不含规则。领域事件像「短信通知」——转账完成后给相关方发一条消息。
- 技术定义：**领域服务是有业务规则但不归属任何实体/值对象的无状态服务；应用服务是用例编排器；领域事件是聚合生命周期中发生的不可变业务事实**。

## 为什么需要它
- 领域服务：跨实体的业务规则（转账、保费计算）确实不属于任何一个实体，就放领域服务。
- 应用服务：把「创建订单」拆成几步——查库存 → 扣库存 → 创建订单 → 发消息。编排逻辑写在应用服务里，规则写在聚合根。
- 领域事件：解耦模型与通知逻辑。订单支付后「要通知物流、加积分、发短信」——聚合根只发一个 OrderPaid 事件，订阅方各做各的。

## 核心概念逐个讲

1. **领域服务（Domain Service）**
   定位：领域层、无状态、包含业务规则。特征：方法参数是实体/值对象；返回实体/值对象；不依赖 infrastructure 包（不直接用 Repository、MQ、RestClient）。典型场景：跨实体操作（转账）、复杂计算（运费、保费）、不适合放实体的工具（金额精度处理）。

2. **应用服务（Application Service）**
   定位：应用层、有状态（持有 Repository/Domain Service/MQ 引用）、编排业务流程但不写业务规则。负责事务边界。典型场景：创建订单、取消订单、查询订单、批量操作。

3. **领域事件（Domain Event）**
   不可变 record，包含发生时间（Instant occurredOn）。发布时机：**事务提交后**（避免事务回滚了但消息已发）。两种发布方式：当前上下文内用 Spring Event；跨上下文用 Outbox 模式。

4. **三层服务的包结构**
   ```
   com.example.order
   ├── domain          ← 领域层（纯 POJO，无 Spring 注解）
   │   ├── model        Order、OrderItem、CustomerId、Money
   │   ├── service      TransferService、DiscountService（领域服务）
   │   ├── event        OrderPaid、OrderCancelled（领域事件）
   │   └── repository   OrderRepository 接口
   ├── application      ← 应用层
   │   └── OrderApplicationService
   ├── infrastructure  ← 基础设施层（实现 domain 接口）
   │   ├── persistence  OrderRepositoryImpl
   │   └── mq           EventPublisherImpl
   └── interfaces       ← Controller + DTO
   ```

## 它是怎么工作的
以「创建订单」为例，完整流程：
1. Controller 接收 `/POST /api/orders`，把 JSON 转成 CreateOrderCommand。
2. `OrderApplicationService.create(command)`：
   - 调 CustomerRepository 拿 CustomerId。
   - 调 ProductACL.fetch 拿每个商品的 ProductSnapshot（ACL 隔离外部模型）。
   - 调 OrderFactory.create 创建 Order 聚合根（算总金额、生成订单号）。
   - 调 DiscountService.apply 应用优惠券（领域服务，有业务规则）。
   - 调 OrderRepository.save(order)。
   - 调 Outbox.save(new DomainEventRecord("order.created", orderId)) 写 Outbox（和 save 同事务）。
3. Outbox 定时扫表，把事件发到 MQ。
4. 物流、积分、营销等上下文各自订阅 MQ。

**文字版流程图**：
```
[HTTP POST /api/orders] → Controller → Command DTO
            │
            ▼
[Application Service 编排]
  ├─ ACL 查外部商品
  ├─ Factory 建聚合
  ├─ Domain Service 算规则
  ├─ Repository.save → DB（本地事务）
  └─ Outbox.save → Outbox 表（同事务）
                                     │
                                     ▼
                              [定时 Job → MQ]
                                     │
          ┌──────────────┬───────────┼───────────┐
          ▼              ▼           ▼           ▼
       物流系统         积分系统    营销系统    通知系统
```

## 完整示例一：最小可运行

```java
// 领域事件（不可变 + 时间戳）
public record OrderPaid(
        OrderId orderId, Money amount, CustomerId customerId,
        Instant occurredOn) {
    public OrderPaid(Order order) {
        this(order.getOrderId(), order.getTotalAmount(),
             order.getCustomerId(), Instant.now());
    }
}

// 领域服务：跨实体有业务规则、无状态
public class TransferService {
    public void transfer(Account from, Account to, Money amount) {
        if (!from.getCurrency().equals(to.getCurrency()))
            throw new IllegalArgumentException("币种不同不能转账");
        from.debit(amount);  // 聚合根方法维护不变量
        to.credit(amount);
    }
}

// 应用服务：编排用例、不写业务规则、持有事务
@Service
public class OrderApplicationService {
    private final OrderRepository orderRepo;
    private final AccountRepository accountRepo;
    private final TransferService transferService;
    private final ApplicationEventPublisher publisher;

    @Transactional
    public void payOrder(String orderId) {
        Order order = orderRepo.findById(new OrderId(orderId))
                .orElseThrow(() -> new OrderNotFoundException(orderId));
        Account merchant = accountRepo.findById(order.getMerchantId())
                .orElseThrow();
        Account buyer = accountRepo.findById(order.getCustomerId())
                .orElseThrow();
        transferService.transfer(buyer, merchant, order.getTotalAmount());
        order.markPaid();
        orderRepo.save(order);
        publisher.publishEvent(new OrderPaid(order)); // 同 JVM 内同步
    }
}
```

## 完整示例二：真实项目场景
真实项目用 Outbox 模式保证「本地事务 + 消息」一致，跨上下文事件走 MQ。

```java
// Outbox 实现（和 Repository.save 在同一个本地事务里）
@Repository
public class OutboxRepository {
    private final JdbcTemplate jdbc;
    public void save(String eventType, String aggregateId, String payload) {
        jdbc.update(
                "INSERT INTO outbox (event_id, event_type, aggregate_id, payload, status, created_at) " +
                "VALUES (?, ?, ?, ?, ''PENDING'', NOW())",
                UUID.randomUUID().toString(), eventType, aggregateId, payload);
    }
}

// Outbox 定时扫表发 MQ（事务提交后才发，失败保持 PENDING 重试）
@Component
public class OutboxRelay {
    @Scheduled(fixedDelay = 5000)
    public void relay() {
        List<OutboxEvent> events = outbox.findPending(100);
        for (OutboxEvent e : events) {
            try {
                rocketMQProducer.send(new Message("order-events", e.getPayload()));
                outbox.markSent(e.getId());
            } catch (Exception ex) {
                log.error("MQ 发送失败，保持 PENDING，下次重试", ex);
            }
        }
    }
}

// 物流上下文（独立消费者，订阅跨上下文事件）
@Component
@RocketMQMessageListener(topic = "order-events", consumerGroup = "shipping-group")
public class ShippingOrderConsumer implements RocketMQListener<String> {
    private final ShippingService shippingService;
    @Override
    public void onMessage(String message) {
        OutboxEventBody body = JSON.parseObject(message, OutboxEventBody.class);
        switch (body.getEventType()) {
            case "order.created" -> shippingService.createWaybill(body.getOrderId());
            case "order.cancelled" -> shippingService.cancelWaybill(body.getOrderId());
        }
    }
}
```

与示例一的区别：示例一只有「当前上下文内同步 Spring Event」，示例二是「Outbox + MQ 异步跨上下文事件」，是生产级用法。示例一的 Transaction + publisher.publishEvent 在同一事务内如果事务回滚，已发出去的消息就脏了；示例二通过 Outbox 把消息持久化在同一个事务里，事务回滚则 Outbox 也回滚，保证一致。

## 版本演进与差异对比

| 阶段 | 背景 | 关键变化 | 是否推荐 |
|---|---|---|---|
| Evans 2003 | 单体架构 | 领域服务只是普通 Service | 理解概念 |
| Spring 4.1+ | Spring Event | ApplicationEventPublisher 发布事件 | 当前上下文内好用 |
| RocketMQ/Kafka 广泛 | 微服务 | Outbox 模式保证「本地事务 + 消息」一致 | 跨上下文必须用 |
| 2020+ Event Sourcing | ES 模式 | 事件即持久化存储 | 审计/时间旅行场景用 |

**旧写法（同步调用硬编码在聚合根里）**：
```java
// ❌ 聚合根直接持有 MQ 引用，领域层依赖 infrastructure
public class Order {
    public void markPaid() {
        rocketMQProducer.send("order.paid", orderId);
    }
}
```

**新写法（Outbox 解耦）**：
```java
// ✅ 聚合根不依赖基础设施；事务内写 Outbox，事务提交后由定时任务发 MQ
@Transactional
public void payOrder(String orderId) {
    order.markPaid();
    orderRepo.save(order);
    outbox.save("order.paid", orderId, JSON.toJson(order));
    // 事件发送由 OutboxRelay 异步完成，事务回滚则 Outbox 也回滚
}
```

## 常见误区与自测
1. **误区：领域服务可以依赖 Repository**。错：领域服务最多依赖 Repository 接口（不依赖具体实现），不应直接持久化。正确理解：领域服务做业务计算，数据的持久化由应用服务统一处理。
2. **误区：应用服务可以写业务规则**。错：应用服务是用例编排器，不能有 `if/else` 业务判断。正确理解：应用服务只做「调谁、传什么、调完调谁」，所有规则在聚合根或领域服务里。
3. **误区：publishEvent 放在事务提交之后才安全**。错：Spring 默认 `@Transactional` 内 publishEvent 是同步的，如果事务回滚了但监听器已经消费了，就脏了。正确做法：事务内写 Outbox 表（同事务），事务提交后定时扫表发 MQ。
4. **误区：领域事件是 Command（让接收方做什么）**。错：领域事件是事实（发生了什么），过去式、只读。正确理解：事件名用过去式（OrderPaid 不是 PayOrder）、内容是事实（金额、时间、谁付的）。

## 自测/面试问题及简答

Q：领域服务和应用服务的最核心区别是什么？
A：领域服务包含业务规则、无状态、领域层、不依赖 infrastructure；应用服务编排流程、持有引用、负责事务、应用层、不写业务规则。

Q：为什么领域服务不应该依赖具体的 Repository 实现？
A：领域层不应该知道持久化细节。领域服务最多依赖 Repository 接口（定义在 domain 包），不能依赖 MyBatis Mapper、JpaRepository、RocketMQ Producer 这些具体实现。

Q：Outbox 模式和 Spring Event 的区别？
A：Spring Event 是当前 JVM 内同步调用，消息和事务没有原子性保证；Outbox 是「本地事务写 Outbox 表 + 定时扫表发 MQ」，保证本地事务和消息发送的最终一致性。跨上下文必须用 Outbox。

Q：事务提交后再发事件，消息一定能保证发送吗？
A：不是「一定」，是「最终一致」。Outbox 发失败会保持 PENDING 状态、下次继续重试，直到成功或超过最大重试次数告警。下游要做幂等。

Q：领域事件为什么用 record 实现？
A：事件是不可变事实、只有读取、自动生成 equals/hashCode、线程安全——record 完美契合。

Q：TransferService（跨账户转账）属于领域服务还是应用服务？
A：领域服务。转账涉及两个 Account 实体、有跨实体的业务规则（余额够不够、币种是否一致）、无状态。应用服务应该调 TransferService + AccountRepository 完成完整用例。

Q：Controller 传进来的 JSON 直接转成领域对象可以吗？
A：绝对不行。要走三层转换：JSON → DTO → Command（应用层对象）→ 领域对象。每一层隔离防止外部 API 变更污染内部模型。

Q：应用服务的事务应该多宽？
A：一个用例一个事务（默认）。如果用例里包含跨上下文调用，把调用放在事务外（事务内只做本地 DB + Outbox），用事件实现最终一致。

Q：一个限界上下文可以订阅另一个上下文发布的领域事件吗？
A：可以，这就是 Published Language 模式。但事件 Schema 要放在共享仓库（AsyncAPI/Avro），发布方和订阅方都依赖这个 Schema，Schema 变更要兼容。

Q：领域事件可以带哪些字段？
A：只带业务事实，不带 Command。应该包含：① 事件类型（order.created）；② 核心业务 ID（orderId、customerId）；③ 关键业务值（totalAmount、productSku）；④ 发生时间（occurredOn）。不要带「让接收方做什么」的指令性字段。', version = version + 1 WHERE knowledge_point_id = 1524;

UPDATE knowledge_card SET content = '## 零基础导读
- 这张卡片聚焦 DDD 在**分布式微服务**下的落地：限界上下文怎么拆成微服务、跨上下文调用怎么选、分布式事务怎么替代。
- 前置知识：限界上下文（kp 1522）、战术设计（kp 1523）、领域事件（kp 1524）、微服务基础。
- **概念地图**：
  - 跨上下文协作
    - 同步调用（REST/gRPC）
    - 异步事件（RocketMQ/Kafka，Published Language）
  - 分布式事务替代方案
    - Saga（长流程编排）
    - Outbox（本地事务 + 消息）
    - TCC（Try-Confirm-Cancel，2PC 的补偿版）
  - 服务发现与容错
    - Nacos 注册发现
    - Sentinel 限流熔断
    - OpenFeign + Resilience4j

## 一句话理解
- 把限界上下文 → 微服务，相当于把写字楼里的每家公司搬到不同楼层——物理隔离了，协作就得走前台（ACL/OHS）或通过快递（MQ 事件）。分布式事务就像「多人一起做一件事，有人没办成就得补偿」。
- 技术定义：**分布式 DDD 是限界上下文的部署形态升级——每个上下文独立部署为微服务，跨上下文协作通过同步契约（OHS）或异步事件（Published Language），分布式事务用 Saga/Outbox/TCC 等替代**。

## 为什么需要它
单体揉在一起的业务代码越堆越乱、改一个功能牵一发而动全身，DDD 战略设计画好了限界上下文之后，一个限界上下文 → 一个微服务是自然的演进方向。分布式的好处：
1. **团队自治**——一个小团队（5-9 人）对一个上下文 + 一个微服务全链路负责，康威定律生效。
2. **独立部署扩容**——订单流量大只扩订单服务，不用连支付服务一起扩。
3. **技术栈自由度**——理论上每个微服务可以选不同技术栈（Java/Go/Node），但实际建议全用 Java 减少运维成本。

## 核心概念逐个讲

1. **限界上下文 → 微服务的映射**
   - 理想：1 个限界上下文 → 1 个微服务（早期）。
   - 后期：一个上下文可能拆成多个微服务（比如订单上下文拆成 order-service + order-query-service，CQRS 读写分离）。
   - **关键原则：先画限界边界（业务），再决定拆微服务（部署）**。反过来「为了拆服务而拆业务」大概率失败。

2. **跨上下文调用两种模式**
   | 模式 | 适用场景 | 优点 | 缺点 |
   |---|---|---|---|
   | 同步 REST/gRPC（OHS） | 强依赖、即时性要求 | 简单、实时 | 下游挂了直接阻塞上游；跨上下文事务要分布式 |
   | 异步事件（Published Language） | 解耦、弱依赖 | 下游挂了不影响上游；天然最终一致 | 实现复杂（Outbox）；调试难（异步） |
   实操：写订单时查商品必须同步（需要实时库存）；支付成功通知物流发货应该异步（解耦、不阻塞支付主流程）。

3. **Saga：长流程补偿事务**
   Saga 把长流程拆成多个本地事务，每个本地事务成功后发事件触发下一个步骤，任何一步失败就反向执行补偿事务。
   ```
   Saga 示例：创建订单 → 扣库存 → 支付 → 物流下单
   步骤 本地事务       补偿事务
   1.   创建订单        取消订单
   2.   扣库存          加回库存
   3.   支付            退款
   4.   物流下单        取消物流
   ```
   Saga 分两种：**协同式（choreography，事件驱动）** 和 **编排式（orchestration，中央协调器）**。

4. **Outbox 模式**
   解决「本地事务 + 发消息」的原子性问题。做法：在同一个本地事务里既写业务数据又写 outbox 表，事务提交后定时扫 outbox 表把消息发到 MQ。
   ```sql
   -- 同一个本地事务内
   INSERT INTO order (...) VALUES (...);
   INSERT INTO outbox (event_type, aggregate_id, payload, status)
     VALUES (''order.created'', ?, ?, ''PENDING'');
   COMMIT;

   -- 定时任务扫 outbox 表
   SELECT * FROM outbox WHERE status = ''PENDING'' LIMIT 100;
   -- 发 MQ → update status = ''SENT''
   ```

5. **TCC：Try-Confirm-Cancel**
   把一个分布式事务拆成三阶段：Try（预留资源）→ Confirm（正式确认）/ Cancel（补偿）。比 Saga 更严格但实现更复杂，适合金融核心场景。
   - Try：冻结资源（冻结账户金额）。
   - Confirm：正式提交（从冻结金额扣款）。
   - Cancel：补偿解冻（恢复冻结金额）。

6. **分布式容错三板斧**
   - **服务发现**：Nacos/Eureka 自动维护服务列表，Client 动态发现。
   - **限流熔断**：Sentinel/Resilience4j，下游慢或挂了就熔断快速失败，避免雪崩。
   - **超时 + 重试 + 降级**：每个同步调用都要配置 connectTimeout/readTimeout；幂等重试；熔断后返回兜底值。

## 它是怎么工作的
电商系统从单体到分布式 DDD 的完整演进：
1. **单体阶段**（0-1 期）：所有业务揉在一个 Spring Boot 应用里，包结构按 DDD 战术层分（domain/application/infrastructure/interfaces）。
2. **战略设计**（单体内）：事件风暴画出 6 个限界上下文（商品/购物车/订单/支付/库存/用户），每个上下文一个独立 package。
3. **拆微服务**：每个限界上下文拆成一个独立 Spring Boot 应用（nacos 注册 + sentinel 限流 + feign 同步调用 + rocketmq 异步事件）。
4. **跨上下文协作改造**：原来单体内直接调用的，改成 REST/gRPC（强依赖）或 Outbox + RocketMQ（弱依赖）。
5. **分布式事务替代**：单体内的 `@Transactional` 跨上下文部分换成 Saga/Outbox/TCC。
6. **观测与治理**：Skywalking 链路追踪、Prometheus + Grafana 指标、ELK 日志。

**文字版流程图**：
```
[单体，包按限界上下文分]
           │
           ▼ 拆分部署为多个 Spring Boot
[每个限界上下文 → 一个微服务]
           │
           ├─ 同步：OpenFeign/gRPC + Sentinel 熔断
           │
           ├─ 异步：Outbox + RocketMQ/Kafka（Published Language）
           │
           └─ 分布式事务替代：
              ├─ Saga（长流程）
              ├─ Outbox（本地事务 + 消息）
              └─ TCC（金融核心）
```

## 完整示例一：最小可运行

```java
// 订单微服务：应用服务
@Service
public class OrderApplicationService {
    private final OrderRepository orderRepo;
    private final InventoryClient inventoryClient; // Feign 同步调用库存
    private final OutboxRepository outboxRepo;

    @Transactional
    public String createOrder(CreateOrderCommand cmd) {
        // 同步查库存（强依赖，需要实时确认）
        List<InventorySnapshot> inventory = inventoryClient.batchCheck(
                cmd.items.stream().map(i -> new SkuCode(i.sku())).toList());
        // 用 OrderFactory 创建聚合根
        Order order = OrderFactory.create(
                new CustomerId(cmd.customerId()),
                cmd.items.stream().map(...).toList(),
                inventory);

        orderRepo.save(order);
        // Outbox：事务内写 outbox 表，异步发事件
        outboxRepo.save("order.created",
                order.getOrderId().value(),
                JSON.toJson(new OrderCreatedEvent(order)));
        return order.getOrderId().value();
    }
}

// 库存微服务（OHS 暴露 REST）
@RestController
@RequestMapping("/api/inventory")
public class InventoryController {
    private final InventoryService inventoryService;

    @PostMapping("/batch-check")
    public List<InventorySnapshot> batchCheck(@RequestBody List<String> skus) {
        return inventoryService.batchCheck(skus); // 只返回订单需要的字段
    }
}
```

运行结果：订单微服务通过 Feign 同步调用库存微服务（强依赖、需要实时性），通过 Outbox 异步发事件通知其他微服务（解耦、最终一致）。

## 完整示例二：真实项目场景
真实项目用 Saga 编排长流程（创建订单 → 扣库存 → 支付 → 物流），每个步骤是独立微服务的本地事务，失败时反向补偿。

```java
// Saga 编排器（Spring StateMachine 或 Seata Saga）
@Component
public class CreateOrderSaga {
    private final OrderService orderService;
    private final InventoryClient inventoryClient;
    private final PaymentClient paymentClient;
    private final ShippingClient shippingClient;

    public OrderAggregate create(CreateOrderCommand cmd) {
        // Step 1: 创建订单（本地事务）
        OrderAggregate order = orderService.create(cmd);
        try {
            // Step 2: 扣库存（Feign 调用库存微服务）
            inventoryClient.deduct(order.getItems());
            try {
                // Step 3: 发起支付（Feign 调用支付微服务）
                paymentClient.pay(order.getOrderId(), order.getTotalAmount());
                try {
                    // Step 4: 创建物流单（Feign 调用物流微服务）
                    shippingClient.createWaybill(order.getOrderId());
                } catch (Exception e) {
                    shippingClient.cancelWaybill(order.getOrderId()); // 补偿 4
                    paymentClient.refund(order.getOrderId());          // 补偿 3
                    inventoryClient.restore(order.getItems());        // 补偿 2
                    orderService.cancel(order.getOrderId());           // 补偿 1
                    throw e;
                }
            } catch (Exception e) {
                paymentClient.refund(order.getOrderId());          // 补偿 3
                inventoryClient.restore(order.getItems());        // 补偿 2
                orderService.cancel(order.getOrderId());           // 补偿 1
                throw e;
            }
        } catch (Exception e) {
            inventoryClient.restore(order.getItems());            // 补偿 2
            orderService.cancel(order.getOrderId());             // 补偿 1
            throw e;
        }
        return order;
    }
}
```

与示例一的区别：示例一只有「创建订单 + 同步查库存 + Outbox 事件」一步，示例二是完整 Saga 长流程（订单→库存→支付→物流），每一步失败都反向补偿。生产上建议用 Seata Saga 或 Spring StateMachine 自动生成补偿逻辑，避免手写多层 try-catch。

## 版本演进与差异对比

| 阶段 | 背景 | 关键变化 | 是否推荐 |
|---|---|---|---|
| Evans 2003 | 单体架构 | DDD 不涉及分布式 | 理解概念 |
| 2010-2015 SOA | 服务拆分但单体残留 | ESB + 共享数据库 | 避免共享数据库 |
| 2015-2020 微服务 | 容器化普及 | 1 限界上下文 → 1 微服务 + Saga/Outbox | 生产推荐 |
| 2020+ 云原生 | K8s + 可观测 | 微服务 + Service Mesh | 大规模推荐 |

**旧写法（共享数据库分布式事务）**：
```
// ❌ 订单和库存两个微服务共享一个 MySQL 库，用 @Transactional 跨库事务
// 实际上根本做不到，Spring 的 @Transactional 只在单 JVM 单 DataSource 下有效
@Transactional
public void createOrder() {
    orderRepo.save(order);       // 写 order 表
    inventoryRepo.deduct(...);  // 写 inventory 表
    // 两个微服务共享同一个 MySQL 库，其实已经不叫微服务了
}
```

**新写法（Saga + Outbox）**：
```java
// ✅ 订单微服务独立库，库存微服务独立库，跨库用 Saga 补偿
@Transactional
public String createOrder(CreateOrderCommand cmd) {
    Order order = orderFactory.create(...);
    orderRepo.save(order);           // 订单库
    outboxRepo.save("order.created", ...); // Outbox 表（同库同事务）
    return order.getOrderId().value();
}

// 库存微服务订阅 order.created 事件，执行本地扣库存事务
@RocketMQMessageListener(topic = "order-events")
public class InventoryOrderConsumer {
    public void onMessage(OrderCreatedEvent event) {
        inventoryService.deduct(event.items()); // 库存库本地事务
        outboxRepo.save("inventory.deducted", ...);
    }
}
```

## 常见误区与自测
1. **误区：拆微服务就是拆限界上下文**。错：先划限界边界（业务），再决定部署形态。反之为了拆服务而拆业务大概率失败。正确理解：限界上下文是模型边界，微服务是部署形态，不是一回事。
2. **误区：跨上下文可以用 Spring @Transactional 分布式事务**。错：Spring 的 @Transactional 只在单 JVM、单 DataSource 下有效。两个微服务即使共享一个 MySQL 库（违反微服务原则），跨微服务的调用也不共享同一个事务上下文。正确理解：跨上下文事务用 Saga/Outbox/TCC 替代。
3. **误区：所有跨上下文调用都应该用异步事件**。错：需要实时性、需要返回值的场景必须用同步（比如下单时必须实时确认库存够不够）。正确理解：同步用于强依赖即时验证，异步用于解耦弱依赖通知。
4. **误区：Saga 实现里的补偿事务不会失败**。错：补偿事务本身也可能失败（比如退款调用银行也超时）。正确做法：补偿失败要进死信队列（DLQ）+ 人工介入 + 告警。
5. **误区：Outbox 是多余的，直接发 MQ 就行**。错：直接发 MQ 会出现「事务提交成功但 MQ 没发出去」或「事务回滚了但 MQ 已发」的不一致。Outbox 是保证「本地事务 + 消息」最终一致的标准做法。

## 自测/面试问题及简答

Q：限界上下文和微服务的关系是什么？
A：先划限界边界（业务模型边界），再决定部署形态。1 个限界上下文早期可以是单体模块，中期变成 1 个微服务，后期可能进一步拆成多个微服务（CQRS 读写分离）。

Q：为什么不能跨上下文共享数据库？
A：违反限界上下文原则——共享数据库意味着边界没守住、两个上下文的模型揉在一起了，改一个影响另一个。正确做法：每个微服务独立数据库，跨上下文用 Saga/Outbox/TCC。

Q：Saga 和 TCC 的区别？
A：Saga 是长流程编排，补偿事务反向执行，适合业务流程型场景（下单→支付→物流）；TCC 是 Try-Confirm-Cancel 三阶段，预留资源再确认/补偿，适合金融核心的资源一致性场景（转账）。Saga 更常用、实现更简单。

Q：Outbox 怎么保证「本地事务 + 消息」一致？
A：在同一个本地事务内同时写业务表和 outbox 表，事务提交后定时扫 outbox 表发 MQ。事务回滚则 outbox 也回滚，保证两者原子性。MQ 发失败保持 PENDING 重试，保证最终一致。

Q：同步调用下游挂了怎么办？
A：三板斧：① Sentinel/Resilience4j 熔断快速失败；② fallback 返回兜底值；③ 降级逻辑（比如订单创建失败时提示用户稍后重试，而不是一直阻塞等待下游）。同时每个 Feign 客户端都要配 connectTimeout + readTimeout。

Q：Feign 调用库存超时了，订单已经创建了但库存扣不了，怎么办？
A：有两种策略：① 同步调用前如果库存是强依赖，超时则抛异常让订单也创建失败（由客户端补偿重试）；② 用异步事件——订单先创建，库存异步扣，扣失败则取消订单并通知用户。看业务能不能容忍「先下单后扣库存」的短暂不一致。

Q：为什么说 Saga 比 2PC 更适合微服务？
A：2PC 是阻塞式协议、协调者单点、参与者全程锁资源、任意一步超时或宕机都会整个卡住；Saga 是非阻塞的、每个步骤都是独立本地事务、通过事件驱动下一步、失败时反向补偿。微服务场景天然适合 Saga 的最终一致语义。

Q：Nacos 和 Sentinel 在分布式 DDD 里的作用？
A：Nacos 做服务注册发现和配置中心，微服务启动时自动注册到 Nacos，Feign 客户端动态发现服务地址并负载均衡。Sentinel 做限流、熔断、降级，防止下游慢或挂了引发雪崩，是分布式 DDD 容错的核心组件。

Q：为什么说「不要共享数据库」是微服务第一铁律？
A：共享数据库意味着两个微服务的模型揉在一起——一个微服务加字段要改 DDL、另一个微服务可能也要跟着改，版本发布相互阻塞；DBA 一个慢查询能同时打挂两个服务；团队边界被打破，康威定律失效。每个微服务独立数据库是守住限界边界的物理保障。

Q：什么情况下一个限界上下文要拆成多个微服务？
A：典型场景是 CQRS 读写分离——订单写操作量不大、但订单查询量可能是写操作的几十倍（列表、详情、聚合页、报表），可以拆成 order-write-service 和 order-query-service，写服务走领域模型 + 写库，查询服务直接查读库（甚至 ElasticSearch 搜索引擎）。', version = version + 1 WHERE knowledge_point_id = 1525;

UPDATE knowledge_card SET content = '## 零基础导读
- 这张卡片介绍 CQRS（读写分离）和 Event Sourcing（事件溯源），以及两者怎么和 DDD 联合使用，适合写多读少、或需要审计/时间旅行的业务场景。
- 前置知识：限界上下文、聚合根、领域事件（kp 1522/1523/1524）、分布式 DDD（kp 1525）。
- **概念地图**：
  - CQRS（Command Query Responsibility Segregation）
    - Command：写操作（增删改），走领域模型 + 写库
    - Query：读操作，直接查读库/搜索引擎
    - 好处：读写解耦、读操作不影响写库
  - Event Sourcing（事件溯源）
    - 聚合的持久化存事件流（不是存当前状态）
    - 当前状态 = 回放事件流重建
    - 好处：完整审计、时间旅行、投影灵活
  - 联合使用：ES 是写模型的持久化、CQRS 是读写分离

## 一句话理解
- CQRS 像餐厅：写模型（后厨）只负责做菜，读模型（菜单）只负责展示菜品，后厨和菜单解耦。Event Sourcing 像超市监控：不存「货架当前有多少货」，而是存「谁什么时候拿了多少、谁什么时候放了多少」，当前货架状态可以通过回放监控重建。
- 技术定义：**CQRS 是把系统分成 Command（写）和 Query（读）两条独立管道；Event Sourcing 是聚合的持久化形式从「存当前状态」变成「存事件流」**。

## 为什么需要它
- CQRS：订单列表、商品列表、仪表盘这些读请求占了 90%+ 流量，全部走写库会打挂主库；写库要维护复杂索引满足查询会拖慢写入。读写分离让写库专注事务、读库专注查询。
- Event Sourcing：需要审计（金融、支付、物流）、需要时间旅行（出 bug 了能看到每一步事件、能回放到任意时刻重放）、需要灵活投影（一个事件流可以投影成订单列表、统计报表、运营仪表盘）。
- 联合使用：ES 是 Command 侧的持久化（存事件流），CQRS 的读侧通过投影把事件流实时/异步转换成各种读模型。

## 核心概念逐个讲

1. **CQRS 的两条管道**
   - Command 管道（写）：HTTP POST/PUT/DELETE → Controller → Command 对象 → 应用服务 → 聚合根 → Repository → 写库（MySQL/PostgreSQL）。
   - Query 管道（读）：HTTP GET → Controller → Query 对象 → 读服务 → 读库/搜索引擎（MySQL 只读副本/ES/MongoDB）。
   - 关键：**读和写可以用完全不同的技术栈**，写用 MySQL + 事务保证一致性，读用 ES + 倒排索引保证查询性能。

2. **Event Sourcing 的事件流**
   聚合状态不持久化，持久化的是「发生过什么事件」。当前状态 = 从头回放所有事件。
   ```
   Order 事件流（append-only、不可变）：
   ┌─────────────────┬──────────┬──────────────┐
   │ event_id        │ type     │ data         │
   ├─────────────────┼──────────┼──────────────┤
   │ 1               │ created  │ {...}        │ ← 回放后 Order 进入 CREATED
   │ 2               │ item_add │ {...}        │ ← 回放后 Order.items 加了一个
   │ 3               │ paid     │ {...}        │ ← 回放后 Order 状态变 PAID
   │ 4               │ shipped  │ {...}        │ ← 回放后 Order 状态变 SHIPPED
   └─────────────────┴──────────┴──────────────┘
   当前状态 = 回放事件 1-4 得出
   ```
   - 事件只追加、不修改、不删除。
   - 聚合重建时如果事件太多（比如一个订单 100 个事件），可以定期做 Snapshot（存一个「快照看」），回放时从 Snapshot 开始。

3. **投影（Projection）**
   把事件流转换成读模型的过程。一个事件流可以投影成多个读模型。
   ```
   Order 事件流
      ├─ 投影 → OrderRead（MySQL，订单列表页用）
      ├─ 投影 → OrderStats（ClickHouse，运营报表用）
      └─ 投影 → OrderEs（Elasticsearch，搜索页用）
   ```

4. **CQRS + ES 联合架构**
   ```
              [写请求 / Command]
                      │
                      ▼
   [Command Pipeline] ───── [Event Store]
                      │
                      │ append events
                      ▼
                 [Event Bus]
                 │  │  │
                 │  │  └─▶ 投影 3 → Elasticsearch（搜索）
                 │  │
                 │  └────▶ 投影 2 → ClickHouse（报表）
                 │
                 └───────▶ 投影 1 → MySQL Read（列表页）

              [读请求 / Query]
                      │
                      ▼
                 [Query Pipeline]
                      │
                      ▼
   从各种读库/搜索引擎查数据
   ```

5. **Snapshot（快照）**
   事件太多回放慢。定期存快照（比如每 500 个事件存一个 Order 快照对象），重建时从最近的 Snapshot 开始回放后续事件。
   ```sql
   CREATE TABLE aggregate_snapshot (
     aggregate_id VARCHAR(64) PRIMARY KEY,
     version BIGINT NOT NULL,  -- 快照包含到哪个事件版本
     data MEDIUMTEXT NOT NULL   -- JSON 序列化的聚合根状态
   );
   ```

6. **实现框架**
   国内常用：Axon Framework（最成熟）、EventBus、Spring Events 简单实现。
   外部事件存储：MySQL（自实现 append-only 表）、PostgreSQL、EventStoreDB（专用）。

## 它是怎么工作的
电商订单的完整 CQRS + ES 流程：

**写侧（Command Pipeline）**
1. HTTP POST `/api/orders` → CreateOrderCommand
2. `OrderApplicationService.create(command)`
3. `OrderFactory.create(...)` 创建 Order 聚合根
4. 聚合根发布 `OrderCreated` 领域事件（内存里）
5. `EventStore.save(order.getUncommittedEvents())` 把事件追加到 event_streams 表（同一事务内）
6. EventStore 返回事件持久化结果，聚合根清除 uncommitted 列表

**读侧（Query Pipeline）**
1. EventStore 追加事件后，异步（或 Outbox + 定时）发布到 Event Bus
2. 每个 Projection 订阅事件：
   - `OrderListProjection`：收到 OrderCreated/Paid/Cancelled → 更新 MySQL 订单列表表
   - `OrderStatsProjection`：收到事件 → 累加到 ClickHouse 统计表
   - `OrderEsProjection`：收到事件 → 更新 Elasticsearch 索引
3. 用户访问 `/api/orders`（列表页）→ Query Pipeline → 直接查 MySQL 订单列表表（不走领域模型）
4. 用户访问 `/api/orders/123`（详情页）→ Query Pipeline → 从 Event Store 回放事件重建 Order 聚合根（或者直接查 MySQL 详情表）

**文字版流程图**：
```
[HTTP POST /api/orders]
          │
          ▼
[Command Pipeline]
  OrderApplicationService.create(cmd)
          │
          ▼
  OrderFactory.create(...) → Order Aggregate Root
          │
          │ publish OrderCreated Event
          ▼
  EventStore.append(OrderCreated)  ────► event_streams 表（append-only）
          │
          │ publish 到 Event Bus
          ▼
   ┌──────┼──────┐
   ▼      ▼      ▼
投影 1   投影 2  投影 3
MySQL   ClickHouse ES
订单表   统计表   搜索索引
   │      │      │
   ▼      ▼      ▼
[HTTP GET /api/orders] ───────► Query Pipeline ──► 直接查 MySQL 订单表
```

## 完整示例一：最小可运行

```java
// Event Store 实现（MySQL append-only 表）
@Repository
public class EventStore {
    private final JdbcTemplate jdbc;

    // 追加事件到事件流（append-only，不修改不删除）
    public void append(String aggregateType, String aggregateId,
                       List<DomainEvent> events, long expectedVersion) {
        jdbc.update(
                "INSERT INTO event_streams (aggregate_type, aggregate_id, " +
                "version, event_type, payload, created_at) " +
                "VALUES (?, ?, ?, ?, ?, NOW())",
                aggregateType, aggregateId, expectedVersion,
                events.get(0).getClass().getSimpleName(),
                JSON.toJson(events.get(0)));
        // 批量处理多个事件
        jdbc.batchUpdate(
                "INSERT INTO event_streams (aggregate_type, aggregate_id, " +
                "version, event_type, payload, created_at) " +
                "VALUES (?, ?, ?, ?, ?, NOW())",
                events.stream().skip(1).map(e -> {
                    long v = expectedVersion + events.indexOf(e) + 1;
                    return new Object[]{aggregateType, aggregateId, v,
                            e.getClass().getSimpleName(), JSON.toJson(e)};
                }).collect(Collectors.toList()));
    }

    // 从事件流重建聚合根
    public List<DomainEvent> load(String aggregateType, String aggregateId) {
        return jdbc.query(
                "SELECT event_type, payload FROM event_streams " +
                "WHERE aggregate_type = ? AND aggregate_id = ? ORDER BY version",
                new RowMapper<DomainEvent>() { ... },
                aggregateType, aggregateId);
    }
}

// Projection 示例（订单列表读模型投影）
@Component
public class OrderListProjection {
    private final OrderListRepository repo;

    // 订阅 OrderCreated 事件 → 更新 MySQL 订单列表表
    @EventListener
    public void onOrderCreated(OrderCreated event) {
        repo.upsert(new OrderListRow(
                event.orderId(), event.customerId(),
                event.totalAmount(), "CREATED", event.occurredOn()));
    }

    @EventListener
    public void onOrderPaid(OrderPaid event) {
        repo.updateStatus(event.orderId(), "PAID");
    }
}
```

## 完整示例二：真实项目场景
真实项目用 Snapshot 优化重建速度、用 Outbox 保证事件持久化与发布一致、Projection 异步执行。

```java
// 带 Snapshot 的 Event Store
public class EventStoreWithSnapshot {
    private final SnapshotRepository snapshotRepo;
    private final JdbcTemplate jdbc;

    public Order load(OrderId orderId) {
        // Step 1：找最近的 Snapshot
        Snapshot<Order> snapshot = snapshotRepo.findLatest("Order", orderId.value());
        long fromVersion = snapshot == null ? 0 : snapshot.version();

        // Step 2：从 Snapshot 开始回放后续事件
        Order order = snapshot == null ? new Order() : snapshot.state();
        List<DomainEvent> events = jdbc.query(
                "SELECT event_type, payload FROM event_streams " +
                "WHERE aggregate_type = ''Order'' AND aggregate_id = ? " +
                "AND version > ? ORDER BY version",
                aggregateId.value(), fromVersion);
        for (DomainEvent event : events) order.handle(event);
        return order;
    }

    // Step 3：定期做 Snapshot（比如每 500 个事件）
    public void saveSnapshot(Order order, long version) {
        snapshotRepo.save("Order", order.getOrderId().value(),
                version, JSON.toJson(order));
    }
}

// Projection 异步（@Async）避免阻塞主线程
@Component
public class AsyncOrderListProjection {
    private final OrderListRepository repo;
    private final ExecutorService executor = Executors.newFixedThreadPool(4);

    @EventListener
    public void onOrderCreated(OrderCreated event) {
        executor.submit(() -> {
            try {
                repo.upsert(...);
            } catch (Exception e) {
                // 投影失败进死信队列（DLQ），人工介入
                dlqRepo.save(event, e.getMessage());
            }
        });
    }
}
```

与示例一的区别：示例一没有 Snapshot、Projection 同步执行、投影失败直接抛；示例二有 Snapshot 优化重建速度、Projection 异步执行、失败进 DLQ，是生产级做法。

## 版本演进与差异对比

| 阶段 | 背景 | 关键变化 | 是否推荐 |
|---|---|---|---|
| DDD 原版 | 单体架构 | CQRS 是思想、ES 是补充 | 理解概念 |
| 2015+ ES 崛起 | Kafka + K8s 普及 | Axon/EventStoreDB 成熟 | 审计/时间旅行场景必用 |
| 2020+ CQRS 泛化 | 微服务读写差大 | 读写完全解耦、Projection 多样化 | 生产推荐 |

**旧写法（不分离，全走同一个 MySQL）**：
```java
// ❌ 列表查询走写库、全表扫描，拖慢写性能
@GetMapping("/api/orders")
public List<OrderDTO> listOrders() {
    List<Order> orders = orderRepo.findAll();
    // 领域模型转 DTO，写侧代码被读逻辑污染
    return orders.stream().map(...).toList();
}
```

**新写法（CQRS 分离）**：
```java
// ✅ 读侧直接查 MySQL 订单列表表（专门为查询优化的表）
// 不走领域模型、不走写库、不影响写性能
@GetMapping("/api/orders")
public List<OrderListDTO> listOrders(OrderListQuery query) {
    // 直接查 MySQL 订单列表表，加好索引
    return orderListRepo.findByCondition(query);
}
```

## 常见误区与自测
1. **误区：CQRS 就是用两个数据库（主从）**。错：主从是同一份数据的物理复制，CQRS 是逻辑上的读写分离——读模型和写模型可以完全不同的表结构、不同的数据库、不同的技术栈。正确理解：CQRS 的核心是**写模型（领域模型 + 事件）和读模型（面向查询优化的表/索引）分离**，不是简单主从。
2. **误区：Event Sourcing 就是存一堆事件就行**。错：还需要 Snapshot 优化重建速度、Projection 把事件流转换成可读的读模型、Schema 演进策略（旧事件 Schema 变了怎么兼容）。正确理解：ES 不只是 append-only 表，是完整事件驱动架构的核心。
3. **误区：CQRS+ES 适合所有项目**。错：简单 CRUD 项目不需要 CQRS+ES，增加了复杂度（Projection 一致性问题、调试难、Schema 演进）。正确理解：适合写多读少或需要审计/时间旅行的场景（金融、支付、物流、游戏对战）。
4. **误区：Projection 失败可以丢事件**。错：Projection 是最终一致性，失败要进 DLQ + 告警 + 人工介入重放。正确理解：每个 Projection 都要幂等处理（按事件 version 去重）、失败兜底。
5. **误区：ES 的 event_streams 表可以加索引方便查询**。错：事件流表是 append-only，唯一索引是 `(aggregate_id, version)`，其他索引不要加（会影响写性能）。需要查询事件流历史的，单独建查询表。

## 自测/面试问题及简答

Q：CQRS 和主从复制有什么区别？
A：主从是同一份数据的物理复制（同 Schema、同表结构）；CQRS 是逻辑上的读写分离——写模型和读模型 Schema 可以完全不同、可以用不同技术栈。CQRS 核心是写侧走领域模型、读侧直接查读模型。

Q：Event Sourcing 为什么要做 Snapshot？
A：重建聚合根需要回放所有事件，如果一个聚合有几千个事件，每次重建都要查几千行、执行几千次 handle 逻辑，性能差。Snapshot 相当于「快照看」，定期存一份聚合当前状态（比如每 500 个事件），重建时从 Snapshot 开始回放后续事件，速度快很多。

Q：Projection 是实时的还是异步的？
A：两者都有。同步 Projection（@EventListener）保证写提交后立刻更新读模型，但拖慢写延迟；异步 Projection（Outbox + MQ + 定时）写提交后异步更新读模型，读模型有短暂延迟（毫秒到秒级）但不影响写性能。生产上推荐异步。

Q：Event Sourcing 的 Schema 演进怎么做？
A：旧事件 JSON 结构变了怎么办？两种策略：① 事件里带 version 字段，Projection 里判断 version 做兼容解析；② 用 Compatibility Pack——新 Projection 同时兼容新旧版本的事件格式。绝对不要修改旧事件（append-only 原则）。

Q：CQRS 的写侧和读侧可以用不同的数据库吗？
A：完全可以。写侧用 MySQL（事务 + 强一致）；读侧可以用 Elasticsearch（倒排索引、全文搜索）、ClickHouse（OLAP 分析）、MongoDB（灵活查询）、甚至 Redis（热点缓存）。这正是 CQRS 的威力——读写解耦、各自最优。

Q：Event Sourcing 怎么和 Outbox 配合？
A：Event Store 追加事件（和业务操作同事务）后，把事件写到 Outbox 表（同事务），Outbox 定时扫表发 MQ，Projection 订阅 MQ 更新读模型。这条链路保证了「事件持久化 → 读模型更新」的最终一致。

Q：为什么说 CQRS 的读侧不能走领域模型？
A：领域模型是为写逻辑设计的（聚合根维护不变量），用它做读操作会：① 加载过多数据（聚合根带一堆子实体）；② 绕开写侧业务逻辑但又依赖写侧模型定义，耦合；③ 性能差（领域模型加载 + 转 DTO）。读侧就应该直接查面向查询优化的读模型。

Q：CQRS+ES 有哪些缺点？
A：① 复杂——两套模型（写+读）+ 事件流 + Projection，增加系统复杂度；② 读模型有延迟（最终一致），不能用于强实时场景；③ 调试难（异步 + 多套模型）；④ 事件 Schema 演进麻烦；⑤ 团队要同时懂 DDD + 事件驱动 + 读写分离，门槛高。

Q：一个订单聚合根已经 2000 个事件了，重建一次要 5 秒，怎么优化？
A：① 加 Snapshot（每 500 事件存一个快照，重建时从最近快照开始）；② 限制聚合大小（聚合太大拆成多个小聚合，每个聚合事件数少）；③ 读写分离（详情页直接查 MySQL 读模型，不走 ES 回放）。

Q：CQRS 的 Command 和 Query 应该怎么命名？
A：Command 用动词（CreateOrder、PayOrder、CancelOrder），是命令式的、可能有副作用；Query 用名词（GetOrder、ListOrders、OrderStats），是查询式的、无副作用。类名都用 Command/Query 后缀：CreateOrderCommand、ListOrdersQuery。', version = version + 1 WHERE knowledge_point_id = 1526;

UPDATE knowledge_card SET content = '## 零基础导读
- 这张卡片整理 DDD 落地最常见的 6 大反模式和避坑指南，帮你在实战中避开伪 DDD、贫血模型、过度设计等陷阱。
- 前置知识：战略设计（kp 1522）、战术设计（kp 1523）、领域服务（kp 1524）、分布式落地（kp 1525）、CQRS+ES（kp 1526）。
- **概念地图**：
  - 反模式 6 条
    - 伪 DDD（DDD Lite）：Repository 变 DAO
    - 万能聚合：聚合包含过多实体
    - 跨聚合事务：聚合之间用 @Transactional 耦合
    - 贫血模型：Model 只有字段，Service 堆业务逻辑
    - 过度设计：简单业务硬套复杂 DDD
    - 模型复用：领域模型同时做持久化 + API
  - 避坑 3 条
    - 先事件风暴再写代码
    - 聚合尽量小
    - 分阶段演进

## 一句话理解
- 伪 DDD 就像买了件 DDD 外套（命名叫 OrderRepository、叫 AggregateRoot），但里面穿的是 DAO 内衣（Repository 继承 JpaRepository、直接返回 Entity）。万能聚合就像一个人管理一个公司 50 个部门，累死还搞不好。
- 技术定义：**DDD 反模式是指用了 DDD 的名词但没真正落地 DDD 的核心思想，或过度套 DDD 模板导致复杂度远超业务收益的设计**。

## 为什么需要避坑
DDD 的学习曲线很陡，团队很容易「知道名词但没理解本质」，写出一堆「叫 DDD 但不是 DDD」的代码，比不用 DDD 还糟。避坑的价值：
1. **识别伪 DDD**——快速判断代码是否真的是 DDD。
2. **把握度**——什么时候该用 DDD、什么时候不用、什么时候用一半就行。
3. **防止过度设计**——不要为了「显得专业」而硬套领域服务/事件溯源/Saga。

## 核心反模式逐个讲

### 反模式 1：伪 DDD（DDD Lite）
**症状**：Repository 接口继承了 JpaRepository、Repository 返回 Entity 而不是领域对象、领域层里到处是 @Table 注解的 JPA Entity。
**为什么错**：Repository 在领域层（domain package）定义，却继承了 Spring Data JPA 的接口，领域层直接依赖了基础设施层。分层架构被打破。
**正确做法**：
```java
// ❌ 伪 DDD：Repository 继承 JpaRepository，返回 Entity
public interface OrderRepository extends JpaRepository<OrderEntity, Long> {}

// ✅ 真正 DDD：Repository 接口在 domain 包，返回领域对象
// domain 包
public interface OrderRepository {
    Optional<Order> findById(OrderId id);
    void save(Order order);
}
// infrastructure 包（实现）
@Repository
public class OrderRepositoryImpl implements OrderRepository {
    private final OrderJpaRepository jpa; // 这个 JpaRepository 是 infrastructure 自己的接口
    public Optional<Order> findById(OrderId id) {
        return jpa.findById(id.value()).map(OrderAssembler::toDomain);
    }
}
```

### 反模式 2：贫血模型
**症状**：所有业务逻辑堆在 Service 里，Model 只有字段 + getter/setter。
**为什么错**：业务规则散落在各个 Service 方法里，同一个规则可能被复制粘贴几十次、改一处漏一处；聚合根的不变量没人维护。
**正确做法**：业务规则在模型上，应用服务只编排。

### 反模式 3：万能聚合
**症状**：一个聚合根下面挂了 Order、Payment、Shipment、Refund、Coupon、Address 全部实体，几十张表、几百个字段。
**为什么错**：① 锁范围太大（改任何一个子实体都要锁住整个聚合）；② Repository 写操作极慢（要级联更新几十张表）；③ 聚合边界模糊，外部直接操作子实体绕过聚合根。
**正确做法**：聚合尽量小，1 根 + 0-2 个子实体。其他实体各自是独立聚合，跨聚合用 ID 引用 + Saga 协调。

### 反模式 4：跨聚合本地事务
**症状**：`@Transactional` 里同时调 `orderRepo.save()` + `inventoryRepo.deduct()` + `paymentRepo.pay()`，三个聚合在一个本地事务里。
**为什么错**：① 违反聚合独立原则；② 微服务拆后这些 Repository 根本不在一个 JVM 一个 DataSource，@Transactional 跨微服务无效；③ 锁范围大、性能差。
**正确做法**：每个聚合一个本地事务，跨聚合用 Saga/Outbox/TCC（kp 1525）。

### 反模式 5：过度设计
**症状**：订单业务里有个「订单取消」功能，硬套 Event Sourcing + CQRS + Saga + TCC，取消一个订单触发 5 个事件、投影 3 个表、编排 4 个补偿步骤。
**为什么错**：引入的复杂度远超业务收益。团队 3 个人还在单体阶段，用 Saga 就要引入 Seata/RocketMQ、写投影、配死信队列，运维成本翻几倍。
**正确做法**：DDD 是渐进式的。早期单体里，CQRS 可以用两个 Service 包（OrderCommandService / OrderQueryService），Outbox 可以用 ApplicationEventPublisher，等业务量上来再逐步升级。

### 反模式 6：领域模型复用做持久化 + API
**症状**：同一个 Order 类同时加了 `@Table`（JPA 持久化）、`@RestController.RequestBody`（API 入参）、`@JsonView`（序列化）注解。
**为什么错**：一个类承担三种职责，改一个地方影响另外两个；持久化字段和 API 字段可能不一样（DB 有 internal 字段、API 要对外隐藏）。
**正确做法**：三层模型分离——Entity（JPA 持久化）、Domain（领域模型，纯 POJO）、DTO（API 入参出参），用 Assembler 互相转换。

## 它是怎么工作的
识别 DDD 是否「真落地」的 5 个快速检查项：

1. **分层检查**：domain 包能不能单独编译、不依赖 Spring、不依赖 JPA？能就过，不能就伪 DDD。
2. **聚合边界检查**：每个聚合有多少实体？超过 3 个就该考虑拆分。
3. **贫血模型检查**：业务逻辑（if/else 规则、计算、校验）是写在 Service 里还是写在聚合根的方法里？在 Service 里就贫血。
4. **事务边界检查**：一个 @Transactional 里操作了几个不同的聚合根？超过 1 个就该考虑 Saga/Outbox。
5. **渐进式检查**：当前业务阶段是「单体 10k 行代码」还是「微服务 100 个实例」？前者硬套 CQRS+ES 就是过度设计。

**文字版决策树**：
```
               [要不要用 DDD？]
                      │
                      ├─ 业务简单（CRUD、小工具） → 不用 DDD，直接 MyBatis + Service
                      │
                      └─ 业务复杂（多个角色、多条流程、业务规则多）
                               │
                               ▼
               [DDD 三阶段渐进]
                      │
         ┌────────────┼────────────┐
         ▼            ▼            ▼
     阶段 1         阶段 2        阶段 3
     单体包分层     拆微服务       CQRS + ES
     domain/        限界上下文    事件驱动
     application/   → 微服务      Outbox + MQ
     infrastructure/  Saga 补偿
```

## 完整示例一：伪 DDD 的典型代码

```java
// ❌ 典型伪 DDD（DDD Lite）
// domain 包
public interface OrderRepository extends JpaRepository<OrderEntity, Long> {
    // 直接继承了 Spring Data JPA，领域层依赖了 infrastructure
}

// OrderEntity 既是持久化 Entity 又是 API 入参又是领域对象
@Entity                              // 持久化注解
@Table(name = "order")
public class OrderEntity {
    @Id private Long id;
    @Column private BigDecimal total;
    @Column private String status;
    // 只有字段 + getter/setter，没有业务行为
}

// Service 里堆满业务规则（贫血模型）
@Service
public class OrderService {
    @Autowired OrderRepository repo;
    public void addItem(Long orderId, String sku, BigDecimal price, int qty) {
        OrderEntity order = repo.findById(orderId).orElseThrow();
        List<OrderItemEntity> items = order.getItems();
        items.add(new OrderItemEntity(null, order.getId(), sku, price, qty));
        // 不变量在 Service 里算，不是在 Order 里
        BigDecimal total = items.stream().map(...).reduce(BigDecimal.ZERO, BigDecimal::add);
        order.setTotal(total);
        repo.save(order);
    }
    public void cancel(Long orderId) {
        OrderEntity order = repo.findById(orderId).orElseThrow();
        // 业务规则也堆在 Service 里
        if ("PAID".equals(order.getStatus()) || "SHIPPED".equals(order.getStatus())) {
            throw new IllegalStateException("已支付/已发货不能取消");
        }
        order.setStatus("CANCELLED");
        repo.save(order);
    }
}
```

## 完整示例二：重构为真正 DDD

```java
// ✅ 真正 DDD：三层分离、聚合根维护不变量
// === domain 包（纯 POJO，无 Spring 注解）===
public interface OrderRepository {
    Optional<Order> findById(OrderId id);
    void save(Order order);
}

public class Order { // 聚合根，纯 POJO
    private List<OrderItem> items = new ArrayList<>();
    private Money total;
    private Status status;

    public void addItem(SkuCode sku, Money price, int qty) {
        items.add(new OrderItem(sku, price, qty));
        recalcTotal(); // 不变量在聚合根里维护
    }

    public void cancel() {
        if (status == Status.PAID || status == Status.SHIPPED)
            throw new IllegalStateException("已支付/已发货不能取消");
        this.status = Status.CANCELLED; // 业务规则在聚合根里
    }

    private void recalcTotal() { /* 遍历 items 算 total */ }
}

// === infrastructure 包（Repository 实现）===
@Repository
public class OrderRepositoryImpl implements OrderRepository {
    private final JdbcTemplate jdbc;

    public Optional<Order> findById(OrderId id) {
        return OrderAssembler.toDomain(jdbc.queryForMap(/* ... */));
    }
    public void save(Order order) {
        jdbc.update(/* upsert + item batch insert */);
    }
}

// === application 包（应用服务，编排 + 事务）===
@Service
public class OrderApplicationService {
    private final OrderRepository orderRepo;

    @Transactional
    public void addItem(String orderId, String sku, BigDecimal price, int qty) {
        Order order = orderRepo.findById(new OrderId(orderId)).orElseThrow();
        order.addItem(new SkuCode(sku), Money.of(price, Currency.CNY), qty);
        orderRepo.save(order); // 应用服务只编排，不写业务规则
    }
}

// === interfaces 包（Controller + DTO）===
@RestController
@RequestMapping("/api/orders")
public class OrderController {
    private final OrderApplicationService service;

    @PostMapping("/{orderId}/items")
    public void addItem(@PathVariable String orderId, @RequestBody AddItemCommand cmd) {
        service.addItem(orderId, cmd.sku(), cmd.price(), cmd.qty());
    }
}
```

与示例一的区别：示例一违反了分层（domain 依赖 Spring Data JPA）、贫血模型（业务规则堆 Service）、领域模型复用（Entity 同时做持久化和 API 入参）三大反模式；示例二修正了这三点，是真 DDD。

## 版本演进与差异对比

| 阶段 | 背景 | 关键变化 | 是否推荐 |
|---|---|---|---|
| Evans 2003 | 单体架构 | DDD 是一套完整方法论 | 理解概念 |
| 2010-2015 Spring Data | ORM 普及 | JpaRepository 诱导贫血模型 | 警惕贫血模型 |
| 2015-2020 微服务 | 架构复杂度上去 | 事件风暴 + Saga/Outbox | 生产推荐 |
| 2020+ 渐进式 | 团队踩坑多了 | DDD 是渐进式的、不是全有或全无 | 强烈推荐 |

## 常见误区与自测
1. **误区：DDD 适用于所有项目**。错：简单 CRUD 项目用 DDD 增加了不必要的复杂度。正确理解：DDD 适合业务规则多、角色多、流程复杂的系统（电商、金融、物流、游戏）。
2. **误区：DDD 一定要拆成很多微服务**。错：DDD 先划业务边界（限界上下文），再决定部署形态。早期一个单体里按 DDD 包分层也是 DDD。正确理解：DDD 是业务建模方法论，微服务是部署形态，不是一回事。
3. **误区：DDD 是银弹，用了就不踩坑**。错：DDD 本身有学习成本，没理解本质就套模板反而坏事。正确理解：DDD 解决的是复杂业务建模问题，不解决性能问题、不解决运维问题、不解决团队问题。
4. **误区：所有领域对象都要建 Repository 接口**。错：只有聚合根需要 Repository。值对象内嵌在聚合里，随聚合一起持久化。正确理解：Repository 只暴露聚合根的增删改查，值对象不需要独立 Repository。
5. **误区：DDD 不能和 JPA/MyBatis 一起用**。错：JPA/MyBatis 是基础设施层实现工具，可以用来实现 domain 层的 Repository 接口。正确理解：三层分离——domain 层定义 Repository 接口，infrastructure 层用 JPA/MyBatis 实现，两层分开。
6. **误区：Saga 是唯一的分布式事务方案**。错：还有 Outbox（本地事务 + 消息，最简单最推荐）、TCC（Try-Confirm-Cancel，最严格）、2PC（两阶段提交，阻塞）。正确理解：Outbox 是解耦一致性的首选，Saga 是长流程的首选，TCC 是金融核心的首选。

## 自测/面试问题及简答

Q：怎么快速判断一个项目是不是真 DDD？
A：查 5 点：① domain 包能不能脱离 Spring/JPA 独立编译？能就过。② 业务规则（if/else 校验、计算）是写在聚合根方法里还是 Service 里？在聚合根里就过。③ 一个 @Transactional 里操作了几个聚合根？≤1 就过。④ Repository 接口在 domain 包还是 infrastructure 包？在 domain 包就过。⑤ 聚合根下面挂了多少实体？≤2 就过。

Q：什么是 DDD Lite（伪 DDD）的典型特征？
A：最典型：Repository 继承 JpaRepository、Entity 既是持久化又是领域对象、业务逻辑堆 Service、分层被打破。叫 DDD 的名字但没落地 DDD 的核心思想（统一语言、限界上下文、聚合边界、充血模型）。

Q：中小型项目（10-30 人、单体）该怎么用 DDD？
A：按包分层就够了——在单体里按限界上下文分 package（com.example.order、com.example.payment），每个上下文内部按 domain/application/infrastructure/interfaces 分层。不需要急着拆微服务、不需要 CQRS、不需要 Event Sourcing。先把业务边界守住，后续再演进。

Q：过度设计的具体表现？
A：典型：3 个 Spring Boot 微服务 + 5 个 MQ Topic + 10 张 Outbox 表 + Saga 编排器 + Event Sourcing 事件流表 + 3 个 Projection 读模型 → 业务其实只是一个 CRUD 管理系统，这些全是多余的。复杂度远超业务收益就是过度设计。

Q：聚合里面到底能不能有子实体？
A：可以，但要满足两个条件：① 子实体生命周期和聚合根一致（聚合根没了子实体也没了）；② 外部不能直接操作子实体，必须通过聚合根方法。典型：Order （聚合根）和 OrderItem（子实体）。

Q：DDD 和 Hexagonal Architecture（六边形/洋葱架构）是什么关系？
A：六边形架构是分层架构的一种，核心思想是「业务代码不依赖基础设施、依赖倒置」；DDD 是业务建模方法论。两者互补——DDD 告诉你业务怎么分限界上下文、怎么建聚合；六边形架构告诉你每个上下文内部怎么分层。生产上 DDD + 六边形架构是黄金组合。

Q：Repository 接口应该怎么写？
A：domain 包定义、只暴露聚合根的增删改查、返回领域对象、不暴露持久化细节。正确示例：`Optional<Order> findById(OrderId id); void save(Order order); void remove(Order order);`。错误示例：继承 JpaRepository、返回 Entity、暴露 deleteByStatus 这种数据库细节方法。

Q：值对象一定要用 record 吗？
A：Java 16+ 推荐用 record（不可变、自动 equals/hashCode、构造器校验），Java 8 时代用 class 也能写不可变（所有字段 final + 不提供 setter）。record 更简洁但不是强制。

Q：DDD 的「统一语言」怎么在团队里落地？
A：三步：① 业务方和技术方一起事件风暴，把业务术语全列出来、逐个定义清楚；② 把术语写成团队共享的术语表（Wiki 或 README）；③ 代码里严格用业务术语命名——包名、类名、方法名、表名都用业务方的语言，不要用 User 要用 Customer，不要用 SaleRecord 要用 Order。术语表和代码不一致就说明统一语言没落地。

Q：如果团队一半人反对用 DDD，另一半人要，怎么办？
A：先在一个限界上下文（比如订单）试 DDD，其他上下文保持原样。试点成功（业务规则更清晰、代码更好改）再推其他上下文。DDD 不是全有或全无，可以渐进式引入。不要在团队意见没对齐时强推。', version = version + 1 WHERE knowledge_point_id = 1527;
