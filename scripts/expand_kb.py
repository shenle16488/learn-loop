#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""知识库大规模扩充：18 个新领域 × 20 知识点 = 360 张强化零基础知识卡
断点续跑：已存在的领域/知识点/知识卡自动跳过
"""
import os, sys, json, time, subprocess, threading, random
from concurrent.futures import ThreadPoolExecutor, as_completed
import requests

ZHIPU_API_KEY = os.environ.get('ZHIPU_API_KEY')
ZHIPU_CHAT = 'https://open.bigmodel.cn/api/paas/v4/chat/completions'
APP_BASE = 'http://localhost:9090'
WORKERS = 5
LOG_PATH = r'D:\Trae-CN\default\learn-loop\expand18.log'

_lock = threading.Lock()
def log(msg):
    line = f'[{time.strftime("%H:%M:%S")}] {msg}'
    with _lock:
        print(line, flush=True)
        with open(LOG_PATH, 'a', encoding='utf-8') as f:
            f.write(line + '\n')

def sh(sql):
    # SQL 通过 stdin 传入：走 argv 时 Windows→WSL 会把中文字符按 cp1252 误解码，导致入库乱码
    r = subprocess.run(['wsl','-d','Ubuntu-24.04','docker','exec','-i','learn-loop-mysql',
                        'mysql','--default-character-set=utf8mb4','-N','-B',
                        '-ulearnloop','-plearnloop123','learn_loop'],
                       input=(sql + ';').encode('utf-8'),
                       capture_output=True, timeout=120)
    return r.stdout.decode('utf-8','replace').strip()

def sql_escape(s):
    return (s or '').replace('\\', '\\\\').replace("'", "''")

def zhipu_chat(messages, json_mode=False, max_tokens=4096, retries=4):
    headers = {'Authorization': f'Bearer {ZHIPU_API_KEY}', 'Content-Type': 'application/json'}
    body = {'model': 'glm-4-flash', 'messages': messages,
            'temperature': 0.6, 'max_tokens': max_tokens}
    if json_mode:
        body['response_format'] = {'type': 'json_object'}
    last_err = None
    for attempt in range(retries):
        try:
            r = requests.post(ZHIPU_CHAT, headers=headers, json=body, timeout=300)
            if r.status_code == 429 or r.status_code >= 500:
                raise RuntimeError(f'HTTP {r.status_code}: {r.text[:120]}')
            r.raise_for_status()
            content = r.json()['choices'][0]['message']['content']
            if json_mode:
                try:
                    return json.loads(content)
                except Exception:
                    s, e = content.find('{'), content.rfind('}')
                    if s < 0 or e <= s:
                        s, e = content.find('['), content.rfind(']')
                    return json.loads(content[s:e+1])
            return content
        except Exception as e:
            last_err = e
            time.sleep(2 + attempt * 3 + random.random())
    raise RuntimeError(f'AI failed: {last_err}')

# ============================================================
# 18 个新领域
# ============================================================
NEW_DOMAINS = [
    ('HTML 与 CSS 基础',        'frontend', '从最基础的标签、盒模型讲起，讲清网页结构和样式是怎么排出来的'),
    ('JavaScript 核心与进阶',   'frontend', '变量、作用域、闭包、原型、异步、事件循环等 JS 核心机制'),
    ('TypeScript 类型系统',     'frontend', '类型标注、泛型、类型体操、工程中的 TS 最佳实践'),
    ('React 框架与生态',        'frontend', '组件、Hooks、状态管理、路由、React 18 新特性'),
    ('Vue 框架与生态',          'frontend', '响应式原理、组件通信、Vue Router、Pinia、Vue 3 组合式 API'),
    ('前端工程化与构建工具',    'frontend', 'Webpack、Vite、Babel、包管理、模块化、CI/CD 与发布'),
    ('前端性能优化',            'frontend', '加载性能、渲染性能、Core Web Vitals、监控与优化手段'),
    ('小程序与跨端开发',        'frontend', '微信小程序、Taro、uni-app、React Native、跨端原理与取舍'),
    ('UI/UX 设计与交互',        'frontend', '设计原则、布局栅格、色彩字体、交互反馈、可用性'),
    ('Node.js 后端开发',        'node', '事件循环、模块系统、Express/Nest、流、进程、性能调优'),
    ('Python 编程与工程实践',   'python', '语法基础、数据结构、面向对象、常用库、虚拟环境、打包与工程化'),
    ('移动端开发',              'mobile', 'Android、iOS、Flutter、React Native 的架构、生命周期与性能'),
    ('C++ 与系统编程',          'cpp', '指针、内存管理、STL、面向对象、多线程、编译链接与性能'),
    ('Rust 语言编程',           'rust', '所有权、借用、生命周期、trait、并发安全、工程实践'),
    ('数据工程与 ETL',          'data', '数据采集、清洗、调度、数仓分层、Airflow、数据质量'),
    ('数据库内核实现',          'database', '存储引擎、B+ 树、事务、MVCC、日志、查询优化器原理'),
    ('算法与数据结构进阶',      'java', '动态规划、图论、高级数据结构、复杂度分析与刷题套路'),
    ('产品思维与需求分析',      'product', '需求挖掘、用户故事、优先级、指标体系、PRD 与协作'),
]

POINT_PROMPT = """你是资深技术专家，正在为一个面向零基础学习者的知识库构建「{domain}」领域。

领域说明：{desc}

请列出这个领域最核心、最值得学习的 20 个知识点，按学习顺序从入门到进阶排列。

要求：
1. 必须是该领域真正重要的知识点，覆盖基础概念、核心机制、常用工具、进阶主题
2. 名称精炼（12 字以内），要具体，不要"概述""简介"这类空泛词
3. 每个知识点给出一句话说明（40 字以内，讲清它是什么、有什么用）
4. difficulty 1-5（1=零基础可学，5=很深入），frequency 1-5（5=面试/实战最高频）

严格输出 JSON：
{{"points":[{{"name":"","description":"","difficulty":2,"frequency":4}}]}}"""

CARD_PROMPT = """你是一位极其擅长教学的资深工程师，正在为零基础学习者写知识库卡片。

领域：{domain}
知识点：{name}

【最重要的要求】
读者是完全的零基础小白。所有专业术语第一次出现时必须立刻用大白话解释；不能假设读者有任何前置知识；每个抽象概念都必须配一个具体、生活化的例子。

请严格按以下 9 个部分输出 Markdown（每部分以 ## 标题开头），总字数 2500~3500 字：

## 一句话理解
用一个生活里的类比讲清它是什么，让完全不懂的人也能瞬间明白。

## 为什么需要它
它解决了什么真实问题？不用它会怎样？举一个具体的场景。

## 核心概念逐个讲
把涉及的每一个关键术语拆开解释（每个术语：是什么 + 生活化例子 + 在代码中长什么样）。至少 4 个概念。

## 它是怎么工作的
用分步骤的方式讲清内部流程（第 1 步…第 2 步…），可用简单的文字流程图表示。

## 完整示例一：最小可运行
给出一段完整可运行的基础示例（该领域最常用的语言，前端领域用 HTML/JS，Python 领域用 Python），每一行或每个关键块都有中文注释，并在代码后解释输出结果和为什么。

## 完整示例二：真实场景
给出一个更贴近实际项目的示例（同样完整可运行、有注释），并说明它和示例一的区别、多了什么。

## 常见误区
列出 4 条零基础学习者最容易理解错的地方，每条写清：错误理解 → 为什么错 → 正确理解。

## 实战建议
在真实工作中什么时候该用、怎么选型、要注意什么坑。

## 自测与面试问答
8 个由浅入深的问题及简要答案（Q: … A: …）。

【格式要求】
- 不要写任何前言、后记、免责声明
- 不要用 ``` 把整篇内容包起来
- 代码块正常使用 ```语言 标记
- 直接输出正文"""

# ============================================================
# 阶段 1：创建领域
# ============================================================
log('=' * 60)
log('阶段 1：创建 18 个新领域')
existing = set(x.strip() for x in sh('SELECT name FROM knowledge_domain;').split('\n') if x.strip())
max_sort = int(sh('SELECT COALESCE(MAX(sort_order),0) FROM knowledge_domain;') or 0)

domain_ids = {}
for name, stack, desc in NEW_DOMAINS:
    if name in existing:
        did = sh(f"SELECT id FROM knowledge_domain WHERE name='{sql_escape(name)}';")
        domain_ids[name] = int(did)
        log(f'  已存在 domain={did} {name}')
        continue
    max_sort += 1
    sh(f"INSERT INTO knowledge_domain (name, tech_stack, sort_order) VALUES "
       f"('{sql_escape(name)}','{stack}',{max_sort});")
    did = int(sh(f"SELECT id FROM knowledge_domain WHERE name='{sql_escape(name)}';"))
    domain_ids[name] = did
    log(f'  + domain={did} {name} [{stack}]')

log(f'领域就绪: {len(domain_ids)} 个')

# ============================================================
# 阶段 2：生成并插入知识点
# ============================================================
log('=' * 60)
log('阶段 2：为每个领域生成 20 个知识点')

def ensure_points(name, desc, did):
    cnt = int(sh(f'SELECT COUNT(*) FROM knowledge_point WHERE domain_id={did};') or '0')
    if cnt >= 20:
        log(f'  {name}: 已有 {cnt} 个，跳过')
        return 0
    data = zhipu_chat([
        {'role': 'system', 'content': '你是资深技术专家，只输出 JSON。'},
        {'role': 'user', 'content': POINT_PROMPT.format(domain=name, desc=desc)}
    ], json_mode=True)
    points = data.get('points', [])
    if not points:
        log(f'  {name}: 生成知识点失败')
        return 0
    existing_names = set(x for x in sh(f'SELECT name FROM knowledge_point WHERE domain_id={did};').split('\n') if x.strip())
    inserted = 0
    for p in points[:20]:
        pname = (p.get('name') or '').strip()
        if not pname or pname in existing_names:
            continue
        d = max(1, min(5, int(p.get('difficulty', 2))))
        f = max(1, min(5, int(p.get('frequency', 3))))
        pdesc = (p.get('description') or '')[:200]
        sh(f"INSERT INTO knowledge_point (domain_id, parent_id, name, difficulty, frequency, description) "
           f"VALUES ({did}, 0, '{sql_escape(pname)}', {d}, {f}, '{sql_escape(pdesc)}');")
        existing_names.add(pname)
        inserted += 1
    log(f'  {name}: +{inserted} 个知识点')
    return inserted

total_new_points = 0
for name, stack, desc in NEW_DOMAINS:
    try:
        total_new_points += ensure_points(name, desc, domain_ids[name])
    except Exception as e:
        log(f'  {name} 知识点生成异常: {e}')
log(f'新增知识点合计: {total_new_points}')

# ============================================================
# 阶段 3：并行生成知识卡
# ============================================================
log('=' * 60)
log('阶段 3：并行生成强化零基础知识卡')

todo = []
for line in sh("""
SELECT p.id, p.name, d.name FROM knowledge_point p
JOIN knowledge_domain d ON d.id=p.domain_id
WHERE NOT EXISTS (SELECT 1 FROM knowledge_card c WHERE c.knowledge_point_id=p.id)
ORDER BY p.id;""").split('\n'):
    if line.strip():
        parts = line.split('\t')
        todo.append((int(parts[0]), parts[1], parts[2]))

log(f'待生成知识卡: {len(todo)} 张，并发 {WORKERS}')
stats = {'ok': 0, 'fail': 0, 'fail_ids': []}

def build(item):
    pid, pname, dname = item
    for attempt in range(1, 4):
        try:
            content = zhipu_chat([
                {'role': 'system', 'content': '你是极擅长教学的资深工程师，善于把复杂技术讲给零基础小白听。'},
                {'role': 'user', 'content': CARD_PROMPT.format(domain=dname, name=pname)}
            ], max_tokens=4096)
            if not content or len(content.strip()) < 800:
                raise RuntimeError(f'内容过短 {len(content or "")}')
            r = requests.post(f'{APP_BASE}/api/knowledge/cards',
                              json={'knowledgePointId': pid, 'title': pname, 'content': content},
                              timeout=300)
            data = r.json()
            if data.get('code') == 0:
                chunks = data.get('data', {}).get('indexedChunks')
                log(f'  OK point={pid} [{dname}] {pname} 字数={len(content)} 切片={chunks}')
                return ('ok', pid)
            raise RuntimeError(f'后端 {json.dumps(data, ensure_ascii=False)[:150]}')
        except Exception as e:
            log(f'  RETRY({attempt}) point={pid} {pname}: {e}')
            time.sleep(3 * attempt)
    log(f'  FAIL point={pid} {pname}')
    return ('fail', pid)

t0 = time.time()
with ThreadPoolExecutor(max_workers=WORKERS) as ex:
    futs = [ex.submit(build, it) for it in todo]
    for i, f in enumerate(as_completed(futs), 1):
        status, pid = f.result()
        if status == 'ok':
            stats['ok'] += 1
        else:
            stats['fail'] += 1
            stats['fail_ids'].append(pid)
        if i % 10 == 0:
            log(f'进度: {i}/{len(todo)} 成功={stats["ok"]} 失败={stats["fail"]} '
                f'耗时={int(time.time()-t0)}s')

log('=' * 60)
log(f'完成：成功={stats["ok"]} 失败={stats["fail"]} 耗时={int(time.time()-t0)}s')
if stats['fail_ids']:
    log(f'失败知识点: {stats["fail_ids"]}')
