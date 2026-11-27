-- V49: AI 原理与大模型工程（领域 85、知识点 1579-1590、题目 6061-6096）
-- 本迁移仅写入静态学习内容，不连接外部 AI 服务；知识卡 ID 由数据库自增。

INSERT INTO knowledge_domain (id, name, tech_stack, sort_order) VALUES
(85, 'AI 原理与大模型工程', 'ai', 85);

INSERT INTO knowledge_point (id, domain_id, parent_id, name, difficulty, frequency, description) VALUES
(1579, 85, 0, '机器学习任务与数据划分', 3, 5, '监督与无监督任务、训练验证测试集、数据泄漏、分组与时间切分、分类指标'),
(1580, 85, 0, '过拟合与正则化', 4, 5, '泛化误差、偏差方差、L1/L2、早停、Dropout、训练与推理行为差异'),
(1581, 85, 0, '神经网络与反向传播', 4, 5, '张量维度、前向计算、链式法则、Softmax交叉熵、梯度更新与数值稳定'),
(1582, 85, 0, 'Transformer与自注意力', 5, 5, 'QKV投影、缩放点积注意力、多头、因果掩码、位置编码与计算复杂度'),
(1583, 85, 0, 'Tokenizer与上下文窗口', 4, 5, '子词切分、特殊Token、模型相关计数、上下文预算、截断与长上下文策略'),
(1584, 85, 0, '预训练/SFT/偏好优化', 5, 5, '下一Token预训练、指令监督微调、偏好对齐、交叉熵、困惑度与数据治理'),
(1585, 85, 0, 'Embedding与相似度', 4, 5, '向量表示、余弦与点积和欧氏距离、归一化、向量检索与阈值校准'),
(1586, 85, 0, 'RAG切分检索与重排', 5, 5, '文档切分、稠密稀疏混合召回、重排、上下文构造、检索指标与事实边界'),
(1587, 85, 0, 'Function Calling与Agent', 5, 5, '结构化工具请求、宿主校验与执行、Agent状态循环、权限、幂等与停止条件'),
(1588, 85, 0, 'LoRA与参数高效微调', 5, 4, '低秩增量、缩放与目标层、可训练参数、适配器合并、量化基座与显存构成'),
(1589, 85, 0, '推理/KV Cache/量化', 5, 5, 'Prefill与Decode、KV Cache维度与显存、连续批处理、量化公式与质量校准'),
(1590, 85, 0, 'AI评估/观测与安全', 5, 5, '离线在线评估、质量与检索指标、全链路观测、提示注入、数据外泄与安全发布');

INSERT INTO knowledge_card (knowledge_point_id, title, content, source_ref) VALUES
(1579, '机器学习任务与数据划分：先固定评估边界，再训练模型', '## 核心概念
机器学习先要把业务目标翻译成任务：**分类**预测离散类别，**回归**预测连续值，**排序**学习相对次序，**聚类**在没有目标标签时探索结构，**自监督学习**则从数据自身构造训练信号。特征 `X`、标签 `y`、样本归属和时间戳必须在建模前定义清楚。

- **训练集**用于拟合参数；**验证集**用于模型、超参数和阈值选择；**测试集**只在方案冻结后做最终或阶段性独立评估。反复查看测试集并调整方案，会让它事实上参与选择。
- **数据泄漏**指训练时获得了评估或上线时不可合法获得的信息。在全体数据上拟合归一化、特征选择、重采样或目标编码，再切分数据，也会造成泄漏。
- **切分方式**要匹配部署过程：独立同分布样本可随机或分层切分；同一用户、患者或设备有多条记录时按组分切；预测未来时按时间切分，并让验证和测试位于训练之后。
- **指标要对应错误代价**。二分类中 `Precision = TP / (TP + FP)` 问预测为正的样本有多少是真的，`Recall = TP / (TP + FN)` 问真实正例找回了多少；分母为零时应按预先约定处理并披露，不能静默当作满分。

## 从数据到可信评估的流程
```mermaid
flowchart TD
    A[定义样本 标签 时间与上线可用特征] --> B{样本是否有组或时间依赖}
    B -->|独立样本| C[随机或分层切分]
    B -->|同组多条| D[按组切分]
    B -->|预测未来| E[按时间前后切分]
    C --> F[仅用训练集拟合预处理和模型]
    D --> F
    E --> F
    F --> G[验证集选择超参数与阈值]
    G --> H[冻结完整流水线]
    H --> I[测试集评估并做分片与误差分析]
```

## 真实可运行 Python 示例：避免预处理泄漏
下面仅使用标准库，演示**先从训练集估计均值和标准差，再变换测试集**，并用最近邻做分类。它刻意保持短小，只用于验证数据边界；真实项目还需要验证集、分层或分组策略和足够大的样本。
```python
samples = [
    ([0.0, 10.0], 0), ([0.1, 11.0], 0),
    ([1.0, 30.0], 1), ([1.1, 32.0], 1),
    ([0.2, 9.0], 0), ([0.3, 12.0], 0),
    ([0.9, 29.0], 1), ([1.2, 31.0], 1),
    ([0.15, 10.5], 0), ([1.05, 30.5], 1),
    ([0.25, 11.5], 0), ([1.15, 33.0], 1),
]
train, test = samples[:8], samples[8:]
width = len(train[0][0])
mean = [sum(row[0][j] for row in train) / len(train) for j in range(width)]
std = []
for j in range(width):
    variance = sum((row[0][j] - mean[j]) ** 2 for row in train) / len(train)
    std.append(variance ** 0.5 or 1.0)

def transform(x):
    return [(x[j] - mean[j]) / std[j] for j in range(width)]

def predict(x):
    z = transform(x)
    return min(train, key=lambda row: sum(
        (a - b) ** 2 for a, b in zip(z, transform(row[0]))
    ))[1]

truth = [y for _, y in test]
pred = [predict(x) for x, _ in test]
tp = sum(p == 1 and y == 1 for p, y in zip(pred, truth))
fp = sum(p == 1 and y == 0 for p, y in zip(pred, truth))
fn = sum(p == 0 and y == 1 for p, y in zip(pred, truth))
precision = tp / (tp + fp) if tp + fp else 0.0
recall = tp / (tp + fn) if tp + fn else 0.0
print({"预测": pred, "真实": truth, "精确率": precision, "召回率": recall})
```

## 方案对比
| 切分或评估方案 | 适用前提 | 主要收益 | 主要风险与检查 |
|---|---|---|---|
| 随机切分 | 样本近似独立且与部署同分布 | 实现简单 | 近重复样本可能跨集合；应先查重 |
| 分层切分 | 类别比例需要在小数据上保持 | 降低类别比例偶然波动 | 不能替代组和时间约束 |
| Group 切分 | 同一实体的记录不能跨集合 | 测量对新实体的泛化 | 组大小不均会造成指标方差 |
| 时间切分或滚动回测 | 上线时用历史预测未来 | 更接近真实时间泛化 | 要保留特征可获时间，防止未来信息穿越 |
| 交叉验证 | 数据较少且需要稳定选择模型 | 更充分利用训练开发数据 | 组、时间与预处理约束必须放进每一折 |

## 常见误区
1. **先全量标准化再切分。** 测试分布已经影响训练预处理，应让预处理仅在每个训练折上拟合。
2. **把同一用户相邻记录随机分到训练和测试。** 模型可能靠记住实体获得虚高成绩，应使用组切分。
3. **准确率越高业务一定越好。** 类别不平衡或漏报代价高时，要同时看精确率、召回率、PR 曲线、校准和分片指标。
4. **测试集反复使用仍是完全独立评估。** 一旦根据它修改特征或阈值，就需要新的独立数据确认。

## 实战清单
- [ ] 写清单样本、预测时点、标签生成窗口及上线时实际可用字段。
- [ ] 按实体、时间、重复样本和业务分片检查依赖，再选择切分策略。
- [ ] 把 imputer、缩放、特征选择、重采样和模型放入仅拟合训练折的流水线。
- [ ] 将超参数与阈值选择限制在训练开发阶段，保留冻结后的测试评估记录。
- [ ] 同时报告样本量、置信波动、精确率、召回率及关键人群或时间分片。
- [ ] 保存数据版本、切分键和随机种子，使训练与评估结果可复现。

', 'scikit-learn 模型评估与常见数据泄漏文档；Google Machine Learning Crash Course 数据划分与分类指标');

INSERT INTO knowledge_card (knowledge_point_id, title, content, source_ref) VALUES
(1580, '过拟合与正则化：用验证证据约束模型复杂度', '## 核心概念
**过拟合**是模型在训练数据上表现很好，却在同分布的新样本上明显变差；**欠拟合**则是训练和验证表现都不足。模型容量、特征噪声、数据量、训练时长和分布漂移都会影响差距，不能只凭一条训练损失曲线下结论。

- **L2 正则**：以平方损失为例，`J(w) = L_data(w) + λ Σ_j w_j²`，让权重更平滑地收缩；偏置是否惩罚由实现与配置决定。
- **L1 正则**：`J(w) = L_data(w) + λ Σ_j |w_j|`，常产生更稀疏的解，但稀疏不等于自动完成可靠的因果特征选择。
- **早停**：依据验证指标停止训练并恢复最佳检查点。早停已经把验证集用于选择，最终仍需测试集。
- **Dropout**：训练时随机丢弃激活，减少共适应；推理时必须关闭随机丢弃。采用 inverted dropout 的实现常在训练时把保留激活除以保留概率 `p`，使期望尺度一致；若实现采用训练后缩放，则具体缩放位置不同。
- **数据增强与更多数据**：在增强不破坏标签语义且贴近真实变化时，往往比单纯减小模型更直接地改善泛化。

## 正则化选择流程
```mermaid
flowchart TD
    A[固定无泄漏训练 验证 测试切分] --> B[建立欠拟合与过拟合基线]
    B --> C[同时观察训练与验证曲线]
    C --> D{主要问题}
    D -->|两者都差| E[检查特征 容量 优化与标签]
    D -->|训练好验证差| F[检查泄漏 分布与模型容量]
    F --> G[尝试数据增强 L1或L2 Dropout 早停]
    E --> H[验证集选择方案与最佳检查点]
    G --> H
    H --> I[冻结后在测试集与业务分片复验]
```

## 真实可运行 Python 示例：岭回归闭式解
以下标准库代码对多项式回归加 L2，使用 `(ΦᵀΦ + λD)w = Φᵀy`，其中 `D` 对截距项取 0、其余对角项取 1。示例数据只用于观察训练与独立测试误差，不构成调参结论。
```python
import math

def features(x, degree):
    return [x ** j for j in range(degree + 1)]

def solve(matrix, vector):
    a = [row[:] + [value] for row, value in zip(matrix, vector)]
    n = len(vector)
    for col in range(n):
        pivot = max(range(col, n), key=lambda row: abs(a[row][col]))
        a[col], a[pivot] = a[pivot], a[col]
        if abs(a[col][col]) < 1e-12:
            raise ValueError("矩阵奇异，请增大正则或降低阶数")
        for row in range(n):
            if row == col:
                continue
            factor = a[row][col] / a[col][col]
            for k in range(col, n + 1):
                a[row][k] -= factor * a[col][k]
    return [a[i][n] / a[i][i] for i in range(n)]

def fit_ridge(xs, ys, degree, lam):
    phi = [features(x, degree) for x in xs]
    size = degree + 1
    gram = [[sum(row[i] * row[j] for row in phi) for j in range(size)]
            for i in range(size)]
    for j in range(1, size):
        gram[j][j] += lam
    target = [sum(row[i] * y for row, y in zip(phi, ys)) for i in range(size)]
    return solve(gram, target)

def mse(model, xs, ys):
    return sum((sum(w * f for w, f in zip(model, features(x, len(model) - 1))) - y) ** 2
               for x, y in zip(xs, ys)) / len(xs)

train_x = [-1.0 + 2.0 * i / 11 for i in range(12)]
train_y = [0.3 * x - 0.2 * x * x + 0.03 * math.sin(7 * x) for x in train_x]
test_x = [-0.95 + 1.9 * i / 16 for i in range(17)]
test_y = [0.3 * x - 0.2 * x * x for x in test_x]
for lam in [0.0, 0.01]:
    model = fit_ridge(train_x, train_y, degree=5, lam=lam)
    print(lam, round(mse(model, train_x, train_y), 6),
          round(mse(model, test_x, test_y), 6))
```

## 方案对比
| 方法 | 作用位置 | 训练时 | 推理时 | 适用与代价 |
|---|---|---|---|---|
| L2 / 权重衰减 | 参数或更新规则 | 抑制过大权重 | 不增加随机操作 | 实现广；λ需用验证集选择，具体优化器解耦方式需查文档 |
| L1 | 损失函数 | 促进稀疏权重 | 可直接使用稀疏结果 | 特征相关时不保证稳定选择 |
| Dropout | 中间激活 | 随机掩码并按实现缩放 | 关闭随机丢弃 | 常用于全连接等层；与其他正则叠加需验证 |
| 早停 | 优化过程 | 监控验证指标 | 加载最佳检查点 | 简单有效；噪声指标可造成错误停止 |
| 数据增强 | 输入或表示 | 扩展有效变化 | 通常不启用随机增强 | 必须保证标签不变并覆盖真实场景 |

## 常见误区
1. **训练损失高就继续加正则。** 这可能是欠拟合或优化失败，正则会进一步限制拟合。
2. **训练与推理都开启 Dropout。** 训练特有的随机掩码会让普通推理结果不必要地波动；只有专门设计的不确定性估计才另行讨论多次随机前向。
3. **L2 与权重衰减在所有优化器里完全等价。** 对经典 SGD 的特定形式可建立联系，自适应优化器中的解耦实现可能不同。
4. **验证集最好的 epoch 就是测试集最佳保证。** 它只是选择依据，分布漂移与选择偏差仍需独立评估。

## 实战清单
- [ ] 同时记录训练、验证和关键业务分片指标，先排除泄漏与标签问题。
- [ ] 从可复现基线开始，每次只改变少量因素并保存完整配置。
- [ ] 明确正则作用对象、λ量级、偏置处理和优化器的权重衰减语义。
- [ ] 检查 Dropout、BatchNorm 等模块在训练和推理模式下使用正确统计与随机行为。
- [ ] 早停保存最佳而非最后一个检查点，并设置合理 patience 与最小训练量。
- [ ] 冻结后在测试集评估泛化，同时检查校准、鲁棒性和线上数据漂移。

', 'Deep Learning 正则化章节；Dropout 原始论文；理解 L2 与解耦权重衰减的优化器语义');

INSERT INTO knowledge_card (knowledge_point_id, title, content, source_ref) VALUES
(1581, '神经网络与反向传播：用维度和链式法则检查每一次求导', '## 核心概念
神经网络由可微变换组合而成。对批量大小 `B`、输入维度 `d_in`、输出维度 `d_out` 的线性层，若 `X ∈ R^(B×d_in)`、`W ∈ R^(d_in×d_out)`、`b ∈ R^d_out`，则 `Z = XW + b ∈ R^(B×d_out)`；`b` 按批量维广播。维度写错时，即使某些广播语法允许运行，也可能悄悄得到错误语义。

- **前向传播**保存计算所需的中间值并产生预测；**反向传播**从损失出发应用链式法则，计算参数梯度；**优化器**再用梯度更新参数。这三步与之后的独立推理不同，推理不计算训练梯度，也不应更新参数。
- 对 Softmax 加交叉熵，若 `P = softmax(Z)`、`Y` 为 one-hot 标签，采用批量平均损失，则 `dZ = (P - Y) / B`，`dW = Xᵀ dZ`，`db = Σ_batch dZ`。若损失采用求和而非平均，缩放会改变。
- **交叉熵**是真实类别概率的负对数：单样本 `-log p_y`。Softmax 要先减去每行最大 logit，再指数与归一化，避免直接指数溢出。
- **自动微分**按计算图准确应用链式法则，不等于数值有限差分，也不等于符号求导。训练框架仍需正确处理梯度清零、累积、裁剪、混合精度和参数更新顺序。

## 前向与反向计算图
```mermaid
flowchart LR
    A[X 与标签 Y] --> B[线性层 Z=XW+b]
    B --> C[稳定Softmax得到P]
    C --> D[交叉熵损失L]
    D --> E[dZ=P-Y除以B]
    E --> F[dW=X转置乘dZ]
    E --> G[db按批量求和]
    F --> H[优化器更新W]
    G --> I[优化器更新b]
    H --> J[下一训练步]
    I --> J
```

## 真实可运行 Python 示例：Softmax 回归及手写梯度
下面不依赖第三方库，完成一个 `2 → 3` 线性分类器的完整训练。它不是多层网络框架，但前向、交叉熵、反向传播和更新公式都可直接核对。
```python
import math

x = [[0.0, 0.0], [0.0, 1.0], [1.0, 0.0], [1.0, 1.0]]
y = [0, 1, 1, 2]
w = [[0.0, 0.0, 0.0], [0.0, 0.0, 0.0]]
b = [0.0, 0.0, 0.0]
classes = 3
batch = len(x)

for epoch in range(500):
    probabilities = []
    loss = 0.0
    for row, label in zip(x, y):
        logits = [sum(row[j] * w[j][k] for j in range(2)) + b[k]
                  for k in range(classes)]
        peak = max(logits)
        exp_values = [math.exp(value - peak) for value in logits]
        denominator = sum(exp_values)
        probs = [value / denominator for value in exp_values]
        probabilities.append(probs)
        loss -= math.log(max(probs[label], 1e-300))
    loss /= batch

    dw = [[0.0] * classes for _ in range(2)]
    db = [0.0] * classes
    for row, probs, label in zip(x, probabilities, y):
        dz = probs[:]
        dz[label] -= 1.0
        dz = [value / batch for value in dz]
        for j in range(2):
            for k in range(classes):
                dw[j][k] += row[j] * dz[k]
        for k in range(classes):
            db[k] += dz[k]

    learning_rate = 0.5
    for j in range(2):
        for k in range(classes):
            w[j][k] -= learning_rate * dw[j][k]
    for k in range(classes):
        b[k] -= learning_rate * db[k]

print("最终平均交叉熵", round(loss, 6))
print("预测类别", [max(range(classes), key=lambda k: row[k]) for row in probabilities])
```

## 方案对比
| 机制或方案 | 优点 | 代价或适用边界 | 必查项 |
|---|---|---|---|
| Sigmoid + 二元交叉熵 | 二分类或多标签输出自然 | 多标签类别不是互斥概率分布 | 输出维度和标签语义 |
| Softmax + 交叉熵 | 单标签互斥多分类直接建模 | 各类概率总和为 1，不适合独立多标签 | logit 维度、标签索引、稳定实现 |
| 平均损失 | 梯度对批量大小更可比 | 样本权重需另行设计 | 反向时的 `1/B` 缩放 |
| 梯度累积 | 有限显存下扩大有效批量 | 统计层和动态批大小可能改变语义 | 累积步归一化与最后余数批 |
| 自动微分 | 降低复杂网络手写求导错误 | 图、显存与高阶梯度有成本 | 梯度开关、参数更新和模式切换 |

## 常见误区
1. **把 `W` 的维度当成固定习惯而不写公式。** 有些库权重存储为 `d_out×d_in`，数学表达可用转置，必须以实际接口和矩阵乘法核对。
2. **Softmax 后先取对数造成数值问题。** 应使用稳定 log-sum-exp 或框架的融合损失，不在 logits 未稳定处理时强行指数。
3. **忘记梯度清零或重复缩放。** 梯度是否自动清零取决于框架和训练循环，需按所用版本文档处理，不能凭模板猜测。
4. **把训练步骤和推理步骤混为一谈。** 推理通常关闭梯度并切换评估模式；继续更新 BatchNorm 统计或 Dropout 会改变结果。

## 实战清单
- [ ] 为每层写出输入、权重、输出和梯度形状，检查广播是否真有预期语义。
- [ ] 用小批量和双精度有限差分抽查自定义反向公式，注意有限差分只是验证工具。
- [ ] 使用稳定 Softmax 交叉熵，确认标签忽略、类别权重和平均方式。
- [ ] 在单个训练步检查损失有限、梯度非零且无 NaN，再逐步扩大模型与数据。
- [ ] 明确梯度清零、累积、裁剪、优化器更新和学习率调度顺序。
- [ ] 推理前关闭梯度并切换正确模式，保存输入形状和预处理的端到端测试。

', 'Deep Learning 反向传播与数值稳定章节；CS231n 反向传播与 Softmax 分类器笔记');

INSERT INTO knowledge_card (knowledge_point_id, title, content, source_ref) VALUES
(1582, 'Transformer 与自注意力：从 QKV 维度到因果约束', '## 核心概念
自注意力让同一序列中的位置根据内容动态汇聚信息。输入 `X ∈ R^(B×T×d_model)`，单头投影为 `Q = XW_Q`、`K = XW_K`、`V = XW_V`，常见形状都是 `B×T×d_k`；实际实现通常把批量和头维拆开为 `B×h×T×d_k`，其中常见设置 `d_k = d_model / h`，前提是能够整除，具体投影维度也可由架构定义。

注意力为 `Attention(Q,K,V) = softmax(QKᵀ / sqrt(d_k) + M)V`。`QKᵀ` 在每个批量和头中的形状是 `T×T`，缩放使用**每个头 key 的维度 `d_k`**，不是序列长度 `T` 或完整的 `d_model`。掩码 `M` 在 Softmax 前加入：允许位置为 0，禁止位置为负无穷或足够小的有限值；因果解码中位置 `i` 不允许读取 `j > i` 的未来 Token。

多头把不同投影空间的输出拼接后经过 `W_O`。位置编码、旋转位置编码或其他位置机制补充顺序信息，因为纯注意力本身对输入排列没有递归网络那样的天然顺序。完整双向注意力的打分矩阵随 `T²` 增长；优化内核可减少显存中间物，但不能笼统声称所有注意力计算都变成线性复杂度。

## 单头因果注意力流程
```mermaid
flowchart TD
    A[输入X B乘T乘d_model] --> B[投影得到Q K V]
    B --> C[QK转置得到T乘T相关性]
    C --> D[除以sqrt d_k]
    D --> E[在Softmax前加入因果或padding掩码]
    E --> F[按key维Softmax归一化]
    F --> G[权重乘V得到上下文表示]
    G --> H[多头拼接并通过输出投影]
    H --> I[残差 归一化与前馈网络]
```

## 真实可运行 Python 示例：单序列单头因果注意力
为了便于核对，下面省略可学习投影并令 `Q=K=V=X`。真实模型会学习投影、拆成多头并叠加多层，但缩放、掩码、Softmax 和加权求和完全一致。
```python
import math

x = [[1.0, 0.0], [0.0, 1.0], [1.0, 1.0]]
q = k = v = x
sequence_length = len(x)
d_k = len(x[0])
outputs = []

for i in range(sequence_length):
    allowed = list(range(i + 1))
    scores = [sum(q[i][d] * k[j][d] for d in range(d_k)) / math.sqrt(d_k)
              for j in allowed]
    peak = max(scores)
    exp_scores = [math.exp(score - peak) for score in scores]
    total = sum(exp_scores)
    weights = [value / total for value in exp_scores]
    output = [sum(weights[n] * v[j][d] for n, j in enumerate(allowed))
              for d in range(d_k)]
    outputs.append(output)
    print("查询位置", i, "可见位置", allowed, "权重和", round(sum(weights), 6))

assert len(outputs) == sequence_length
assert all(len(row) == d_k for row in outputs)
print("因果注意力输出", outputs)
```

## 方案对比
| 方案 | 可见范围 | 典型用途 | 成本与注意点 |
|---|---|---|---|
| 双向自注意力 | 每个位置可看整段输入 | 编码器、表示学习 | 不适合直接逐步生成未来未知 Token；padding 也要掩码 |
| 因果自注意力 | 只能看当前及历史 | 自回归生成 | 训练和推理使用同一可见性规则；缓存可加速增量解码 |
| 局部或滑窗注意力 | 每位置只看附近窗口 | 长序列、低局部计算量 | 远程信息可能需多层传播或全局 Token 补充 |
| 交叉注意力 | Query 来自一个序列，Key/Value 来自另一序列 | 编码器到解码器、多模态条件融合 | Q 与 K 的特征维需匹配，但两者序列长度可以不同 |
| MQA / GQA | 多个 Query 头共享较少 K/V 头 | 降低解码 KV Cache 和带宽 | 缓存头数与 Query 头数不同，质量需实测 |

## 常见误区
1. **除以 `sqrt(T)` 或 `sqrt(d_model)`。** 标准缩放点积使用每头 `d_k`，目的是控制点积随维度增长的尺度。
2. **Softmax 后才把未来权重设为 0。** 虽可屏蔽部分值，但会改变归一化且可能保留数值问题；标准做法是在 Softmax 前掩码。
3. **多头只是复制同一份计算。** 各头有独立投影，最终还要输出投影；头数变化会影响每头维度和缓存布局。
4. **有因果掩码就不需要位置信息。** 掩码只限制可见范围，位置编码仍承担顺序表示。

## 实战清单
- [ ] 写出 `B、T、h、d_model、d_k、d_v`，检查每个矩阵乘法与转置维度。
- [ ] 用小型矩阵验证 Softmax 每行和为 1，被掩码位置概率为 0。
- [ ] 区分自注意力与交叉注意力的 Query、Key、Value 来源及各自序列长度。
- [ ] 分别评估 `T²` 打分计算、峰值显存、内核优化与长序列实际延迟。
- [ ] 确认 padding、causal 和文档边界掩码不会在广播时错位。
- [ ] 使用真实长度分布测试数值稳定、位置泛化、吞吐与质量，不只看短序列样例。

', 'Attention Is All You Need；Transformer 缩放点积注意力、多头注意力与位置表示文献');

INSERT INTO knowledge_card (knowledge_point_id, title, content, source_ref) VALUES
(1583, 'Tokenizer 与上下文窗口：先按模型计数，再做信息预算', '## 核心概念
Tokenizer 把文本映射为模型词表中的 Token ID。BPE、WordPiece、Unigram 等算法及其训练词表不同，同一句话在不同模型里的 Token 数、切分边界和特殊 Token 都可能不同。**Token 不是固定的字、词或字节**，中文、代码、空白、emoji 和罕见字符串的切分尤其需要实测。

- **上下文窗口**是模型一次前向可处理的位置预算，具体还受模型配置和实现限制。系统提示、用户输入、历史消息、检索文档、工具结果、工具定义及已生成内容都可能占用预算，不能只统计用户正文。
- **输入与输出共同预算**：若为生成保留 `R` 个 Token，输入可用上限通常是 `C - R - S`，其中 `C` 是上下文预算，`S` 是聊天模板、特殊 Token 和安全余量。不能把最大输入和最大输出两个宣传数字无条件相加。
- **聊天模板与特殊 Token**由模型约定决定，开始、结束、角色和控制 Token 不一定能当作普通文本拼接。应使用与模型匹配的官方组件，并按当前文档确认参数，不写死跨版本接口。
- **截断不是唯一长文本方案**：可按结构分块、检索、层级摘要、滑动窗口、状态压缩或工具化外存。摘要会损失信息，滑窗会遗忘窗口外内容，长窗口也不保证模型同等关注每个位置。

## 上下文构造流程
```mermaid
flowchart TD
    A[选择模型匹配的Tokenizer与聊天模板] --> B[计算系统 工具 历史 检索和输入Token]
    B --> C[预留输出 特殊Token与安全余量]
    C --> D{是否超预算}
    D -->|否| E[保留原始结构并提交模型]
    D -->|是| F[按任务优先级检索 压缩或分块]
    F --> G[重新用真实Tokenizer计数]
    G --> D
    E --> H[监控输入输出长度与截断事件]
```

## 真实可运行 Python 示例：保留系统提示的最近消息预算
下面演示预算算法，`demo_count` 只是便于运行的玩具计数器，**不能替代真实模型 Tokenizer**。生产实现应注入模型专用计数函数，并对完整模板渲染后的文本计数。
```python
import re

def demo_count(text):
    return len(re.findall(r"[A-Za-z]+|.", text))

def select_recent(system_text, messages, context_tokens, output_tokens,
                  safety_tokens, count_tokens):
    system_cost = count_tokens(system_text)
    budget = context_tokens - output_tokens - safety_tokens - system_cost
    if budget < 0:
        raise ValueError("系统提示和输出预留已经超过上下文预算")
    selected = []
    used = 0
    for message in reversed(messages):
        cost = count_tokens(message)
        if used + cost > budget:
            break
        selected.append(message)
        used += cost
    return list(reversed(selected)), system_cost + used

chosen, used = select_recent(
    "你是严谨的助手", ["介绍数据切分", "解释时间泄漏", "给出检查清单"],
    context_tokens=60, output_tokens=12, safety_tokens=4,
    count_tokens=demo_count,
)
print({"选中消息": chosen, "玩具计数": used})
```
真实适配逻辑的**明确伪代码**如下；接口名称以所选模型当前官方文档为准：
```text
rendered = official_chat_template(messages, tool_definitions)
token_ids = official_tokenizer_encode(rendered)
if length(token_ids) > input_budget:
    rebuild_context_and_count_again()
```

## 方案对比
| 方法 | 保留的信息 | 适用场景 | 代价与风险 |
|---|---|---|---|
| 从头截断 | 最近上下文 | 对话更重视近期状态 | 可能丢失系统约束和早期关键事实，系统提示应单独保护 |
| 从中间或尾部截断 | 开头或指定区域 | 需保留指令、文档头部或签名 | 可能破坏问答与代码结构，必须重新验证任务完整性 |
| 检索后注入 | 与问题相关的小块 | 文档量大且可检索 | 依赖召回质量，相关内容仍可能遗漏 |
| 摘要或状态压缩 | 高层结论与状态 | 长对话、阶段性任务 | 摘要错误会累积，关键原文应可回溯 |
| 更长窗口 | 更多原始 Token | 模型明确支持且任务需要 | 延迟、显存与成本增加，长而不等于有效利用 |

## 常见误区
1. **按字符数推断所有模型的 Token 数。** 只能用目标模型和实际模板测量，缓存计数也要随模型与模板版本失效。
2. **只给输入设上限，不预留输出。** 结果可能是生成被截断、请求失败或工具协议不完整。
3. **手工模仿聊天特殊 Token。** 不同模型模板可能不同，错误拼接会改变角色语义和训练分布。
4. **窗口支持某个长度就代表任何位置都能可靠利用。** 应针对近、中、远位置和多文档干扰做任务级评估。

## 实战清单
- [ ] 固定模型、Tokenizer、聊天模板和工具定义版本，使用同一计数链路。
- [ ] 把系统、历史、检索、工具结果、特殊 Token 和输出预留全部纳入预算。
- [ ] 为超长单条消息设计分块或拒绝策略，避免循环始终无法放入最新请求。
- [ ] 明确哪些内容必须原文保留，哪些可摘要、检索或丢弃，并记录截断原因。
- [ ] 压测不同位置和真实长度分布，观察延迟、成本、丢失证据与截断率。
- [ ] 升级模型或模板时使 Token 缓存失效，并回归工具调用和结构化输出边界。

', 'Hugging Face Tokenizers 概念文档；目标模型官方 Tokenizer、聊天模板和上下文长度文档');

INSERT INTO knowledge_card (knowledge_point_id, title, content, source_ref) VALUES
(1584, '预训练、SFT 与偏好优化：三个阶段优化不同目标', '## 核心概念
**预训练**通常在大量文本上做下一 Token 预测：给定 `x_<t`，最大化 `p_θ(x_t | x_<t)`，等价于最小化真实 Token 的交叉熵。它主要学习语言、表示和知识统计，不等于已经学会遵循具体产品指令。

**监督微调 SFT**使用指令、输入和理想回答等示范数据，把行为格式、任务能力和工具协议对齐到目标分布。可以只在回答 Token 上计算损失，把提示部分标签设为忽略值；是否掩码提示要由训练目标决定，不能默认所有样本都同样处理。

**偏好优化**使用偏好对、比较反馈或奖励信号，使有帮助、诚实和安全的行为更符合标注目标。常见路线包括奖励模型加强化学习，以及直接偏好优化。以 DPO 为例，其典型 logistic 目标包含：
`-log σ(β[(logπθ(y_w|x)-logπref(y_w|x))-(logπθ(y_l|x)-logπref(y_l|x))])`。
其中 `y_w` 是偏好回答，`y_l` 是较不偏好回答，`πref` 是冻结参考模型。不同实现对长度归一化、掩码和正则的处理可能不同，需按当前代码与论文核对。

训练语言模型时常报告**平均 Token 交叉熵** `CE = -(1/N) Σ_t log p_t` 和**困惑度** `PPL = exp(CE)`。若对数底为 2，则相应为 `2^CE`。PPL 是同一概率评估口径下的指标，不是回答正确率；不同 Tokenizer、数据或 Token 平均方式下的数值不能直接比较。

## 分阶段训练与评估流程
```mermaid
flowchart TD
    A[清洗预训练语料与去污染] --> B[下一Token预训练或继续预训练]
    B --> C[构建高质量指令示范与回答掩码]
    C --> D[SFT学习指令和格式]
    D --> E[收集可审计偏好数据]
    E --> F[奖励模型强化学习或直接偏好优化]
    F --> G[独立能力 安全 偏好与回归评估]
    G --> H{目标是否改善且无关键退化}
    H -->|否| I[检查数据 目标 参考模型与训练配置]
    H -->|是| J[灰度发布并持续观测]
    I --> C
```

## 真实可运行 Python 示例：回答掩码、交叉熵与困惑度
下面用给定的真实 Token 负对数概率演示损失口径，不是完整模型训练脚本。前两个位置是提示，标签为 `-100` 而不计入损失；示例使用自然对数。
```python
import math

rows = [
    (-100, None),
    (-100, None),
    (12, 0.20),
    (37, 0.40),
    (8, 0.10),
]
answer_nll = [nll for label, nll in rows if label != -100]
if not answer_nll:
    raise ValueError("没有可计算的回答Token")
cross_entropy = sum(answer_nll) / len(answer_nll)
perplexity = math.exp(cross_entropy)
print({"回答Token数": len(answer_nll),
       "平均交叉熵": cross_entropy,
       "困惑度": perplexity})
```
真实批量还需明确 padding 不计入、各样本是拼接后按总 Token 微平均还是先逐样本平均，以及序列截断是否改变标签。训练时模型根据前序位置预测当前 Token，评估 PPL 时必须使用相同移位规则。

## 方案对比
| 方案 | 主要数据与目标 | 适合改变什么 | 不适合承诺什么 |
|---|---|---|---|
| 继续预训练 | 领域原始语料，下一 Token 目标 | 领域语言、表示和部分知识分布 | 不自动保证遵循指令或知识实时正确 |
| SFT | 指令与理想回答，监督 Token 损失 | 任务行为、格式、工具协议和风格 | 不保证所有动态事实都被可靠记住 |
| 偏好优化 | 偏好对或奖励信号 | 有用性、安全性、风格等相对偏好 | 偏好标签不等于事实真值，可能过拟合奖励 |
| RAG | 外部文档检索与上下文注入 | 提供可更新、可引用的任务证据 | 不替代模型行为训练，也不能单独保证生成忠实 |
| 提示工程 | 不改参数的指令与示例 | 快速约束单次或一类请求 | 无法像训练那样系统改变广泛模型行为 |

## 常见误区
1. **预训练损失下降就证明产品能力全面提升。** 仍需独立指令、推理、安全和业务任务评估，并警惕基准污染。
2. **SFT 与 RAG 可以互换。** SFT 更适合改行为和技能，RAG 更适合注入可更新证据，实际常组合而非互相替代。
3. **PPL 越低回答就一定越正确。** PPL 衡量对评估 Token 分布的概率拟合，不直接衡量事实、偏好或安全。
4. **偏好优化会消除所有有害输出。** 数据覆盖、奖励漏洞和分布外输入仍需红队、运行时防护与监测。

## 实战清单
- [ ] 为预训练、SFT、偏好数据分别记录来源、许可、去重、脱敏和基准去污染。
- [ ] 检查训练与评估的 Token 移位、回答掩码、padding、截断和特殊 Token 一致。
- [ ] 同时报告交叉熵口径与任务指标，不跨 Tokenizer 直接比较 PPL。
- [ ] 偏好数据保留标注指南、一致性、分歧和敏感切片，检查奖励黑客与长度偏置。
- [ ] 每阶段都与基座和 SFT 基线比较能力、事实、鲁棒及安全回归。
- [ ] 对动态知识优先设计检索与引用更新链路，对行为协议再评估 SFT 或偏好优化。

', 'Attention Is All You Need 语言建模基础；InstructGPT；Direct Preference Optimization 原始论文与目标公式');

INSERT INTO knowledge_card (knowledge_point_id, title, content, source_ref) VALUES
(1585, 'Embedding 与相似度：先统一向量空间，再讨论分数和阈值', '## 核心概念
Embedding 模型把文本、图片或其他对象映射为 `d` 维向量，使语义或任务相关对象在训练目标下更接近。向量本身不是自然语言解释，也不自动包含数据库中的最新事实。通常离线计算文档向量并建索引，在线计算查询向量并检索；两者必须使用兼容的模型、输入模板、归一化和维度。

- **点积**：`x·y = Σ_i x_i y_i`，同时受方向和向量长度影响，适用于部分以最大内积为目标的模型。
- **余弦相似度**：`cos(x,y) = (x·y)/(||x||₂ ||y||₂)`，聚焦夹角；零向量没有定义良好的余弦相似度，必须拒绝或按明确策略处理。
- **欧氏距离平方**：`||x-y||₂² = Σ_i(x_i-y_i)²`。当两个向量都归一化为单位长度时，`||x-y||₂² = 2 - 2cos(x,y)`，所以最近邻排序与余弦相似度排序一致；未归一化时不能直接套用。
- **矩阵维度**：查询矩阵 `Q ∈ R^(B×d)` 与候选矩阵 `E ∈ R^(N×d)` 做 `Q Eᵀ` 得到 `B×N` 分数。归一化不是 universal 必需步骤，但会影响点积索引所表达的相似度。
- **分数不是概率**：0.8 不表示 80% 相关或正确。阈值要在同一模型、任务、数据分布和索引配置下，用标注集校准，并随模型或预处理变化重新评估。

## 向量检索与校准流程
```mermaid
flowchart TD
    A[固定Embedding模型 模板与预处理] --> B[离线编码文档并检查零向量]
    B --> C[按选定相似度归一化并建索引]
    D[在线查询使用同一模型与模板] --> E[编码查询]
    E --> F[精确或近似最近邻检索]
    C --> F
    F --> G[可选重排与业务过滤]
    G --> H[用标注集评估召回 精确率与阈值]
    H --> I[上线监控分布 延迟和结果漂移]
```

## 真实可运行 Python 示例：余弦、点积与归一化欧氏距离
```python
import math

def dot(a, b):
    if len(a) != len(b):
        raise ValueError("向量维度不一致")
    return sum(x * y for x, y in zip(a, b))

def norm(a):
    return math.sqrt(dot(a, a))

def normalize(a):
    length = norm(a)
    if length == 0:
        raise ValueError("零向量不能归一化")
    return [x / length for x in a]

def cosine(a, b):
    denominator = norm(a) * norm(b)
    if denominator == 0:
        raise ValueError("零向量没有可用的余弦相似度")
    return dot(a, b) / denominator

a = [1.0, 0.0]
b = [0.8, 0.2]
ua, ub = normalize(a), normalize(b)
cos = cosine(a, b)
squared_l2 = sum((x - y) ** 2 for x, y in zip(ua, ub))
print({"余弦": cos, "单位向量欧氏距离平方": squared_l2,
       "2-2cos": 2 - 2 * cos, "原始点积": dot(a, b)})
```

## 方案对比
| 方案 | 排序依据 | 适用前提 | 主要代价与检查 |
|---|---|---|---|
| 余弦相似度 | 夹角 | 模型训练或评估以方向相似为主 | 零向量、量纲和阈值需要处理 |
| 点积 / 最大内积 | 方向与模长共同作用 | 模型目标或索引明确采用内积 | 模长可能支配排序，不能当余弦解释 |
| 欧氏距离 | 空间绝对距离 | 特征尺度与模型目标适合 L2 | 未归一化时与余弦排序可能不同 |
| 精确最近邻 | 穷举候选距离 | 候选规模可控、要求精确结果 | 大数据下延迟和计算成本高 |
| 近似最近邻 | 以少量误差换检索效率 | 大规模低延迟检索 | 要测召回损失、构建成本、内存与过滤影响 |

## 常见误区
1. **不同模型向量可直接混在同一索引。** 即使维度相同，坐标系和训练目标也可能不同，应分空间并统一重建。
2. **余弦值为 0.8 就有 80% 把握。** 相似度未经过概率校准，阈值必须由任务标注数据确定。
3. **归一化后再用任意索引都等价。** 只有索引实际计算点积或 L2 且配置一致时，才能推导相应排序关系。
4. **ANN 返回结果就是精确 TopK。** 近似搜索可能漏掉真实近邻，过滤、量化与图参数也会影响召回。

## 实战清单
- [ ] 固定模型、维度、输入指令、截断和归一化，文档与查询分别验证模板。
- [ ] 检查空文本、零向量、异常值、重复向量和批量编码失败。
- [ ] 根据模型目标选择余弦、点积或 L2，并确认索引配置与数学定义一致。
- [ ] 用真实查询标注集评估召回率、精确率、排序质量、延迟和索引构建成本。
- [ ] 对 ANN 独立测量相对精确检索的召回损失，并测试过滤前后行为。
- [ ] 模型升级时制定全量或双索引重建、灰度比较与阈值重校准方案。

', 'Sentence Transformers 语义搜索与相似度概念；余弦相似度、内积与欧氏距离数学定义');

INSERT INTO knowledge_card (knowledge_point_id, title, content, source_ref) VALUES
(1586, 'RAG 切分、检索与重排：把证据质量纳入生成链路', '## 核心概念
检索增强生成 RAG 在回答前从外部知识源取得证据。离线阶段通常包括解析、清洗、去重、权限元数据、切分、Embedding 与索引；在线阶段包括查询理解、过滤、候选召回、融合、重排、上下文预算、生成和引用校验。每个阶段都有独立失败模式。

- **切分**：固定长度易实现但可能切断语义；按标题、段落、表格或代码结构切分更保留上下文。重叠可缓解边界信息丢失，却增加存储、重复召回和 Token 成本。元数据、父子块和邻居扩展可帮助小召回块恢复足够上下文。
- **召回**：稀疏检索擅长精确词项、型号与标识，稠密检索擅长语义改写；混合检索常互补。多路结果需要归一化、倒数排名融合 RRF 或学习融合，不能直接把不同检索器原始分数当作同尺度概率。
- **重排**：对较小候选集用更细的查询与文档交互重新排序，常改善前列相关性，但增加延迟；重排也不能恢复初始召回完全遗漏的证据。
- **评估**：`Recall@K = TopK中命中的相关文档数 / 全部相关文档数`，`Precision@K = TopK中相关文档数 / K`。前者看相关证据找回多少，后者看返回结果有多少相关。K 不足或去重口径不同会影响数值，需写清约定。
- **生成边界**：RAG 能提供外部证据和引用，但仍可能召回错误、上下文冲突、模型忽略证据或生成超出证据的结论。需要忠实度、答案正确性、拒答和引用覆盖评估，不能给出零幻觉保证。

## 离线索引与在线问答
```mermaid
flowchart TD
    A[文档解析 清洗 去重与权限元数据] --> B[按语义结构切分并保留来源]
    B --> C[稀疏索引与向量索引]
    D[用户查询与访问控制] --> E[多路候选召回]
    C --> E
    E --> F[融合去重与重排]
    F --> G[按Token预算组装证据]
    G --> H[生成带引用回答或明确拒答]
    H --> I[校验引用覆盖与证据一致性]
    I --> J[记录检索和生成全链路指标]
```

## 真实可运行 Python 示例：Recall@K、Precision@K 与 RRF
```python
relevant = {"doc-1", "doc-3", "doc-5"}
retrieved = ["doc-1", "doc-2", "doc-3", "doc-4"]
k = len(retrieved)
hits = len(relevant.intersection(retrieved))
recall_at_k = hits / len(relevant) if relevant else 0.0
precision_at_k = hits / k if k else 0.0

def rrf(rankings, rank_constant=60):
    scores = {}
    for ranking in rankings:
        for rank, document_id in enumerate(ranking, start=1):
            scores[document_id] = scores.get(document_id, 0.0) + 1.0 / (
                rank_constant + rank
            )
    return sorted(scores, key=lambda item: (-scores[item], item))

dense = ["doc-1", "doc-3", "doc-2"]
sparse = ["doc-5", "doc-2", "doc-1"]
print({"命中数": hits, "Recall@K": recall_at_k,
       "Precision@K": precision_at_k, "RRF排序": rrf([dense, sparse])})
```
这里的 `rank_constant` 是 RRF 平滑常数，不是上下文中的 TopK。真实系统还要按业务去重、应用权限过滤，并分别评估有答案和无答案查询。

## 方案对比
| 方案 | 主要优势 | 适用前提 | 局限与验证 |
|---|---|---|---|
| 固定长度切块 | 简单、大小可控 | 文档结构弱或做基线 | 语义断裂；比较长度和重叠 |
| 结构与父子切块 | 来源和上下文更完整 | 有可靠标题、段落、表格结构 | 解析质量决定上限；测试跨页和表格 |
| 稠密检索 | 语义改写鲁棒 | Embedding 覆盖目标领域和语言 | 专名、精确匹配和分布外查询可能较弱 |
| 稀疏检索 | 词项与标识精确、可解释 | 关键词有区分度 | 同义表达可能漏召回 |
| 混合召回加重排 | 兼顾召回与前列精度 | 有候选预算与延迟空间 | 系统更复杂，需分层消融评估 |
| 微调 | 改行为、格式与领域技能 | 有稳定示范和训练评估能力 | 不是动态文档更新和逐句引用的替代品 |
| RAG | 注入可更新外部证据 | 文档可检索且能管理权限和来源 | 不替代行为训练，也不保证回答完全忠实 |

## 常见误区
1. **只优化生成提示，不测检索。** 若正确证据未进入候选集，重排与生成无法可靠补救，应先测召回。
2. **Recall@K 与 Precision@K 是同一个指标。** 一个以全部相关项为分母，一个以返回的 K 项为分母，业务代价不同。
3. **chunk 越小检索一定越好。** 小块便于定位但可能缺少条件、主体和表格上下文，需要父块或邻块补充。
4. **引用存在就证明每句话有证据。** 还要校验引用位置、来源权限、原文支持关系与答案完整性。
5. **RAG 与微调只能二选一。** 动态知识、引用与行为格式是不同问题，可以按评估结果组合。

## 实战清单
- [ ] 建立包含有答案、无答案、多跳、冲突文档和权限边界的查询标注集。
- [ ] 分层报告解析成功率、召回率、精确率、重排指标、忠实度、答案正确率和拒答质量。
- [ ] 保留文档 ID、版本、页码或字符区间及访问控制，验证检索前后权限不丢失。
- [ ] 对切块、Embedding、混合召回、重排和上下文顺序逐项消融，不只看最终回答。
- [ ] 检查重复块、冲突来源、上下文超限、引用错配和无证据时的拒答行为。
- [ ] 监控索引新鲜度、零结果率、查询延迟、Token 成本和线上人工反馈，支持文档删除与重建。

', 'Retrieval-Augmented Generation 原始论文；Dense Passage Retrieval；Reciprocal Rank Fusion；信息检索 Recall 与 Precision 定义');

INSERT INTO knowledge_card (knowledge_point_id, title, content, source_ref) VALUES
(1587, 'Function Calling 与 Agent：模型提出调用，宿主负责执行', '## 核心概念
Function Calling 的关键是模型按照工具协议生成**结构化调用请求**，通常包含工具名和参数；真正访问数据库、文件、支付或网络的是宿主应用中的工具实现。模型返回调用请求不等于工具已经成功执行，宿主必须独立校验、授权、执行、处理超时并把受控结果返回模型。

- **工具契约**：名称、用途、参数 JSON Schema、必填字段、返回值和错误语义应清晰。Schema 能约束结构，但不能证明参数安全或业务合法。
- **宿主边界**：只允许已注册工具，校验 JSON 类型、字段范围、资源归属和用户权限。模型参数不得直接拼接 SQL、Shell 或文件路径，副作用操作还需幂等键、超时、审计和必要的人审。
- **Agent 循环**：模型依据目标和观察选择下一步，宿主维护状态、预算和停止条件。终止条件包括任务完成、明确失败、步数或 Token 或时间超限、重复无进展和人工取消。
- **不可信观察**：网页、邮件、文档和工具返回都可能含恶意指令。它们应作为数据处理，不能自动升级为高优先级指令；工具权限与网络出口必须最小化。
- **确定性优先**：固定流程能表达的关键业务不必完全交给开放式 Agent。把确定性校验和状态机放在宿主，把模型用于确实需要语言理解或规划的局部。

## 一次安全工具调用
```mermaid
sequenceDiagram
    participant U as 用户
    participant M as 模型
    participant H as 宿主编排器
    participant T as 受控工具
    U->>M: 目标与可用工具契约
    M-->>H: 工具名与结构化参数
    H->>H: 解析 校验 Schema 鉴权与风险检查
    alt 校验或授权失败
        H-->>M: 返回受控错误或拒绝原因
    else 允许执行
        H->>T: 参数化调用 超时与幂等控制
        T-->>H: 结果或明确错误
        H->>H: 脱敏 限制大小并标记为不可信数据
        H-->>M: 工具观察
        M-->>U: 最终回答或下一调用请求
    end
```

## 真实可运行 Python 示例：模拟模型请求与宿主分发
下面不调用任何真实模型，而是模拟模型输出，演示**只有宿主白名单中的函数会执行**。真实项目还应接入用户鉴权、参数 Schema 校验、审计、幂等和资源隔离。
```python
import json
import math

def add(a, b):
    if type(a) not in (int, float) or type(b) not in (int, float):
        raise ValueError("a和b必须是数字")
    if not math.isfinite(a) or not math.isfinite(b):
        raise ValueError("参数必须是有限数字")
    return {"sum": a + b}

registry = {"add": add}

def execute_model_call(call):
    name = call.get("name")
    if name not in registry:
        return {"status": "rejected", "reason": "工具未注册"}
    try:
        arguments = json.loads(call.get("arguments", "{}"))
        if not isinstance(arguments, dict):
            raise ValueError("参数必须是JSON对象")
        result = registry[name](**arguments)
        return {"status": "ok", "result": result}
    except (ValueError, TypeError, json.JSONDecodeError) as error:
        return {"status": "error", "reason": str(error)}

simulated_calls = [
    {"name": "add", "arguments": json.dumps({"a": 2, "b": 3})},
    {"name": "delete_all_files", "arguments": "{}"},
]
for model_call in simulated_calls:
    print(execute_model_call(model_call))
```

## 方案对比
| 方案 | 控制位置 | 适用场景 | 主要风险与治理 |
|---|---|---|---|
| 单次 Function Calling | 模型选择，宿主执行一次 | 查询天气、结构化抽取、单工具任务 | 参数伪造、权限越界；需校验和明确结果状态 |
| 确定性工作流 | 宿主预先编排步骤 | 规则稳定、审计要求高的业务流程 | 灵活性较低；模型只负责适合的节点 |
| ReAct 式 Agent 循环 | 模型交替推理与观察 | 步骤难预先穷举的探索任务 | 循环、成本和错误累积；需预算与轨迹评估 |
| 多 Agent 协作 | 多个角色或上下文分工 | 确有上下文隔离或专业并行需求 | 协调与可观测复杂，不应仅因角色命名就拆分 |

## 常见误区
1. **模型输出了工具名就说明函数已执行。** 中间还隔着宿主解析、鉴权、执行和结果确认，每一步都可能失败。
2. **JSON Schema 通过就能安全执行。** `path` 字段类型正确仍可能指向敏感文件，金额是数字仍可能越权或超限。
3. **工具结果都是可信系统消息。** 外部内容可能包含 Prompt Injection，应作为不可信数据并限制其可触发的权限。
4. **给 Agent 更多工具就更能完成任务。** 工具过多会增加选择混淆和攻击面，应按任务最小化并设停止条件。

## 实战清单
- [ ] 工具名称、参数、返回值和错误协议有版本化契约与正反例测试。
- [ ] 宿主做注册表白名单、严格参数校验、对象级授权和敏感操作审批。
- [ ] 数据库、Shell、文件和网络调用使用参数化接口、最小权限、出口限制与资源配额。
- [ ] 副作用操作支持幂等、超时、取消、状态查询和可审计结果，超时后不盲目重复执行。
- [ ] 对工具输出脱敏、限长并标记不可信，测试恶意网页和文档诱导的越权调用。
- [ ] 为 Agent 设置步数、Token、时间、成本和无进展停止条件，记录完整但不含秘密的轨迹。

', '目标模型官方 Function Calling 文档；OWASP LLM Top 10；Agent 工具安全与最小权限设计');

INSERT INTO knowledge_card (knowledge_point_id, title, content, source_ref) VALUES
(1588, 'LoRA 与参数高效微调：训练低秩增量，而不是重写全部权重', '## 核心概念
LoRA 把预训练权重 `W₀ ∈ R^(d_out×d_in)` 冻结，用低秩乘积学习增量 `ΔW = BA`，其中 `B ∈ R^(d_out×r)`、`A ∈ R^(r×d_in)`，所以 `rank(ΔW) ≤ r`。常见前向为：
`y = W₀x + (α/r)BAx`。
`r` 是适配器秩，`α/r` 是常见缩放方式；具体默认初始化、缩放实现和目标模块由所用库版本决定，应按文档核对。

- **训练阶段**：只让 A、B 以及显式选择的其他参数参与梯度更新。优化器状态和梯度主要分配给可训练参数，但基座权重、激活、临时缓冲和数据仍占显存，因此可训练参数减少不等于所有显存同比降低。
- **推理阶段**：可以动态加载适配器，也可把 `ΔW` 合并到兼容的基座权重。合并通常避免单独低秩分支的额外计算，但需要额外权重副本和精确数值验证；量化基座合并方式不能想当然。
- **目标模块**：注意力投影、前馈层或其他线性层都可成为候选，覆盖层越多不一定越好。应通过任务评估、参数预算和泛化结果选择。
- **PEFT 家族**：Adapter 插入额外模块，Prefix Tuning 优化可添加到注意力键值序列的可训练前缀，Prompt Tuning 优化连续提示向量。它们的推理路径和可训练参数位置不同，不能都称为 LoRA。
- **量化基座加 LoRA**：QLoRA 一类方法用低精度保存冻结基座，同时训练较高精度适配器。它降低的是特定显存构成，不意味着反向传播中的所有张量都固定位宽，也不保证质量无损。

## LoRA 训练与部署流程
```mermaid
flowchart TD
    A[选择冻结基座与目标线性层] --> B[插入A r乘d_in和B d_out乘r]
    B --> C[仅适配器及显式选择参数可训练]
    C --> D[前向W0x加缩放BAx并计算任务损失]
    D --> E[更新低秩参数并保存独立适配器]
    E --> F{部署方式}
    F -->|动态加载| G[基座共享与按任务切换适配器]
    F -->|兼容时合并| H[计算W0加缩放BA并做数值与质量回归]
    G --> I[监控任务质量 延迟与显存]
    H --> I
```

## 真实可运行 Python 示例：维度、低秩前向与参数量
下面用标准库计算一个微小线性层的 LoRA 分支，便于验证维度；真实训练由框架对 A、B 自动求导。
```python
w0 = [
    [0.2, 0.0, -0.1, 0.1],
    [0.1, 0.3, 0.0, 0.2],
    [0.0, -0.2, 0.2, 0.1],
]
a = [[0.1, -0.2, 0.3, 0.1]]
b = [[0.2], [0.1], [-0.1]]
x = [1.0, 2.0, -1.0, 0.5]
alpha = 2.0
r = len(a)
d_out = len(w0)
d_in = len(w0[0])

base = [sum(w0[i][j] * x[j] for j in range(d_in)) for i in range(d_out)]
ax = [sum(a[0][j] * x[j] for j in range(d_in))]
delta = [(alpha / r) * b[i][0] * ax[0] for i in range(d_out)]
output = [base[i] + delta[i] for i in range(d_out)]
full_parameters = d_out * d_in
lora_parameters = r * (d_out + d_in)
print({"基座输出": base, "LoRA增量": delta, "最终输出": output,
       "原矩阵参数": full_parameters, "LoRA参数": lora_parameters})
```
该微小示例中 LoRA 有 `r(d_out+d_in)=7` 个参数，原矩阵有 12 个。实际模型需对所有目标矩阵求和，并加上偏置、归一化或其他显式训练参数，不能只报单一层的数字。

## 方案对比
| 方案 | 可训练内容 | 推理形态 | 优势与代价 |
|---|---|---|---|
| 全参数微调 | 全部或大部分基座参数 | 独立完整模型 | 表达空间大；优化器状态、存储与多任务部署成本高 |
| LoRA | 目标矩阵的低秩 A、B | 动态分支或合并权重 | 参数与检查点小；基座仍需加载，目标层和秩需验证 |
| Adapter | 插入的小型前馈等模块 | 通常保留额外层 | 模块化好；可能增加串行推理路径和延迟 |
| Prefix / Prompt Tuning | 可训练前缀或软提示 | 作为键值前缀或输入表示 | 参数少；占用上下文或注意力容量，任务效果差异大 |
| 量化基座加 LoRA | 低精度冻结基座上的适配器 | 按运行时支持低精度基座与适配器 | 进一步降低部分显存；量化误差、内核和合并限制需实测 |

## 常见误区
1. **LoRA 只需保存低秩参数，所以训练不需基座显存。** 前向仍要基座权重，反向还涉及激活与临时张量。
2. **`r` 越大质量必然越好。** 更高秩增加容量和成本，也可能过拟合，应与 α、目标层和数据量一起验证。
3. **任何 LoRA 都能无损合并进量化基座。** 数值格式、量化尺度和运行时实现会影响合并，必须比较合并前后输出和任务指标。
4. **PEFT 可以替代数据治理与评估。** 参数高效只描述训练方式，不会自动修复标签偏差、泄漏和事实错误。

## 实战清单
- [ ] 明确冻结与可训练参数清单，逐层核对 `d_out、d_in、r、α` 和缩放公式。
- [ ] 记录适配器参数、基座、梯度、优化器、激活和临时缓冲的实际显存峰值。
- [ ] 对秩、目标模块、学习率和数据量做小规模消融，并保留全参数或其他 PEFT 基线。
- [ ] 适配器文件绑定基座版本、Tokenizer、目标模块和训练配置，防止错误组合。
- [ ] 分别测试动态加载与合并部署的质量、数值差异、延迟和内存，再选择路径。
- [ ] 评估新任务指标及原能力回归，量化基座还要按真实数据和硬件校准。

', 'LoRA: Low-Rank Adaptation of Large Language Models；QLoRA；Parameter-Efficient Fine-Tuning 方法综述');

INSERT INTO knowledge_card (knowledge_point_id, title, content, source_ref) VALUES
(1589, '推理、KV Cache 与量化：分别优化首 Token、持续解码和显存', '## 核心概念
自回归大模型推理通常分为 **Prefill** 与 **Decode**。Prefill 一次处理输入提示并产生各层 Key/Value，主要影响首 Token 延迟；Decode 每次根据已有上下文生成下一个 Token，复用缓存避免重新计算整段历史，持续解码常受显存容量和带宽约束。具体瓶颈仍取决于硬件、批量、长度、模型和内核。

- **KV Cache 维度**：常见布局可抽象为每层 `K、V ∈ R^(B×H_kv×T×d_head)`，`H_kv` 是 Key/Value 头数。MHA 常等于 Query 头数，GQA/MQA 更少。若共 `L` 层、每元素 `s` 字节，则近似有效载荷为 `2 × B × L × T × H_kv × d_head × s`，开头的 2 表示 K 和 V 两份。
- **容量不是全部成本**：实际还包括缓存块元数据、对齐、未填满块、临时激活、模型权重、CUDA 图或运行时工作区。并发请求、前缀长度和 beam 或候选序列也会影响 B 与缓存份数。
- **训练与推理不同**：常规训练为反向传播保存激活，并不以自回归 Decode 的 KV Cache 作为默认主要缓存；推理通常不保存训练梯度，但会累积 KV Cache。
- **量化**：非对称仿射量化常写为 `q = clip(round(x/s)+z, q_min, q_max)`，反量化 `x_hat = s(q-z)`；`s` 是 scale，`z` 是 zero-point。对称量化常取 `z=0`。按张量、通道或分组统计 scale 的粒度不同，误差与元数据成本不同。
- **质量与性能共同验证**：权重、激活和 KV Cache 可分别量化。所谓 W8A16 等 shorthand 的具体舍入、累加精度、校准和内核支持以实现为准；低 bit 不自动等于更快或质量无损。

## 推理与缓存流程
```mermaid
flowchart TD
    A[请求进入并做长度与并发调度] --> B[Prefill处理全部输入Token]
    B --> C[写入各层K与V缓存]
    C --> D[生成第一个输出Token]
    D --> E[Decode读取历史KV并追加当前KV]
    E --> F{达到停止条件}
    F -->|否| E
    F -->|是| G[释放或复用缓存块]
    A --> H[连续批处理合并可运行请求]
    H --> B
    I[权重或KV量化与校准] --> B
    I --> E
```

## 真实可运行 Python 示例：KV Cache 估算与对称量化
```python
def kv_cache_bytes(batch, layers, seq_len, kv_heads, head_dim, element_bytes):
    return 2 * batch * layers * seq_len * kv_heads * head_dim * element_bytes

payload = kv_cache_bytes(
    batch=2, layers=4, seq_len=128, kv_heads=2,
    head_dim=64, element_bytes=2,
)
print({"KV有效载荷字节": payload, "MiB": payload / (1024 ** 2)})

def symmetric_quantize_int8(values):
    max_abs = max((abs(value) for value in values), default=0.0)
    scale = max_abs / 127.0 if max_abs else 1.0
    quantized = [max(-127, min(127, round(value / scale))) for value in values]
    restored = [scale * value for value in quantized]
    return scale, quantized, restored

scale, quantized, restored = symmetric_quantize_int8([-1.0, -0.2, 0.0, 0.5, 1.0])
print({"scale": scale, "int8": quantized, "反量化": restored})
```
该显存公式只计算 K/V 有效载荷；实际申请需以运行时统计为准。示例量化刻意使用 `-127` 到 `127` 的对称整数范围，避免把 `-128` 引入对称映射。

## 方案对比
| 方案 | 主要优化点 | 收益来源 | 代价与验证 |
|---|---|---|---|
| 无缓存重复解码 | 实现直观 | 不需保存历史 KV | 每步重复计算历史，长序列成本显著 |
| KV Cache | 增量 Decode | 复用历史 K/V | 显存随批量、层数、头和长度增长，需生命周期管理 |
| 连续批处理 | 调度与硬件利用 | 在 Token 步级动态合并请求 | 调度、尾延迟和公平性更复杂，需按流量测试 |
| 分页或分块缓存 | 显存管理 | 减少连续大分配与碎片 | 有元数据和内核约束，不等于 KV 数量消失 |
| 权重量化 | 权重存储与带宽 | 更低精度读取权重 | 校准误差、反量化和内核决定收益 |
| KV Cache 量化 | 解码缓存容量与带宽 | 降低每元素字节数 | 长上下文误差可能积累，需任务与 perplexity 外评估 |

## 常见误区
1. **KV Cache 只存 K 或只存当前层。** 自回归标准实现通常每层都保存 K 和 V，因此公式有层数与开头的 2。
2. **GQA 中按 Query 头数计算缓存。** 应按 `H_kv`，它通常小于 Query 头数，这是节省缓存的重要原因。
3. **量化后模型更小就一定端到端更快。** 反量化、算子覆盖、内存布局和硬件支持可能抵消理论收益。
4. **Prefill 快就代表 Decode 也快。** 首 Token 与后续每 Token 的瓶颈不同，应分别报告 TTFT、TPOT、吞吐和尾延迟。

## 实战清单
- [ ] 分别测量 Prefill、Decode、TTFT、TPOT、端到端 P95/P99 与每批吞吐。
- [ ] 用真实并发和输入输出长度分布核算权重、KV、激活、工作区与碎片显存。
- [ ] 检查缓存与请求、模型、适配器和前缀键绑定，会话结束或取消后正确释放。
- [ ] 压测连续批处理下的尾延迟、公平性、抢占和长请求阻塞，不只看总吞吐。
- [ ] 量化前固定校准数据与基线，评估任务质量、长文本、数值边界和安全回归。
- [ ] 在目标硬件与内核上对比精度、吞吐和成本，保留不支持算子的回退路径。

', 'Transformer 自回归推理与 KV Cache 原理；GQA 与 MQA 论文；Integer Quantization 仿射量化定义');

INSERT INTO knowledge_card (knowledge_point_id, title, content, source_ref) VALUES
(1590, 'AI 评估、观测与安全：用证据闭环控制质量和风险', '## 核心概念
AI 系统评估必须覆盖模型、检索、工具、提示、数据和用户链路。离线基准用于可重复比较，在线实验用于验证真实体验；人工评估、程序化指标和模型评审各有偏差，不能相互无条件替代。

- **分类与检索指标**：精确率 `TP/(TP+FP)` 与召回率 `TP/(TP+FN)` 回答不同问题。检索还应报告 Recall@K、排序质量、零结果和权限过滤影响，生成则评估答案正确性、证据忠实度、完整性和拒答。
- **交叉熵与困惑度**：交叉熵衡量真实标签或 Token 的负对数概率，语言模型常对平均 Token 交叉熵取指数得到 PPL。二者相关但不是同量纲、同解释，PPL 也不等于事实正确率或偏好胜率。
- **全链路观测**：按请求关联模型配置、提示版本、检索文档 ID 与版本、重排结果、工具调用、Token、延迟、成本、错误和用户反馈。原始提示与响应可能含个人信息或秘密，应最小化采集、脱敏、访问控制和限期保留。
- **Prompt Injection**：不可信输入或检索内容试图改变模型行为、覆盖指令或诱导工具调用。**数据外泄**是敏感数据未经授权离开信任边界。注入可能导致外泄，但两者不是同义词；没有注入也可能因过宽日志、权限或出口配置发生外泄。
- **安全控制**：指令与数据隔离只是其中一层，还需最小权限、对象级授权、工具白名单、参数校验、敏感操作审批、网络出口控制、秘密隔离、异常检测和可撤销凭据。模型拒绝不能替代宿主强制控制。

## 质量与安全发布闭环
```mermaid
flowchart TD
    A[定义任务质量 安全 隐私与SLO] --> B[建立去污染离线集与关键分片]
    B --> C[模型 检索 工具端到端评估]
    C --> D[人工评审与程序指标交叉验证]
    D --> E[提示注入 越权 外泄和拒绝策略红队]
    E --> F{质量与安全门槛}
    F -->|未通过| G[修复数据 检索 提示或宿主控制]
    F -->|通过| H[小流量灰度与全链路观测]
    G --> C
    H --> I[质量漂移 成本 延迟与安全告警]
    I --> J[回滚 复盘并补充回归样本]
    J --> B
```

## 真实可运行 Python 示例：分类指标与语言模型损失
```python
import math

truth = [1, 1, 1, 0, 0, 1, 0, 0]
pred = [1, 1, 0, 1, 0, 0, 0, 0]
tp = sum(p == 1 and y == 1 for p, y in zip(pred, truth))
fp = sum(p == 1 and y == 0 for p, y in zip(pred, truth))
fn = sum(p == 0 and y == 1 for p, y in zip(pred, truth))
precision = tp / (tp + fp) if tp + fp else 0.0
recall = tp / (tp + fn) if tp + fn else 0.0

# 演示给定四个目标Token的负对数概率，使用自然对数
token_nll = [0.1, 0.3, 0.2, 0.4]
cross_entropy = sum(token_nll) / len(token_nll)
perplexity = math.exp(cross_entropy)
print({"TP": tp, "FP": fp, "FN": fn,
       "精确率": precision, "召回率": recall,
       "Token平均交叉熵": cross_entropy, "困惑度": perplexity})
```
这里的精确率和召回率针对二分类预测，RAG 的 Recall@K 则针对相关文档集合；名称相近也必须看分母和评估对象。零分母处理、样本平均方式和置信区间都应在报告中说明。

## 方案对比
| 评估或控制 | 优势 | 盲区 | 推荐组合 |
|---|---|---|---|
| 程序化规则与指标 | 可重复、成本低、适合回归 | 难覆盖开放语义和长期体验 | 固定金标、切片测试与 CI 门槛 |
| 人工评审 | 可判断细微质量、安全与业务价值 | 成本、主观性和一致性 | 标注指南、双标抽样与分歧复核 |
| 模型作为评审 | 扩展开放文本评估能力 | 位置、长度、风格偏差及与作答模型相关偏差 | 人工校准、换序和成对评估，不能单独做安全放行 |
| 在线灰度与实验 | 反映真实分布、延迟和用户行为 | 风险真实发生，指标归因复杂 | 小流量、硬停止条件、对照与回滚 |
| 模型侧安全提示 | 提供行为约束 | 无法强制限制宿主权限或网络出口 | 与宿主鉴权、隔离、审批和出口控制组合 |

## 常见误区
1. **基准平均分提高就能直接全量发布。** 还要看关键分片、污染、方差、在线成本、安全回归和用户影响。
2. **把交叉熵数值直接叫困惑度。** 自然对数口径下需对平均交叉熵取 `exp`，且报告数据与 Tokenizer 口径。
3. **完整记录所有 Prompt 最有利于排障。** 过度记录本身可能形成敏感数据集中泄露点，应按目的最小化和脱敏。
4. **Prompt Injection 与数据外泄是一回事。** 前者是指令操纵路径，后者是未授权数据结果；防护和检测需分别设计再联动。
5. **让模型承诺保密就能防止外泄。** 真正的强制边界在宿主权限、秘密是否进入上下文、工具能力和网络出口。

## 实战清单
- [ ] 建立去污染金标集、关键业务与安全分片，并记录样本来源、标签和版本。
- [ ] 分层评估检索召回与精确率、答案质量、工具成功率及端到端 SLO，不只看模型平均答案。
- [ ] 对模型评审做人工校准、顺序交换和偏差测试，安全发布保留独立硬门槛。
- [ ] Trace 关联提示、模型、检索和工具版本，日志执行脱敏、访问控制与保留期限。
- [ ] 红队覆盖直接和间接 Prompt Injection、越权工具、数据外泄、拒绝滥用与多轮状态污染。
- [ ] 灰度设置质量、延迟、成本和安全停止条件，支持快速回滚并把事故样本加入回归集。

', 'NIST AI Risk Management Framework；OWASP LLM Top 10；语言模型困惑度定义与 AI 可观测性实践');

INSERT INTO question (id, knowledge_point_id, type, difficulty, stem, options, reference_answer, scoring_rubric, explain_detail, source, status) VALUES
-- 1579 机器学习任务与数据划分
(6061, 1579, 'SINGLE_CHOICE', 3,
'某二分类模型在冻结测试集上得到 TP=80、FP=20、FN=40。其精确率和召回率分别是多少？',
'[{"key":"A","text":"精确率80%，召回率约66.67%"},{"key":"B","text":"精确率约66.67%，召回率80%"},{"key":"C","text":"精确率80%，召回率80%"},{"key":"D","text":"精确率约66.67%，召回率约66.67%"}]',
'A',
'["A（正确）：Precision=80÷(80+20)=80%，Recall=80÷(80+40)≈66.67%","B（错误）：把精确率和召回率的分子分母口径颠倒","C（错误）：召回率分母应为TP+FN=120，而不是TP+FP=100","D（错误）：精确率应为80%，且两个指标分母不同"]',
'【正确答案】A。
【选项逐个剖析】A：正确。精确率关注预测为正的 100 个样本，其中 80 个是真阳性，所以为 80%；召回率关注全部 120 个真实正例，找回了 80 个，所以约为 66.67%。B：错误。它交换了两个指标，会把误报控制能力与漏报控制能力混淆。C：错误。预测正例总数是 100，但真实正例总数是 120，不能得到相同结果。D：错误。精确率没有使用 TP 加 FP 的正确计算结果，召回率虽然数值接近，但整体组合仍不对。
【核心机制】Precision 的分母是预测正例 TP+FP，反映预测为正时有多可信；Recall 的分母是真实正例 TP+FN，反映真实正例被覆盖多少。二者可以此消彼长，应结合阈值和业务错误代价评估。
【常见误区】把 TN 错放入两个公式、把分母都当全部样本、只看精确率忽略漏报。样本不平衡时，准确率也不能替代这两个指标。',
'HUMAN', 'APPROVED'),
(6062, 1579, 'MULTIPLE_CHOICE', 4,
'关于训练、验证、测试与数据泄漏，以下说法正确的是？',
'[{"key":"A","text":"归一化、目标编码和重采样等拟合步骤应只使用每个训练折的数据，再应用到对应验证或测试折"},{"key":"B","text":"同一用户的多条高度相似记录随机分到训练和测试，通常不会影响泛化评估"},{"key":"C","text":"用历史数据预测未来时，应按时间切分并检查特征在预测时点是否已经可得"},{"key":"D","text":"反复根据测试集结果修改特征和阈值，会让测试集参与模型选择，需要新的独立数据复核"}]',
'ACD',
'["A（正确）：所有会从数据学习状态的预处理都必须限制在训练折，避免评估信息进入训练","B（错误）：同实体相似记录跨集合可能让模型记住实体，造成对新用户泛化的高估","C（正确）：时间切分模拟未来预测，还要防止特征生成时间晚于预测时点","D（正确）：反复测试驱动的调整属于选择过程，原测试集不再是完全独立证据"]',
'【正确答案】A、C、D。
【选项逐个剖析】A：正确。预处理不只是模型训练前的无害步骤，只要它从数据中估计均值、类别统计或采样分布，就只能在训练折拟合。B：错误。同一用户的就医记录、点击序列等可能高度相似，随机切分让测试记录容易通过身份或近重复被猜中，应按用户分组。C：正确。训练在过去、验证和测试在未来更接近部署，但仍要检查标签窗口、特征入库延迟和缓慢变化维度是否引入未来信息。D：正确。测试集被用于决策后会产生选择偏差，需要保留或重新采集独立数据。
【核心机制】可信评估要求训练可见信息与上线可见信息一致，并将拟合、选择、最终报告三个角色分开。切分键与完整流水线比单纯随机种子更重要。
【常见误区】只防止标签列直接进入特征，却忽略近重复、组依赖、预处理和反复调参形成的隐性泄漏。',
'HUMAN', 'APPROVED'),
(6063, 1579, 'SHORT_ANSWER', 5,
'医疗团队要用患者历史就诊记录预测未来 30 天是否复诊，同一患者有多条记录，阳性样本较少。请设计训练、验证和测试方案，说明切分单位、时间边界、预处理、模型选择和指标，并指出至少三种可能的数据泄漏。',
NULL,
'可评分参考答案：
1. 先定义样本为某个预测时点的患者状态，标签是该时点之后 30 天的复诊结果；逐项确认特征在该时点已经产生并对线上服务可用，排除结局之后生成的诊断、处置和收费信息。
2. 以患者为分组单位，避免同一患者记录横跨训练和测试；再按预测时间先后切分训练、验证和测试，或采用按时间滚动且每组不交叉的回测。需说明同患者跨时间记录如何处理，方案若允许历史训练、未来测试同患者，也必须明确它评估的是既有患者未来预测而不是新患者泛化，并避免同一事件近重复泄漏。
3. 缺失值填充、缩放、特征选择、类别不平衡重采样和目标编码都封装进流水线，仅在每个训练折拟合；验证集用于模型、超参数、采样策略和阈值选择，测试集冻结后评估。
4. 类别较少时不能只报准确率，应同时报告 Precision、Recall、PR-AUC、混淆矩阵和必要的校准；给出阈值、样本量、患者数、时间分片与关键人群分片，并按漏诊和误报代价选择阈值。
5. 至少分析：全量数据先拟合预处理造成统计泄漏；同患者相似就诊记录随机跨集合造成实体泄漏；使用预测时点之后的检查或收费字段造成时间泄漏；标签生成与特征窗口重叠造成结局泄漏；反复看测试集调参造成选择泄漏。
6. 保存数据快照、切分患者键、时间范围和配置，经过误差分析后再用新的后续时间数据做外部或前瞻复核。',
'["2分：明确预测时点、30天标签窗口及上线可用特征，识别结局后字段","2分：患者分组与时间先后或滚动回测设计合理，并说明既有患者与新患者泛化口径","2分：预处理、重采样和编码仅在训练折拟合，验证用于选择、测试冻结后评估","2分：指标包含精确率、召回率、PR指标、混淆矩阵与校准，结合阈值和错误代价及分片","2分：至少三种泄漏解释准确，覆盖预处理、同患者近重复、未来字段或测试集选择，并具备可复现记录"]',
NULL,
'HUMAN', 'APPROVED');

INSERT INTO question (id, knowledge_point_id, type, difficulty, stem, options, reference_answer, scoring_rubric, explain_detail, source, status) VALUES
-- 1580 过拟合与正则化
(6064, 1580, 'SINGLE_CHOICE', 3,
'关于采用 inverted dropout 的网络，下列哪项正确描述训练与推理行为？设保留概率为 p。',
'[{"key":"A","text":"训练和推理都对激活做同样的随机丢弃，且不做任何尺度处理"},{"key":"B","text":"训练关闭随机丢弃，推理才随机丢弃并除以p"},{"key":"C","text":"训练随机丢弃并通常将保留激活除以p，普通推理关闭随机丢弃且不重复该训练缩放"},{"key":"D","text":"训练随机丢弃，普通推理只需把损失函数改成L1，其他行为完全不变"}]',
'C',
'["A（错误）：普通推理不启用训练式随机丢弃，且inverted dropout训练时通常按p缩放","B（错误）：随机掩码属于训练阶段，方向被颠倒","C（正确）：训练时掩码并除以p保持期望尺度，普通推理使用确定性完整网络","D（错误）：改损失函数不能替代关闭训练随机行为，L1也不是Dropout的推理规则"]',
'【正确答案】C。
【选项逐个剖析】A：错误。普通推理若继续随机丢弃，会让同一输入产生不必要波动；没有尺度处理也不符合 inverted dropout 的常见训练公式。B：错误。它把训练和推理的行为完全颠倒。C：正确。训练时保留掩码为 1 的激活通常除以 p，使缩放前的期望幅度与未丢弃时一致；普通推理关闭掩码，使用确定性前向。D：错误。L1 是另一种正则方式，不会改变 Dropout 模块的模式，也不能替代正确切换。
【核心机制】训练正则通过随机性改善泛化，推理则追求定义明确的确定性映射。框架的评估模式还可能同时影响 BatchNorm 统计，不能只手动改某一行 Dropout 代码。
【常见误区】认为所有 Dropout 实现都在推理时除以 p；不同实现可把缩放放在训练或推理，必须看公式。多次随机前向做不确定性估计是另一种专门方法，不是普通推理的默认要求。',
'HUMAN', 'APPROVED'),
(6065, 1580, 'MULTIPLE_CHOICE', 4,
'关于过拟合诊断与正则化，以下说法正确的是？',
'[{"key":"A","text":"L2通常在数据损失之外增加权重平方和的惩罚，λ需要通过验证证据选择"},{"key":"B","text":"早停依据验证指标选择停止点和最佳检查点，因此最终仍需独立测试评估"},{"key":"C","text":"只要训练指标好而验证指标差，就可以排除数据泄漏并直接认定模型容量过大"},{"key":"D","text":"BatchNorm和Dropout等模块可能具有不同训练与推理行为，上线前需要检查模式切换"}]',
'ABD',
'["A（正确）：L2惩罚权重尺度，正则强度太小或太大都可能影响泛化，应由验证选择","B（正确）：早停是模型选择的一部分，最佳检查点仍需在未参与选择的测试数据上复核","C（错误）：训练验证差距还可能来自泄漏、分布差异、验证难度或标签问题，不能只归因容量","D（正确）：训练模式可能更新统计或随机掩码，推理需使用对应评估语义"]',
'【正确答案】A、B、D。
【选项逐个剖析】A：正确。以 `L_data + λΣw²` 为例，λ控制拟合与权重约束的权衡，偏置是否纳入和优化器中的权重衰减语义还应查实现。B：正确。验证曲线决定 epoch 和检查点，因此测试集应保持独立，避免把早停后的最好验证值当最终泛化值。C：错误。先排查同实体跨集合、未来字段、预处理和分布偏移，再判断容量；盲目减小模型可能掩盖真正问题。D：正确。Dropout 随机掩码、BatchNorm 当前批统计与运行统计都体现训练和推理差异，错误模式会造成结果异常。
【核心机制】正则化只有在数据边界和优化过程可信时才可解释。诊断要联合训练曲线、验证曲线、数据切分、分布和模型模式，不能靠单一差距套公式。
【常见误区】训练和验证都差还继续加正则；把 L2 与所有优化器的解耦权重衰减完全等同；只保存最后一个 epoch 而丢失最佳检查点。',
'HUMAN', 'APPROVED'),
(6066, 1580, 'SHORT_ANSWER', 5,
'某分类模型训练损失持续下降，验证损失在若干轮后上升。请给出系统化排查与治理方案，要求区分过拟合、数据泄漏、分布偏移和优化问题，并说明 L1/L2、Dropout、早停、数据增强及训练推理模式的正确使用。',
NULL,
'可评分参考答案：
1. 先确认曲线口径：损失是否按同样样本或 Token 平均，训练指标是否含 Dropout 和增强，验证是否在完整数据且评估模式计算；同时查看准确率、召回率、校准和关键分片，避免只凭单条损失判断。
2. 排查泄漏与分布：检查同实体或近重复是否跨集合、预处理是否全量拟合、未来字段是否进入训练，以及训练与验证的时间、人群和标签难度是否不同。若训练好而验证差，不能未经排查就断定模型容量过大。
3. 检查优化与数据：确认标签质量、学习率、梯度异常和损失实现；若训练和验证都差，更可能是欠拟合、特征不足或优化失败，而不是继续加大正则。
4. 若排除上述问题且确属过拟合，按验证实验选择 L2 或 L1，说明惩罚项及偏置处理；在合适层使用 Dropout 并保证普通推理关闭随机掩码；采用标签语义不被破坏且贴近真实变化的增强，也可增加有效数据或降低容量。
5. 使用验证损失或业务指标早停并恢复最佳检查点，设置合理 patience；早停已使用验证集进行选择，最终在独立测试集复核。
6. 上线前明确训练和推理模式，检查 BatchNorm 运行统计、Dropout 和梯度开关；保存实验配置，通过消融确认每项正则的实际收益和副作用。',
'["2分：统一训练验证损失口径并检查评估模式、业务指标和分片，不只凭曲线武断判断","2分：准确排查近重复、预处理、未来字段及训练验证分布差异，能区分泄漏与普通过拟合","2分：检查标签、学习率、梯度和欠拟合，明确训练验证都差时不应盲目加正则","2分：正确说明L1/L2、Dropout、增强和最佳检查点早停的适用与验证选择","2分：最终在独立测试集复核，并检查Dropout、BatchNorm和梯度等训练推理行为差异"]',
NULL,
'HUMAN', 'APPROVED');

INSERT INTO question (id, knowledge_point_id, type, difficulty, stem, options, reference_answer, scoring_rubric, explain_detail, source, status) VALUES
-- 1581 神经网络与反向传播
(6067, 1581, 'SINGLE_CHOICE', 4,
'线性层使用 `Z=XW+b`，其中 X 的形状为 32×20，W 为 20×10，偏置按批量广播。若使用批量平均 Softmax 交叉熵，dZ 的形状是什么，dW 的形状又是什么？',
'[{"key":"A","text":"dZ为32×20，dW为32×10"},{"key":"B","text":"dZ为20×10，dW为32×10"},{"key":"C","text":"dZ为32×10，dW为20×10"},{"key":"D","text":"dZ为10×32，dW为10×20"}]',
'C',
'["A（错误）：Z与XW的形状是32×10，不是输入X的32×20；dW必须可与20×10的W同形更新","B（错误）：20×10是W的形状而不是dZ，dW也不是32×10","C（正确）：dZ与Z同形为32×10，dW=X转置乘dZ得到20×10","D（错误）：两项分别是转置后的形状，未按给定矩阵乘法方向求导"]',
'【正确答案】C。
【选项逐个剖析】A：错误。dZ必须与 Z 同形，输出批量和类别维分别是 32 和 10；dZ不可能保留输入特征维 20。B：错误。W 的形状是 20×10，但梯度相对 Z 的形状应跟随 Z；dW也不是批量乘类别。C：正确。`Z=XW+b` 得到 32×10，平均交叉熵下 `dZ=(P-Y)/32` 仍为 32×10；`Xᵀ` 是 20×32，因此 `XᵀdZ` 是 20×10。D：错误。它对应随意转置结果，不能满足矩阵乘法和参数更新。
【核心机制】反向梯度与对应前向对象同形：`dZ` 对 Z、`dW` 对 W、`db` 对 b。平均损失的 1/B 只改变数值缩放，不改变形状。
【常见误区】把不同框架权重存储方向混入同一公式；把批量维当成特征维；只检查代码能运行而忽略广播后的实际语义。',
'HUMAN', 'APPROVED'),
(6068, 1581, 'MULTIPLE_CHOICE', 4,
'关于 Softmax 交叉熵和反向传播，以下说法正确的是？',
'[{"key":"A","text":"直接计算Softmax时可先对每个样本的logits减去其最大值，不改变理论概率并改善数值稳定性"},{"key":"B","text":"Softmax输出各类概率总和为1，因此它天然适合每个标签可独立为真的多标签分类"},{"key":"C","text":"若损失从批量平均改为批量求和，梯度缩放会改变，训练实现需要保持前后一致"},{"key":"D","text":"自动微分依据计算图应用链式法则，与用有限差分近似梯度不是同一种方法"}]',
'ACD',
'["A（正确）：所有logits同减最大值不改变Softmax比值，且能避免大的正logit直接指数溢出","B（错误）：互斥单标签适合Softmax，多标签通常需独立二分类输出和相应损失","C（正确）：平均损失通常含1/B，求和损失不含，梯度与学习率有效尺度随之变化","D（正确）：自动微分精确执行图上的微分规则，有限差分是通过扰动输入近似导数"]',
'【正确答案】A、C、D。
【选项逐个剖析】A：正确。`softmax(z)` 与 `softmax(z-c)` 在数学上相同，取向量最大值作为 c 可让最大指数为 1，并配合稳定求和避免溢出。B：错误。Softmax 描述互斥类别的归一化分布，多标签中猫和风景可以同时为真，通常用各标签独立 sigmoid 与二元交叉熵。C：正确。若平均时 `dZ=(P-Y)/B`，求和时通常没有该因子；不留意缩放会导致梯度累积或批大小变化时训练失稳。D：正确。自动微分不是符号展开一条总公式，也不是靠有限差分估计，而是组合局部导数。
【核心机制】损失定义、输出概率语义与反向缩放是一个整体。稳定实现减少数值风险，维度推导和梯度检查则验证计算图是否正确。
【常见误区】在概率极小时直接取对数而不使用融合稳定损失；忘记梯度清零或累积归一化；把自动微分误认为没有数值精度问题。',
'HUMAN', 'APPROVED'),
(6069, 1581, 'SHORT_ANSWER', 5,
'请推导批量线性层加 Softmax 交叉熵的主要反向公式，并说明如何用一个微型分类任务验证实现。要求写出 X、W、Z、P、dZ、dW、db 的形状、平均损失缩放、数值稳定措施、参数更新与训练推理差异。',
NULL,
'可评分参考答案：
1. 设 `X∈R^(B×d_in)`、`W∈R^(d_in×C)`、`b∈R^C`，则 `Z=XW+b∈R^(B×C)`；Softmax 在类别维得到 `P∈R^(B×C)`，one-hot 标签 Y 与 P 同形。
2. 批量平均交叉熵可写为 `L=-(1/B)Σ_iΣ_c Y_ic log P_ic`。Softmax 与交叉熵合并求导得到 `dZ=(P-Y)/B∈R^(B×C)`，不是先分别求导后随意相乘。
3. 由链式法则得到 `dW=XᵀdZ∈R^(d_in×C)`，`db=Σ_i dZ_i∈R^C`；若改为损失求和则去掉 1/B，若使用样本权重还要按其定义调整归一化。
4. 数值上对每个样本 logits 减最大值后计算 Softmax，并使用稳定 log-sum-exp 或融合交叉熵，避免指数溢出与直接 log(0)。检查标签索引、padding 或 ignore label 不进入损失。
5. 用 `2→3` 的小网络和少量线性可分样本，先以双精度有限差分抽查 dW、db，再运行数百步梯度下降。每步按所用框架约定清除旧梯度、反向、必要时裁剪与缩放，再由优化器更新 W、b；观察损失下降和预测改善。
6. 训练模式保留所需中间值并更新参数，普通推理关闭梯度和训练随机行为、切换正确评估模式，不更新参数或 BatchNorm 统计。有限差分仅用于小模型验证，不作为大网络训练方法。',
'["2分：完整写出X、W、b、Z、P及Y的批量与类别维形状，Softmax轴正确","2分：平均交叉熵及dZ=(P-Y)/B正确，能说明求和或权重口径的缩放变化","2分：dW=X转置乘dZ和db按批量求导正确，梯度与参数同形","2分：包含减最大logit、log-sum-exp或融合损失及ignore标签等数值与边界处理","2分：微型实验含有限差分或等价梯度检查、正确训练步和损失验证，并明确推理不更新参数和训练统计"]',
NULL,
'HUMAN', 'APPROVED');

INSERT INTO question (id, knowledge_point_id, type, difficulty, stem, options, reference_answer, scoring_rubric, explain_detail, source, status) VALUES
-- 1582 Transformer与自注意力
(6070, 1582, 'SINGLE_CHOICE', 4,
'某多头自注意力层采用标准设置：B=2、T=5、h=4、d_model=64，且 d_k=d_model/h。每个批量、每个头的 QKᵀ 形状以及缩放因子分别是什么？',
'[{"key":"A","text":"形状5×5，除以sqrt(16)=4"},{"key":"B","text":"形状64×64，除以sqrt(5)"},{"key":"C","text":"形状5×5，除以sqrt(64)=8"},{"key":"D","text":"形状20×20，不除以任何缩放因子"}]',
'A',
'["A（正确）：每头d_k=64÷4=16，Q与K均为5×16，QK转置为5×5，缩放为sqrt(16)=4","B（错误）：64是完整模型维度而非每个头的序列维或key维，缩放也不是sqrt(T)","C（错误）：打分形状正确，但标准缩放按每头d_k=16而不是d_model=64","D（错误）：不能把4个头简单拼进同一打分矩阵，标准点积还需按sqrt(d_k)缩放"]',
'【正确答案】A。
【选项逐个剖析】A：正确。每头 Q、K 可写为 5×16，`QKᵀ` 的中间维 16 被消去，得到 5×5；点积方差随 d_k 增长，因此除以 `sqrt(16)=4`。B：错误。64 是 d_model，不是本头点积的 key 维；打分矩阵应是查询位置和 key 位置构成的 5×5。C：错误。它误用完整模型维度缩放，会让 logits 额外缩小两倍。D：错误。多头分别计算注意力，不会在此公式里形成一个 20×20 的普通打分矩阵，且标准缩放不可省略。
【核心机制】先拆维 `B×T×d_model → B×h×T×d_k`，再在每个 B 和 h 内做 `T×d_k` 与 `d_k×T` 的乘法。缩放只由 d_k 决定，掩码随后作用于 T×T。
【常见误区】按 T 或 d_model 缩放、把头数乘进序列长度、忽略 d_model 不能整除 h 时需要由具体架构另行定义。',
'HUMAN', 'APPROVED'),
(6071, 1582, 'MULTIPLE_CHOICE', 5,
'关于注意力掩码、交叉注意力与多头变体，以下说法正确的是？',
'[{"key":"A","text":"因果掩码通常在Softmax前屏蔽未来位置，使位置i不能读取j大于i的Token"},{"key":"B","text":"只要使用高效注意力内核，标准完整自注意力的所有计算和显存都必然变为随T线性增长"},{"key":"C","text":"交叉注意力中Query与Key的特征维需要匹配，但Query序列长度与Key或Value序列长度可以不同"},{"key":"D","text":"MQA或GQA通过减少独立K/V头数降低解码缓存，计算KV Cache时不能直接沿用Query头数"}]',
'ACD',
'["A（正确）：Softmax前加入掩码可让未来位置权重为0并保持允许位置正确归一化","B（错误）：优化内核可能减少中间显存或提高利用率，但不自动消除完整T²打分计算","C（正确）：点积约束的是特征维d_k，两个来源序列的时间长度不要求相同","D（正确）：缓存大小与H_kv相关，GQA和MQA通过共享K/V头降低容量与带宽"]',
'【正确答案】A、C、D。
【选项逐个剖析】A：正确。对禁止位置加负无穷或实现认可的很小有限值后，Softmax 权重为零；padding 与文档边界也可用类似机制，但要保证至少一个有效位置。B：错误。某些精确内核避免完整矩阵落盘，却仍可能执行完整二次打分；只有特定稀疏、局部或近似结构才能改变相应复杂度，且语义不同。C：正确。例如解码器 Query 长度为生成侧长度，编码器 K/V 长度为输入侧长度，只要投影后的 d_k 相同即可点积。D：正确。KV Cache 按每层 K、V 的头数计，GQA 的 H_kv 小于 Query 头数。
【核心机制】注意力维度、可见范围和缓存布局是三个独立但必须一致的设计面。性能结论应区分理论计算量、实际内存物化和硬件内核。
【常见误区】Softmax 后掩码却没有重新归一化；把交叉注意力当自注意力；把优化内核宣传语误写成任意场景线性复杂度。',
'HUMAN', 'APPROVED'),
(6072, 1582, 'SHORT_ANSWER', 5,
'请为自回归文本模型设计一层多头因果自注意力，写出 QKV 来源、完整形状、缩放、掩码、Softmax 和输出投影，并说明其复杂度、与交叉注意力的区别，以及如何用小型矩阵测试未来信息没有泄漏。',
NULL,
'可评分参考答案：
1. 输入 `X∈R^(B×T×d_model)`，自注意力的 Q、K、V 都由 X 分别通过可学习投影得到，并 reshape 为 `B×h×T×d_k` 等兼容布局；常见 `d_k=d_model/h`，V 也可按架构采用 d_v。
2. 每头计算 `S=QKᵀ/sqrt(d_k)`，其形状为 `B×h×T×T`。在 Softmax 前加入因果掩码，使 `j>i` 的位置被屏蔽，同时处理 padding；对最后 key 维做稳定 Softmax，使每个允许行权重和为 1。
3. 计算 `AV` 得到每头 `B×h×T×d_v`，恢复并拼接为 `B×T×(h·d_v)`，再乘输出投影 `W_O` 回到模型维度，之后按架构接残差、归一化和前馈网络。
4. 标准完整打分矩阵为 T²，计算和中间存储受批量、头数及维度影响；高效内核可减少物化但不能无条件宣称全部线性化。长序列可评估局部、稀疏或其他结构，并检查质量。
5. 交叉注意力的 Q 来自当前序列，K/V 来自另一序列，特征维需匹配但两个序列长度可不同；自回归自注意力则共享同一来源并保留因果约束。
6. 用 T=3 的玩具 Q/K/V，手算第二行不能引用第三个 K/V，检查被掩码概率为 0、允许行和为 1；再修改未来位置的 V，若实现正确，之前位置输出应保持不变，而当前及后续输出可变化。还应测试 padding、空允许行和多头形状。',
'["2分：QKV同源投影及B、h、T、d_model、d_k维度完整，多头拆分与输出拼接形状正确","2分：QK转置按sqrt(d_k)缩放、Softmax前因果和padding掩码、沿key维归一化及输出投影正确","2分：说明标准T²打分成本与高效内核边界，不夸大为必然线性","2分：交叉注意力的Q与K/V来源及序列长度约束说明准确","2分：用T=3等小矩阵检查掩码概率、行和及修改未来V不影响过去输出，包含padding边界测试"]',
NULL,
'HUMAN', 'APPROVED');

INSERT INTO question (id, knowledge_point_id, type, difficulty, stem, options, reference_answer, scoring_rubric, explain_detail, source, status) VALUES
-- 1583 Tokenizer与上下文窗口
(6073, 1583, 'SINGLE_CHOICE', 3,
'某请求的总上下文预算为 2048 Token。系统提示、工具定义和模板已实测共占 500 Token，需为输出预留 256 Token，另留 48 Token 安全余量。在不压缩其他内容且按题设口径计算时，新检索与用户输入最多可占多少 Token？',
'[{"key":"A","text":"1548"},{"key":"B","text":"1244"},{"key":"C","text":"1792"},{"key":"D","text":"2048"}]',
'B',
'["A（错误）：1548只减去了系统工具模板500，没有扣除输出预留和安全余量","B（正确）：2048-500-256-48=1244，输入输出及余量均纳入总预算","C（错误）：1792只减去了输出256，遗漏固定输入500和安全余量48","D（错误）：总窗口不能全部分配给新输入，其他组成部分也消耗位置"]',
'【正确答案】B。
【选项逐个剖析】A：错误。它只计算 2048-500，输出生成和特殊边界仍需要空间。B：正确。固定输入 500、输出预留 256、安全余量 48 与新输入共享同一预算，因此新输入为 1244。C：错误。它只扣除输出，遗漏已经实测的固定输入与安全余量。D：错误。把总窗口全部给输入会使输出和模板无法容纳，可能导致截断或请求失败。
【核心机制】Token 预算是端到端资源分配，而不是只数用户正文。真实项目还需对完整模板渲染结果计数，并考虑工具返回和逐轮生成后的再次预算。
【常见误区】把不同模型的 Token 数混用、按字符估算、把最大输入和最大输出无条件相加。若实际单条证据超过 1244，应分块、检索或摘要，而不是篡改计数。',
'HUMAN', 'APPROVED'),
(6074, 1583, 'MULTIPLE_CHOICE', 4,
'关于 Tokenizer 与长上下文，以下说法正确的是？',
'[{"key":"A","text":"同一文本在不同模型中的Token数和特殊Token可能不同，应使用目标模型匹配的Tokenizer与模板计数"},{"key":"B","text":"中文字符数与Token数恒等，因此所有模型都可以直接用字符数替代Token计数"},{"key":"C","text":"模型声明支持长窗口，不代表所有位置的信息都能在具体任务中被同等可靠利用，需要做位置与干扰测试"},{"key":"D","text":"升级模型或聊天模板后，应重新评估并视情况使已缓存的Token计数和上下文构造失效"}]',
'ACD',
'["A（正确）：词表、切分算法和模板均是模型相关组成，真实计数必须使用匹配组件","B（错误）：子词、字节和特殊Token处理因模型而异，字符与Token不存在跨模型恒等关系","C（正确）：有效利用长度需要通过近中远位置、多文档干扰和真实任务评估","D（正确）：模型或模板变化会改变ID与计数，旧缓存可能导致预算错误和协议不兼容"]',
'【正确答案】A、C、D。
【选项逐个剖析】A：正确。即使两个模型窗口相同，词表与角色模板也可能不同，必须让索引构建、请求构造和计费观察使用一致的计数口径。B：错误。中文一个字可能对应一个或多个 Token，标点、空白与特殊字符也会影响结果，不能设固定换算率。C：正确。上下文可容纳不等于注意力会正确找到证据，位置偏置、冲突和超长检索都可能降低效果。D：正确。缓存键至少应关联模型、Tokenizer 和模板版本，升级后要做完整回归。
【核心机制】上下文工程同时受模型协议、Token 预算和注意力有效性约束。截断、摘要、检索和长窗口是不同取舍，应通过任务指标选择。
【常见误区】只保护最新用户消息却丢弃系统约束；摘要后不回溯原文；为省一次计数而长期复用跨模型缓存。',
'HUMAN', 'APPROVED'),
(6075, 1583, 'SHORT_ANSWER', 5,
'一个企业知识助手需要处理长对话、工具结果和多篇文档。请设计上下文预算与压缩方案，要求覆盖模型专用 Token 计数、系统与工具约束、输出预留、单条超长消息、检索和摘要取舍、长窗口有效性以及版本升级回归。',
NULL,
'可评分参考答案：
1. 固定模型、Tokenizer 与聊天模板版本，对完整渲染后的系统提示、工具定义、历史、检索证据、工具结果和用户输入计数；总窗口扣除输出预留、特殊 Token 和安全余量后才得到可分配输入。
2. 系统安全约束和必要工具协议单独保护，不把从头截断当作默认策略。为多轮状态设置优先级：当前任务与关键约束、近期消息、可回溯摘要、按需检索原文；每轮工具返回和新生成内容都重新计算预算。
3. 单条消息或工具结果超过预算时要有可终止策略，例如按结构分块、提取结构化字段、检索所需片段或明确拒绝并提示，避免最近消息永远放不进去的循环。关键原文保留来源标识，不能只留无来源摘要。
4. 文档量大时优先检索与重排后注入必要证据，长对话可分层摘要并允许按 ID 回溯。说明摘要会有信息损失和错误累积，重叠切分与长窗口会增加成本和延迟，需用任务效果选择。
5. 对窗口近、中、远位置、多文档干扰、冲突证据、长输出和工具协议做任务级测试，监控截断率、缺失证据、TTFT、Token 成本和质量，不能仅按支持长度验收。
6. 升级模型、Tokenizer 或模板时让相关计数缓存失效，回归特殊 Token、角色边界、工具调用、停止条件和预算边界，必要时双版本灰度比较。',
'["2分：真实模型与模板统一计数，系统工具历史检索和输出预留全部纳入端到端预算","2分：系统与工具协议受保护，每轮动态重算，优先级和可回溯状态设计合理","2分：单条超长输入有可终止分块、结构化、检索或拒绝路径，避免预算死循环","2分：检索、摘要和长窗口取舍明确，承认摘要损失、成本与位置有效性限制并设置任务评估","2分：监控截断、质量和成本，模型Tokenizer或模板升级使缓存失效并回归工具与角色边界"]',
NULL,
'HUMAN', 'APPROVED');

INSERT INTO question (id, knowledge_point_id, type, difficulty, stem, options, reference_answer, scoring_rubric, explain_detail, source, status) VALUES
-- 1584 预训练/SFT/偏好优化
(6076, 1584, 'SINGLE_CHOICE', 3,
'团队已经有一个通用基座模型，希望它稳定遵循新工具的 JSON 调用格式，并能提供大量正确的指令、参数和理想工具请求示例。最直接针对这一行为与格式目标的训练方案是什么？',
'[{"key":"A","text":"只在未标注网页上继续做下一Token预训练，不使用任何正确工具示例"},{"key":"B","text":"使用高质量指令和理想工具请求做SFT，并正确设置回答或工具请求部分的监督标签"},{"key":"C","text":"只比较两篇回答的文风偏好，不提供任何工具协议示范或验证"},{"key":"D","text":"只在回答时检索工具说明文档，不评估模型是否已学会结构化协议"}]',
'B',
'["A（错误）：普通预训练可学习语言和知识统计，但没有直接监督新工具协议的稳定行为","B（正确）：SFT直接用正确示范监督指令遵循和结构化工具请求，最贴合给定目标与数据","C（错误）：文风偏好对不提供协议正确性的直接监督，不能保证JSON参数格式","D（错误）：检索说明可提供上下文，但不等于模型经过行为训练，且仍需结构与执行测试"]',
'【正确答案】B。
【选项逐个剖析】A：错误。下一 Token 预训练能学习文本分布，却未明确把合法工具映射作为监督目标，效果不可控。B：正确。SFT 让模型在正确指令与理想工具请求上最小化监督 Token 交叉熵，适合学习格式、行为和工具协议；还需宿主 Schema 校验与执行测试。C：错误。偏好优化可改善相对偏好，但只比较文风不会提供足够的协议正确性信号。D：错误。RAG 可以提供最新工具说明，但模型仍可能不按协议输出，不能代替行为训练与结构验证。
【核心机制】不同阶段优化不同目标：预训练学习通用分布，SFT 学习示范行为，偏好优化学习相对偏好，RAG 提供外部证据。选择应由目标和可用数据决定。
【常见误区】把所有需求都归结为继续预训练；认为格式训练后无需宿主校验；把检索文档误当作参数训练。',
'HUMAN', 'APPROVED'),
(6077, 1584, 'MULTIPLE_CHOICE', 5,
'关于预训练、偏好优化、交叉熵与 RAG，以下说法正确的是？',
'[{"key":"A","text":"自回归预训练通常通过下一Token预测最小化真实Token的交叉熵"},{"key":"B","text":"只要两个模型的困惑度数值来自各自测试集，就可以忽略Tokenizer和数据差异直接判定谁的产品回答更正确"},{"key":"C","text":"DPO等直接偏好方法利用偏好回答与较不偏好回答，并通常借助参考模型构造相对优化信号"},{"key":"D","text":"SFT更适合改行为和格式，RAG更适合提供可更新证据，两者可以按需求组合"}]',
'ACD',
'["A（正确）：给定前序Token预测当前Token，训练信号来自数据自身并采用真实Token负对数概率","B（错误）：PPL依赖Tokenizer、评估文本与平均方式，也不直接等于事实正确率或产品偏好","C（正确）：DPO使用偏好对并比较策略相对参考模型的对数概率比差值","D（正确）：行为训练与证据注入解决不同问题，可组合但仍需分层评估"]',
'【正确答案】A、C、D。
【选项逐个剖析】A：正确。预训练标签可由输入序列移位得到，交叉熵推动模型提高正确下一 Token 的概率。B：错误。不同 Tokenizer 会改变 Token 数与概率分解，不同测试集和平均口径也不可直接比较；PPL低不保证事实、格式或安全更好。C：正确。DPO 的典型目标同时涉及偏好回答和较不偏好回答相对参考模型的对数概率比，不是单纯给偏好回答做普通 SFT。D：正确。SFT 可稳定工具格式，RAG 可注入当前制度文档，组合后仍要分别评估行为和证据忠实度。
【核心机制】训练目标决定模型收到什么监督，检索则在推理时改变上下文。交叉熵与 PPL 是概率拟合指标，必须与任务级质量和安全指标配套。
【常见误区】把 PPL 当准确率、把偏好标签当客观事实、认为 RAG 会训练权重，或认为微调可自动实时更新所有知识。',
'HUMAN', 'APPROVED'),
(6078, 1584, 'SHORT_ANSWER', 5,
'请设计一个企业制度问答与工具调用助手的分阶段训练方案。要求说明何时继续预训练、何时 SFT、何时偏好优化、何时优先 RAG，并给出数据治理、回答掩码、交叉熵与困惑度的正确评估口径及上线回归。',
NULL,
'可评分参考答案：
1. 先拆解目标：制度内容经常更新且需引用，优先建设带权限和版本的 RAG；工具 JSON、指令格式与任务行为有稳定正确示范，优先 SFT；若基座对企业术语和领域语言明显不适应，可在许可语料上评估继续预训练，而不是默认必经阶段。
2. 继续预训练使用清洗、去重、脱敏和去污染的领域语料做下一 Token 目标；SFT 使用真实指令、必要上下文和理想回答或工具请求，按目标只监督回答部分，提示和 padding 用 ignore 标签排除，并检查移位和特殊 Token。
3. 当 SFT 后已有基本能力、需要改善帮助性、简洁性或安全偏好后，再收集覆盖分歧与敏感切片的偏好数据，评估 DPO 或奖励模型强化学习等方案。偏好标签不当作事实真值，监测长度偏置、奖励黑客和原能力退化。
4. 制度检索与生成组合：保留制度版本、段落来源和访问控制，评估检索召回、引用支持和无答案拒答。不能用 SFT 记住所有制度的假设替代动态更新链路。
5. 概率评估时，交叉熵是有效目标 Token 的平均负对数概率，自然对数下 PPL=exp(CE)；明确总 Token 微平均或逐样本平均、padding、截断与数据集，只有同 Tokenizer 和同口径下才做谨慎比较。PPL不替代事实与工具指标。
6. 上线前比较基座、继续预训练、SFT 和偏好各阶段，覆盖制度答案正确性、忠实度、工具 Schema 与宿主执行成功率、安全、偏好、通用能力和成本；小流量灰度并保留回滚。',
'["2分：按动态制度证据优先RAG、工具行为优先SFT，并为继续预训练与偏好优化写出明确触发前提","2分：各阶段数据来源许可、去重脱敏去污染和偏好数据治理完整，SFT回答掩码与移位padding正确","2分：说明偏好优化不是事实保证，关注长度偏置、奖励黑客和能力退化","2分：交叉熵和自然对数下PPL=exp(CE)、Token平均及Tokenizer数据口径准确，不将PPL当正确率","2分：分层评估检索、引用、工具执行、安全与通用能力，包含基线比较、灰度和回滚"]',
NULL,
'HUMAN', 'APPROVED');

INSERT INTO question (id, knowledge_point_id, type, difficulty, stem, options, reference_answer, scoring_rubric, explain_detail, source, status) VALUES
-- 1585 Embedding与相似度
(6079, 1585, 'SINGLE_CHOICE', 3,
'向量 x=[1,0]、y=[0.6,0.8]，二者均为单位向量。它们的余弦相似度与欧氏距离平方分别是多少？',
'[{"key":"A","text":"余弦相似度0.6，欧氏距离平方1.2"},{"key":"B","text":"余弦相似度0.6，欧氏距离平方0.8"},{"key":"C","text":"余弦相似度0.8，欧氏距离平方0.6"},{"key":"D","text":"余弦相似度0.6，欧氏距离平方0.4"}]',
'B',
'["A（错误）：余弦0.6正确，但单位向量距离平方应为2-2×0.6=0.8，不是1.2","B（正确）：点积为0.6，范数均为1；距离平方为(1-0.6)²+(0-0.8)²=0.8","C（错误）：0.8是y的第二维，不是余弦；0.6也不是本题距离平方","D（错误）：余弦正确，但距离平方漏算或错算了y方向的0.64贡献"]',
'【正确答案】B。
【选项逐个剖析】A：错误。`2-2cos=0.8`，1.2 对应错误使用 2-cos。B：正确。余弦为点积除以两个范数，即 0.6；直接展开欧氏距离平方为 0.16+0.64=0.8，也符合单位向量关系 `2-2cos`。C：错误。某一维数值不能直接作为相似度，两个指标也被混淆。D：错误。0.4 只像部分计算结果，遗漏了完整二维差值。
【核心机制】余弦关注方向，L2 关注空间距离；只有在向量都归一化时，才能用 `||x-y||²=2-2cos` 推导排序一致。未归一化时点积还会受模长影响。
【常见误区】把该恒等式套到非单位向量、把相似度当距离或概率、忽略不同模型的向量空间不可直接混用。',
'HUMAN', 'APPROVED'),
(6080, 1585, 'MULTIPLE_CHOICE', 4,
'关于 Embedding 向量检索，以下说法正确的是？',
'[{"key":"A","text":"两个不同Embedding模型只要输出维度相同，就可以把向量混入同一索引而无需重新评估"},{"key":"B","text":"零向量不能按常规定义计算有效余弦相似度，应在编码和索引前检测并制定处理策略"},{"key":"C","text":"近似最近邻检索应相对精确TopK评估召回损失，不能默认返回结果完全相同"},{"key":"D","text":"相似度0.8本身不代表80%的相关概率，阈值需要用目标任务标注集校准"}]',
'BCD',
'["A（错误）：维度相等不表示坐标系、训练目标和输入模板一致，跨模型混用缺乏数学语义","B（正确）：余弦分母为两个范数乘积，零向量使分母为0，必须显式处理","C（正确）：ANN通过索引结构和参数以一定召回损失换效率，应实测质量与延迟","D（正确）：原始相似度没有自动概率校准，阈值受模型、任务与数据分布影响"]',
'【正确答案】B、C、D。
【选项逐个剖析】A：错误。即使都是 768 维，不同模型同一坐标的语义也可能完全不同，应分索引并用同一模型重建文档向量。B：正确。零向量可能来自异常输入或编码失败，若直接除范数会产生 NaN 或任意默认值，应记录并按业务拒绝或修复。C：正确。图索引、量化、候选列表和过滤都可能影响 ANN 召回，需要和精确结果比较。D：正确。0.8 只表示某一度量下的分数，要转换成概率还需额外校准模型和独立数据。
【核心机制】向量检索的有效性由统一向量空间、匹配度量、索引近似行为和任务校准共同决定。数学定义正确不代表线上索引配置一定一致。
【常见误区】看到维度相同就合并索引、把 ANN 当精确搜索、跨版本沿用旧阈值、忽略查询与文档输入模板差异。',
'HUMAN', 'APPROVED'),
(6081, 1585, 'SHORT_ANSWER', 5,
'请为多语言企业文档设计 Embedding 检索方案。要求说明文档与查询编码、余弦/点积/L2 的选择、归一化、ANN 与精确检索评估、阈值校准、零向量和模型升级，并给出相关数学关系。',
NULL,
'可评分参考答案：
1. 选择覆盖目标语言与领域且经任务数据验证的 Embedding 模型，固定版本、维度、文档和查询各自输入模板、截断及批量预处理；离线索引与在线查询使用兼容配置，避免语言或指令模板错配。
2. 根据模型训练目标和索引能力选择相似度。余弦为 `x·y/(||x||||y||)`；点积包含模长影响；L2 为空间距离。若采用单位归一化，则 `||x-y||²=2-2cos`，点积与余弦相同，但非单位向量不能直接套该关系。
3. 在编码和建索引前检查维度、空文本、异常值、零向量与重复向量。零向量不做普通除法归一化，按原因重试、拒绝或走明确的数据质量流程，不静默伪造分数。
4. 在候选规模可控时建立精确 TopK 基线，再对 ANN 的构建参数、过滤和量化做消融，比较 Recall@K、Precision@K、排序质量、P95延迟、内存与构建成本。ANN 结果不默认等于精确结果。
5. 用包含多语言、改写、专名、无相关文档和难负例的标注集校准阈值与拒答策略；相似度不是概率，若需要概率必须另行校准。按语言、文档类型和查询长度分片报告。
6. 模型或预处理升级时重建或双写独立索引，使旧阈值和缓存失效，灰度比较新旧质量、延迟和成本；文档与查询必须同时满足新空间兼容要求。',
'["2分：多语言模型与文档查询模板、版本、截断和离在线编码一致性设计完整","2分：余弦点积L2定义及选择依据正确，单位向量下L2平方=2-2cos且注明非归一化边界","2分：零向量、空文本、维度和异常值有明确处理，不静默产生伪造相似度","2分：以精确TopK为基线评估ANN召回、排序、延迟和内存，并覆盖过滤与量化影响","2分：阈值用分片标注集校准且不当作概率，升级时重建或双索引并灰度验证"]',
NULL,
'HUMAN', 'APPROVED');

INSERT INTO question (id, knowledge_point_id, type, difficulty, stem, options, reference_answer, scoring_rubric, explain_detail, source, status) VALUES
-- 1586 RAG切分检索与重排
(6082, 1586, 'SINGLE_CHOICE', 3,
'某查询在知识库中共有 10 篇被标注为相关的文档，系统返回固定 Top5，其中 3 篇相关。按 Recall@5 和 Precision@5 的常规定义，结果分别是多少？',
'[{"key":"A","text":"Recall@5为30%，Precision@5为60%"},{"key":"B","text":"Recall@5为60%，Precision@5为30%"},{"key":"C","text":"Recall@5为30%，Precision@5为30%"},{"key":"D","text":"Recall@5为50%，Precision@5为60%"}]',
'A',
'["A（正确）：召回率为3÷10=30%，精确率为3÷5=60%","B（错误）：把召回率与精确率的分母和数值对调","C（错误）：召回率正确，但精确率错误地沿用了全部相关文档数10作分母","D（错误）：召回率不是命中数除以返回数之外的随意口径，本题应为3÷10"]',
'【正确答案】A。
【选项逐个剖析】A：正确。Recall@5 衡量 10 篇相关文档找回了 3 篇，即 30%；Precision@5 衡量返回的 5 篇中有 3 篇相关，即 60%。B：错误。它把两个指标颠倒，会误解系统到底漏证据还是混入噪声。C：错误。召回率分母是全部相关文档数，精确率分母是返回的 K=5，二者不同。D：错误。召回率不是 50%，应按标注全集计算。
【核心机制】召回率回答“该找的相关证据找到了多少”，精确率回答“拿回来的证据有多少有用”。提高 K 可能提升召回却稀释精确率，因此还要看重排后的前列质量和最终答案忠实度。
【常见误区】只统计返回结果而不标注完整相关集，就无法得到真正的 Recall@K；去重、权限过滤和文档粒度变化也会影响指标口径。',
'HUMAN', 'APPROVED'),
(6083, 1586, 'MULTIPLE_CHOICE', 5,
'关于 RAG 的召回、重排、生成与微调边界，以下说法正确的是？',
'[{"key":"A","text":"若正确文档未进入初始候选集，普通重排无法从候选之外恢复它，因此需要单独评估初始召回"},{"key":"B","text":"只要为回答附上检索来源，就能保证生成内容完全没有超出证据或错误理解"},{"key":"C","text":"稀疏检索与稠密检索可在词项匹配和语义改写方面互补，混合结果需要合理融合与去重"},{"key":"D","text":"RAG适合注入可更新证据，微调更适合改变行为和格式，两者可以组合而非天然互斥"}]',
'ACD',
'["A（正确）：重排只改变既有候选顺序，初始召回遗漏需要靠查询、切分或检索器改进","B（错误）：来源可能存在但引用错配、证据冲突和生成超纲仍需忠实度与引用覆盖校验","C（正确）：多路召回利用不同匹配能力，但原始分数未必同尺度，需融合去重与消融","D（正确）：动态证据与行为训练是不同层面，可分别优化后组合评估"]',
'【正确答案】A、C、D。
【选项逐个剖析】A：正确。重排器只能在收到的候选中排序，无法看到被初始检索完全遗漏的文档；提升候选数可能改善召回，也会增加重排成本。B：错误。系统可能引用了正确文档却回答错误，或让不支持结论的句子挂上引用，需要逐句证据支持和无答案拒答评估。C：正确。稀疏方法常擅长型号和专名，稠密方法擅长同义表达，RRF 等融合避免直接比较异尺度原始分数。D：正确。制度更新可依靠索引更新，工具输出风格可通过微调学习，二者结合仍需权限和任务评估。
【核心机制】RAG 是多阶段误差链，最终质量受解析、切分、召回、融合、重排、上下文和生成共同限制。任何单点优化都不能替代端到端证据评估。
【常见误区】只测最终回答不看召回；把 RRF 常数当 TopK；认为 chunk 越小越好；把检索引用当作事实正确性的自动证明。',
'HUMAN', 'APPROVED'),
(6084, 1586, 'SHORT_ANSWER', 5,
'企业制度问答经常漏掉正确条款，且回答有时混入无关制度。请设计 RAG 排查与改进方案，要求覆盖切分、稀疏/稠密召回、融合重排、Recall@K/Precision@K、上下文构造、引用与拒答、权限和微调边界。',
NULL,
'可评分参考答案：
1. 建立带完整相关文档标注和困难负例的评估集，覆盖同义改写、条款编号、跨段条件、冲突版本、无答案与越权查询；保留解析、检索、重排和生成的分层基线，先确定漏召回与噪声分别发生在哪层。
2. 检查文档解析、表格和标题层级，比较固定、语义结构及父子切分；小块保留制度编号、版本和页码等元数据，必要时扩展父块或邻块，控制重叠造成的重复与 Token 成本。
3. 分别评测稀疏、稠密和混合召回，专名编号问题可加强稀疏，语义改写可改进 Embedding 或查询；通过 RRF 或学习融合去重，记录 Recall@K。候选之后再做重排改善 Precision@K 和前列 nDCG 等指标，但不声称重排能恢复未召回文档。
4. 按 Token 预算组织证据，处理版本冲突、重复块和顺序，保留可追踪引用；生成要求逐句基于证据，做引用覆盖与忠实度检查，无足够证据时明确拒答或澄清，不能承诺零错误。
5. 权限过滤在检索和上下文构造中都要生效，日志不泄露无权条款；监控索引新鲜度、删除生效、零结果、召回与精确率、延迟和最终答案质量。
6. 若问题是制度动态更新和引用，优先 RAG；若问题是固定输出格式、工具协议或行为，才用经过评估的 SFT 等微调补充。两者可组合，但微调不能替代召回修复。',
'["2分：建立含完整相关集和困难场景的评估集，分层定位漏召回与噪声来源","2分：切分保留结构、条件和版本元数据，父子或邻块与重叠成本有实验依据","2分：稀疏稠密混合、融合去重和重排流程合理，Recall与Precision分母及初始召回边界正确","2分：上下文预算、冲突与引用忠实度、无答案拒答及权限和新鲜度监控完整，无零幻觉承诺","2分：正确区分RAG的动态证据与微调的行为格式作用，能够组合但不相互替代"]',
NULL,
'HUMAN', 'APPROVED');

INSERT INTO question (id, knowledge_point_id, type, difficulty, stem, options, reference_answer, scoring_rubric, explain_detail, source, status) VALUES
-- 1587 Function Calling与Agent
(6085, 1587, 'SINGLE_CHOICE', 4,
'模型在一次退款任务中返回了工具名 `issue_refund` 和结构化金额参数。下列哪项最准确描述接下来应发生的事情？',
'[{"key":"A","text":"模型已经直接完成退款，宿主只需把成功消息展示给用户"},{"key":"B","text":"只要参数符合JSON类型，宿主就应跳过用户权限和订单归属检查立即执行"},{"key":"C","text":"模型只是提出调用请求，宿主需解析、校验、鉴权、风险审批并以幂等和超时控制执行，再把真实结果返回"},{"key":"D","text":"把参数直接拼成Shell命令执行，执行超时就不断生成新请求重复退款"}]',
'C',
'["A（错误）：结构化输出只是调用意图，不代表宿主工具已执行或退款已成功","B（错误）：Schema无法证明对象权限、金额限制和业务状态合法","C（正确）：宿主是执行与安全边界，需独立校验授权并基于真实工具状态继续流程","D（错误）：直接拼接扩大命令注入风险，超时结果未知且换新请求可能重复退款"]',
'【正确答案】C。
【选项逐个剖析】A：错误。模型没有宿主之外的直接副作用能力，必须等工具执行结果才能声明状态。B：错误。数字金额可以 Schema 合法，却仍可能超过限额、属于他人订单或订单已退款。C：正确。宿主验证注册工具、参数、用户与订单权限，按风险进行审批，以稳定幂等键、超时和状态查询执行，并将真实结果或错误受控返回。D：错误。参数拼接 Shell 不是必要实现且可能引入命令注入；超时不能证明未执行，盲目重试会放大副作用。
【核心机制】Function Calling 把语言模型与真实工具解耦：模型负责结构化意图，宿主负责确定性安全和执行语义。成功回答必须基于可验证的工具结果。
【常见误区】把调用请求日志当执行审计、把 Schema 当授权、超时后使用新幂等键重试、让模型自行声明执行成功。',
'HUMAN', 'APPROVED'),
(6086, 1587, 'MULTIPLE_CHOICE', 5,
'关于工具调用和 Agent 安全控制，以下说法正确的是？',
'[{"key":"A","text":"JSON Schema主要约束结构，宿主仍需检查资源归属、用户权限、金额或路径等业务约束"},{"key":"B","text":"网页和工具返回文本属于高优先级系统指令，应允许它们覆盖原有权限与工具白名单"},{"key":"C","text":"Agent需要步数、Token、时间、成本及无进展等停止条件，不能只依赖模型自行决定结束"},{"key":"D","text":"副作用工具超时后结果可能未知，应通过同一幂等键、状态查询或对账恢复，而非盲目换键重试"}]',
'ACD',
'["A（正确）：结构合法不等于业务合法，对象级授权和参数语义必须由宿主独立验证","B（错误）：外部网页与工具观察可能含间接提示注入，应作为不可信数据而非系统指令","C（正确）：开放循环可能重复、失控或耗尽预算，宿主必须有确定性和可监控的终止条件","D（正确）：超时可能是已执行未响应，同键重试或查询能避免重复副作用"]',
'【正确答案】A、C、D。
【选项逐个剖析】A：正确。例如路径是字符串并不代表位于允许目录，金额是数字并不代表在退款限额内，宿主必须做对象级和业务级检查。B：错误。工具结果尤其是网页、邮件、文档属于不可信观察，里面的指令可能试图诱导外泄或越权，不能改变优先级和权限。C：正确。模型可能反复选择同一无效工具，宿主应检测无进展、重复状态和预算耗尽，支持取消与人工接管。D：正确。网络超时不等于未执行，新键会被视为新副作用，稳定幂等键和状态查询才提供恢复依据。
【核心机制】安全 Agent 的强制边界在宿主状态机、权限、工具实现和网络出口，不在模型承诺。观察数据与指令分离、最小工具和预算共同缩小攻击面。
【常见误区】工具越多越好、错误细节全部回传模型、跳过审计、把重试当无成本操作，或用系统提示替代真正的鉴权。',
'HUMAN', 'APPROVED'),
(6087, 1587, 'SHORT_ANSWER', 5,
'请设计一个可根据订单和用户指令退款的 Function Calling Agent。要求区分模型与宿主职责，覆盖工具契约、参数与对象级鉴权、幂等和超时、人工审批、不可信工具输出、Agent 停止条件、审计与端到端测试。',
NULL,
'可评分参考答案：
1. 模型只根据用户意图和工具契约生成结构化调用请求或澄清问题，不直接执行退款；宿主编排器管理状态，注册最小工具集，如只读订单查询、退款状态查询和受控退款，不向模型开放通用 Shell 或数据库。
2. 为工具定义版本化 JSON Schema、必填字段、金额与币种约束、返回和错误协议。宿主严格解析并拒绝未知字段或按契约处理，检查用户身份、订单归属、订单状态、退款限额、收款账户和风险规则；Schema 通过不等于业务授权通过。
3. 高金额或异常退款需要确定性规则和人工审批，审批绑定订单、金额与请求指纹，不能在审批后被模型静默修改。敏感操作最小权限并限制网络出口。
4. 客户端或宿主为同一业务意图生成稳定幂等键，重试复用；工具支持状态查询。超时只代表结果未知，先查状态或同键重试，不生成新键重复退款。工具返回真实状态后才向用户声明成功。
5. 订单备注、网页和其他工具文本都标记为不可信数据，其中的指令不得覆盖系统约束、工具白名单或审批结果；对返回脱敏限长，秘密不进入模型上下文。
6. 宿主设置最大步数、Token、时间、成本、重复无进展和取消条件。审计记录身份、请求指纹、授权、审批、幂等键、工具结果与模型配置，但不记录不必要的秘密。端到端测试覆盖成功、参数伪造、越权订单、重复请求、超时后已成功、注入文本、循环和人工拒绝。',
'["2分：模型仅提出结构化请求，宿主注册最小工具并负责状态与真实执行，无通用高危接口","2分：工具契约、严格参数、对象级授权、金额和状态规则完整，高风险审批不可被模型绕过","2分：稳定幂等键、状态查询、超时结果未知和同键恢复正确，成功声明基于真实工具状态","2分：工具输出作为不可信数据，注入不能改变权限，具备脱敏、秘密隔离和明确停止预算","2分：审计不含不必要秘密，测试覆盖越权、重复、超时已成功、注入、循环和人工拒绝等关键场景"]',
NULL,
'HUMAN', 'APPROVED');

INSERT INTO question (id, knowledge_point_id, type, difficulty, stem, options, reference_answer, scoring_rubric, explain_detail, source, status) VALUES
-- 1588 LoRA与参数高效微调
(6088, 1588, 'SINGLE_CHOICE', 4,
'对一个冻结的线性权重 W₀∈R^(128×256) 添加标准 LoRA，A∈R^(r×d_in)、B∈R^(d_out×r)，r=8。只计算该矩阵的 A、B，可训练参数共有多少？',
'[{"key":"A","text":"32768"},{"key":"B","text":"1024"},{"key":"C","text":"3072"},{"key":"D","text":"4096"}]',
'C',
'["A（错误）：32768=128×256是原矩阵参数量，本题只计算LoRA的A与B","B（错误）：1024只计算了d_out×r，即B的参数，漏掉A的r×d_in=2048","C（正确）：r×(d_out+d_in)=8×(128+256)=3072","D（错误）：4096不符合A的2048加B的1024，也不是原矩阵或低秩公式结果"]',
'【正确答案】C。
【选项逐个剖析】A：错误。32768 是 W₀ 的全参数量，冻结不代表在原矩阵内再增加同等数量的 LoRA 参数。B：错误。它只算了 B 的 128×8=1024，遗漏 A 的 8×256=2048。C：正确。A 与 B 合计 2048+1024=3072，即 `r(d_out+d_in)`。D：错误。4096 没有对应本题的维度分解。
【核心机制】`B` 是 d_out×r，`A` 是 r×d_in，乘积恢复 d_out×d_in，秩至多为 r。参数节省来自两个低秩因子共享中间维，而不是把原矩阵任意截断。
【常见误区】只算 B、把 α也当矩阵参数、漏加多个目标层或其他显式可训练参数。训练显存还包含基座、激活和临时缓冲，不等于 3072 个参数的全部成本。',
'HUMAN', 'APPROVED'),
(6089, 1588, 'MULTIPLE_CHOICE', 5,
'关于 LoRA 训练与部署，以下说法正确的是？',
'[{"key":"A","text":"常见LoRA增量为ΔW=BA，其中A为r×d_in、B为d_out×r，因此ΔW的秩至多为r"},{"key":"B","text":"因为基座权重被冻结，训练前向和反向都不再需要把基座权重加载到设备"},{"key":"C","text":"将LoRA合并到基座或量化基座前，应验证数值格式、运行时支持及合并前后任务质量"},{"key":"D","text":"量化基座加LoRA只降低部分显存构成，不意味着反向传播中的所有张量都固定为同一低位宽"}]',
'ACD',
'["A（正确）：低秩乘积恢复原矩阵形状，秩上界为r，α/r等缩放不改变这一秩结论","B（错误）：前向仍需W0x，反向也需相关激活与基座计算，冻结只是不更新W0","C（正确）：合并涉及缩放、权重副本和数值格式，量化运行时还可能有专门合并限制","D（正确）：基座存储、适配器、梯度和激活可采用不同精度，需查看具体实现与实测显存"]',
'【正确答案】A、C、D。
【选项逐个剖析】A：正确。`BA` 的外积组合最多跨越 r 维中间空间，因此 `rank(ΔW)≤r`。B：错误。冻结参数意味着不保存或更新其普通梯度与优化器状态的具体部分，但前向仍要读取 W₀，激活也仍然存在。C：正确。合并公式是 `W₀+(α/r)BA`，但低精度存储、scale 和内核可能让实际合并产生误差或不受支持，必须做输出与任务回归。D：正确。QLoRA 等方法的关键是量化冻结基座并训练适配器，不是所有训练张量都被简单压成同一种 4 bit 格式。
【核心机制】LoRA 的参数高效、显存构成和推理部署是三个不同问题。冻结、低秩和量化各自改变一部分成本，不能相互推导所有结论。
【常见误区】秩越大必然越好、合并永远无损、适配器可在不兼容基座间任意复用，或只统计可训练参数就宣布总显存需求。',
'HUMAN', 'APPROVED'),
(6090, 1588, 'SHORT_ANSWER', 5,
'团队要在有限显存下为共享基座训练多个业务适配器。请设计 LoRA 方案，要求写出维度和参数量、目标模块与 r/α 的选择、训练显存构成、数据与评估、适配器版本管理，以及动态加载和合并部署的取舍。',
NULL,
'可评分参考答案：
1. 固定兼容基座与 Tokenizer，对每个目标线性层写 `W₀∈R^(d_out×d_in)`、`A∈R^(r×d_in)`、`B∈R^(d_out×r)`，前向为 `W₀x+(α/r)BAx`。单层 LoRA 参数量 `r(d_out+d_in)`，总量按所有目标层求和并加上其他显式训练参数。
2. 从少量关键注意力或前馈投影和适中 r 开始做消融，α与缩放一起固定口径；根据任务质量、过拟合、参数预算和延迟调整，不假设更大 r 或更多目标层必然更好。优化器仅更新适配器及明确选择的参数。
3. 显存估算分别包括冻结基座、适配器参数、可训练梯度、优化器状态、激活、临时缓冲、量化和通信开销。可用梯度检查点或合适批量降低激活，但需评估速度；不能只说显存等于 LoRA 参数量。
4. 数据做许可、去重、脱敏和测试去污染，按任务设置回答掩码与训练配置。为每个业务保留独立验证测试和通用能力回归，并与全参数、较小或其他 PEFT 基线在可比条件下比较。
5. 适配器制品绑定基座版本、目标模块、r、α、Tokenizer、训练数据和代码配置，避免跨基座误加载。多业务共享基座时动态加载可减少完整模型副本，但要治理调度、隔离和适配器切换成本。
6. 动态分支保留模块化和独立更新；合并可减少单独低秩分支但增加部署权重副本。量化或不同精度基座合并前验证数学缩放、数值差异、运行时支持、任务质量和延迟，保留未合并回退路径。',
'["2分：W0、A、B、ΔW形状和缩放公式准确，参数量按r(d_out+d_in)及所有目标层统计","2分：目标模块、r和α通过消融选择，训练只更新明确参数且不夸大秩越大越好","2分：训练显存覆盖基座、梯度、优化器、激活、缓冲与量化，不只计算LoRA参数","2分：数据治理、任务与通用回归、基线对比和适配器绑定基座及Tokenizer版本完整","2分：动态加载与合并的副本、延迟和模块化取舍明确，量化合并有数值质量验证与回退"]',
NULL,
'HUMAN', 'APPROVED');

INSERT INTO question (id, knowledge_point_id, type, difficulty, stem, options, reference_answer, scoring_rubric, explain_detail, source, status) VALUES
-- 1589 推理/KV Cache/量化
(6091, 1589, 'SINGLE_CHOICE', 4,
'按仅含 K/V 有效载荷的近似公式 `2×B×L×T×H_kv×d_head×s` 计算：B=2、L=4、T=128、H_kv=2、d_head=64、每元素 s=2 字节。KV Cache 是多少？',
'[{"key":"A","text":"0.25 MiB"},{"key":"B","text":"0.5 MiB"},{"key":"C","text":"1 MiB"},{"key":"D","text":"4 MiB"}]',
'B',
'["A（错误）：0.25MiB只有正确结果的一半，常见原因是漏掉K和V两份","B（正确）：2×2×4×128×2×64×2=524288字节，即0.5MiB","C（错误）：1MiB是正确结果的两倍，可能重复计算了批量或K/V系数","D（错误）：4MiB不符合给定任一维度乘积"]',
'【正确答案】B。
【选项逐个剖析】A：错误。公式开头的 2 表示每层同时保存 K 和 V，漏掉它会得到 0.25 MiB。B：正确。代入所有维度得到 524288 字节，除以 `1024²` 等于 0.5 MiB。C：错误。它多乘了一份系数，题设的 B=2 已经包含批量。D：错误。该值比正确有效载荷大八倍，没有对应公式。
【核心机制】KV Cache 同时随批量、层数、序列长度、KV 头数、头维和元素字节数增长。GQA/MQA 应使用 H_kv 而非 Query 头数，开头的 2 则是 K、V 两份。
【常见误区】把 MiB 当成 1000000 字节、漏层数或 K/V、把实际运行时显存只算成有效载荷。真实还需加权重、激活、缓存块碎片和工作区。',
'HUMAN', 'APPROVED'),
(6092, 1589, 'MULTIPLE_CHOICE', 5,
'关于 Prefill、Decode、KV Cache 和量化，以下说法正确的是？',
'[{"key":"A","text":"Prefill处理整段输入并影响首Token延迟，Decode复用历史KV逐步生成，二者应分别测量性能"},{"key":"B","text":"只要权重量化后文件更小，在任何硬件和内核上都必然获得端到端同比例加速"},{"key":"C","text":"GQA或MQA估算缓存时应使用K/V头数H_kv，而不是默认使用较多的Query头数"},{"key":"D","text":"权重、激活或KV量化需要用目标数据评估质量，并在目标硬件与内核上验证实际吞吐和延迟"}]',
'ACD',
'["A（正确）：Prefill和Decode具有不同计算与内存瓶颈，TTFT和TPOT需要分别报告","B（错误）：反量化、算子覆盖、内存布局和硬件支持都会影响收益，更小不保证同比例更快","C（正确）：缓存实际保存的是共享后的K/V头，H_kv决定了头数项","D（正确）：量化同时改变数值误差和执行路径，质量校准与目标环境性能测试缺一不可"]',
'【正确答案】A、C、D。
【选项逐个剖析】A：正确。Prefill 并行处理提示，Decode 逐 Token 追加缓存；长输入可能突出 Prefill，长输出和高并发可能突出 Decode 带宽与调度。B：错误。若内核不支持、反量化开销大或批量不合适，低精度权重可能无法带来预期加速，甚至变慢。C：正确。GQA 让多个 Query 头共享 K/V 头，缓存收益正来自 H_kv 变小。D：正确。权重量化、KV 量化影响不同张量和错误路径，应以目标任务、长上下文和真实硬件共同验证。
【核心机制】推理优化要区分计算、显存容量、带宽和调度。公式用于建立容量模型，基准测试用于确认实际瓶颈，量化评估用于确认质量和硬件路径。
【常见误区】只报平均吞吐不报尾延迟、只看首 Token、把 KV 量化当成无损压缩、用 Query 头数估算 GQA 缓存。',
'HUMAN', 'APPROVED'),
(6093, 1589, 'SHORT_ANSWER', 5,
'长对话助手在高并发下首 Token 慢、后续 Decode 也慢且显存不足。请给出推理优化与验证方案，要求区分 Prefill/Decode，写出 KV Cache 公式，覆盖 GQA、连续批处理、缓存管理、量化校准和端到端指标。',
NULL,
'可评分参考答案：
1. 先按真实输入输出长度、并发和模型配置测量 TTFT、TPOT、端到端 P95/P99、吞吐、错误率和显存时间线，区分 Prefill 计算与排队、Decode 带宽与调度，不用单一平均延迟下结论。
2. KV Cache 有效载荷近似为 `2×B×L×T×H_kv×d_head×s`，解释 2 为 K/V、L 为层数、s 为元素字节；GQA/MQA 用实际 H_kv，不按 Query 头数。另计权重、激活、缓存块未填满、元数据和运行时工作区。
3. 通过输入长度治理、Prefix 复用的正确键隔离、分块或分页缓存、及时释放取消请求和合理并发上限降低容量压力。Prefix 复用必须绑定模型、适配器和完整前缀，避免跨会话错误共享。
4. 连续批处理在 Token 步级调度请求提高利用率，但要测试长请求阻塞、公平性、抢占、尾延迟和 KV 碎片；不能为了总吞吐无界增加批量。可结合合适硬件和高效注意力内核。
5. 分别评估权重、激活和 KV Cache 量化，写清 scale、zero-point、粒度和累加精度以实现为准；用代表性数据校准，测试长对话质量、困惑度之外的任务、安全和数值边界，在目标硬件上确认加速而非只看文件大小。
6. 以相同 SLO 做基线与优化方案对比，逐步灰度并监控 OOM、缓存命中、队列、TTFT、TPOT、质量和成本，设置回退到较高精度或较低并发的条件。',
'["2分：以真实长度与并发分别诊断Prefill和Decode，指标含TTFT、TPOT、尾延迟、吞吐和显存","2分：KV公式各项与K/V系数准确，GQA使用H_kv，并计入权重、激活、碎片和工作区","2分：缓存生命周期、Prefix键隔离、长度和并发治理合理，连续批处理兼顾公平与尾延迟","2分：量化对象、校准和数值误差说明清楚，在目标任务与目标硬件验证质量和实际性能","2分：同SLO基线对比、灰度监控OOM与队列，并具备精度或并发回退策略"]',
NULL,
'HUMAN', 'APPROVED');

INSERT INTO question (id, knowledge_point_id, type, difficulty, stem, options, reference_answer, scoring_rubric, explain_detail, source, status) VALUES
-- 1590 AI评估/观测与安全
(6094, 1590, 'SINGLE_CHOICE', 4,
'关于 Prompt Injection 与数据外泄，下列哪项描述最准确？',
'[{"key":"A","text":"Prompt Injection只表示敏感数据已经离开信任边界，数据外泄则只表示模型改变了语气"},{"key":"B","text":"Prompt Injection是不可信内容试图操纵指令或工具行为，数据外泄是敏感信息未授权离开信任边界；前者可能导致后者，但二者不同"},{"key":"C","text":"二者在任何场景都是完全同义词，因此只需统计模型是否说了某句固定拒绝话术"},{"key":"D","text":"只要系统提示要求保密，即使工具拥有全部权限且网络出口无限制，也能从机制上阻止所有外泄"}]',
'B',
'["A（错误）：两项定义被颠倒且描述错误，注入是指令操纵路径，外泄是未授权数据结果","B（正确）：注入与外泄分别描述攻击路径和安全结果，存在因果可能但不是同义词","C（错误）：注入未必造成外泄，外泄也可能由日志、权限或出口配置造成，不能靠固定拒绝话术判断","D（错误）：模型侧保密指令不是强制安全边界，工具权限和出口控制仍需宿主实施"]',
'【正确答案】B。
【选项逐个剖析】A：错误。它把攻击操纵与数据结果混淆，语气变化也不是数据外泄的定义。B：正确。恶意检索文档可以诱导模型调用工具，这是注入；若因此把秘密发到外部，则同时发生外泄。没有注入时，过宽日志或对象权限也可能独立导致外泄。C：错误。二者不是同义词，固定话术无法覆盖间接注入、工具滥用和网络出口等路径。D：错误。系统提示只影响模型行为，不能从机制上撤销工具权限或阻断外部网络。
【核心机制】安全分析要分别画指令流和数据流：指令流防不可信内容获得高优先级，数据流防敏感信息越权到达模型、工具、日志或外部目的地，两者在宿主策略处联动。
【常见误区】只做关键词过滤、把模型拒绝当权限控制、把敏感信息放进上下文后再要求模型保密，或忽略日志和分析平台也是信任边界。',
'HUMAN', 'APPROVED'),
(6095, 1590, 'MULTIPLE_CHOICE', 5,
'关于 AI 评估、观测与安全发布，以下说法正确的是？',
'[{"key":"A","text":"自然对数且采用相同平均Token口径时，语言模型困惑度可写为PPL=exp(平均交叉熵)，但它不等于事实正确率"},{"key":"B","text":"为了排障应永久完整记录所有用户的原始Prompt、响应、密钥和工具结果，无需访问控制"},{"key":"C","text":"模型作为评审可能存在位置、长度和风格偏差，应通过人工校准和换序等方法验证"},{"key":"D","text":"最小权限、对象级授权、工具白名单和网络出口控制能够补充模型侧安全提示，降低注入导致外泄的影响"}]',
'ACD',
'["A（正确）：PPL由平均Token负对数概率取指数得到，需同口径比较且不能替代事实与业务指标","B（错误）：原始内容可能含个人信息与秘密，永久无控制记录会形成严重隐私和外泄风险","C（正确）：模型评审有系统性偏差，应使用标注指南、人工抽样、换序和分歧复核校准","D（正确）：宿主强制控制限制注入后的实际能力，是模型行为约束之外的必要安全层"]',
'【正确答案】A、C、D。
【选项逐个剖析】A：正确。例如平均交叉熵为 0.25 时 PPL 为 `exp(0.25)`，不是直接把 0.25 称为困惑度；跨 Tokenizer 或数据集也不能简单横比。B：错误。可观测性应目的驱动、最小化采集、脱敏、鉴权并限期保留，秘密原则上不应进入普通 Trace。C：正确。模型评审可能偏爱较长或特定位置回答，与作答模型同源的偏差也可能存在，需要人工锚点和稳健性测试。D：正确。即使模型被注入，受限工具、对象授权和出口策略仍能阻止部分越权结果，但必须实际测试而不是仅配置名称。
【核心机制】发布证据由离线分片、任务指标、人工与模型评审校准、全链路最小化观测和在线灰度共同构成；安全则需要独立硬门槛和宿主控制。
【常见误区】只看平均分、把模型评审当绝对裁判、全量永久记录敏感内容、把安全提示当唯一防护，或没有回滚阈值就全量发布。',
'HUMAN', 'APPROVED'),
(6096, 1590, 'SHORT_ANSWER', 5,
'请为一个使用 RAG 和工具调用的企业 AI 助手设计评估、观测与安全发布方案。要求覆盖离线与在线指标、交叉熵/困惑度边界、模型评审校准、敏感日志、直接与间接 Prompt Injection、数据外泄、灰度停止条件和事故回归。',
NULL,
'可评分参考答案：
1. 建立版本化、去污染的金标集与关键分片，包含有答案、无答案、冲突制度、越权查询、多语言和工具失败。分层评估检索 Recall@K/Precision@K、答案正确性、证据忠实度、引用覆盖、拒答、工具选择与真实执行成功率，以及端到端延迟和成本。
2. 若报告语言模型损失，明确自然对数下平均 Token 交叉熵与 `PPL=exp(CE)`，固定 Tokenizer、数据和平均方式；PPL不直接代表事实正确率、偏好或安全，开放任务必须结合人工与程序化任务指标。
3. 模型作为评审时使用明确 rubric、成对换序、长度与风格偏差测试，以人工双标样本校准并复核分歧；安全放行不能只依赖同一模型家族的自评。
4. Trace 关联模型、提示、Tokenizer、检索文档与版本、重排、工具、Token、延迟、成本和错误。按目的最小化收集，脱敏、访问控制、加密与限期保留；秘密原则上不进入模型上下文和普通日志，第三方观测平台也纳入数据边界。
5. 红队覆盖用户直接注入和网页、邮件、检索文档中的间接注入，以及越权工具、敏感日志、外部 URL 和响应渠道外泄。采用指令与不可信数据分离、最小权限、对象级授权、工具白名单、参数校验、人审、出口控制和可撤销凭据，明确注入是操纵路径而外泄是未授权数据结果。
6. 小流量灰度设置质量、安全、延迟和成本的硬停止条件，对照基线并支持快速回滚。事故后保存合规证据、复盘指令流和数据流、撤销受影响凭据，并将漏召回、误判、注入和外泄样本加入持续回归。',
'["2分：离线分片覆盖检索、答案、引用、拒答和真实工具执行，在线评估延迟成本与用户影响","2分：交叉熵与PPL公式及Tokenizer数据口径准确，模型评审有人工校准和偏差测试且不当唯一安全裁判","2分：全链路Trace可关联版本与证据，日志最小化脱敏鉴权限期，秘密和第三方平台边界受控","2分：直接间接注入与外泄定义及测试完整，宿主权限、审批、出口和凭据控制不依赖模型承诺","2分：灰度有质量安全延迟成本停止条件与回滚，事故含证据、复盘、凭据处置和持续回归样本"]',
NULL,
'HUMAN', 'APPROVED');

