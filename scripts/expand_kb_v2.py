#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""知识库强化版：零基础深度卡（两段式生成，含版本对比）
用法：python expand_kb_v2.py [new|fix|old]
- new: 18 个新领域 360 个知识点 | fix: 仅新领域中不达标的卡 | old: 1~57 旧领域 1140 张全量升级
- 已有卡：PUT 更新（版本 +1）；无卡：POST 新建
"""
import os, sys, json, time, subprocess, threading, random
from concurrent.futures import ThreadPoolExecutor, as_completed
import requests

ZHIPU_API_KEY = os.environ.get('ZHIPU_API_KEY')
ZHIPU_CHAT = 'https://open.bigmodel.cn/api/paas/v4/chat/completions'
APP_BASE = 'http://localhost:9090'
WORKERS = 5

# new: 18 个新领域全量 | fix: 新领域中不达标的卡重生成 | old: 1~57 旧领域全量升级
MODE = sys.argv[1] if len(sys.argv) > 1 else 'new'
CONF = {
    'new': (58, 75, r'D:\Trae-CN\default\learn-loop\expand18_v2.log'),
    'fix': (58, 75, r'D:\Trae-CN\default\learn-loop\fix22.log'),
    'old': (1, 57, r'D:\Trae-CN\default\learn-loop\upgrade_old.log'),
}
DOM_LO, DOM_HI, LOG_PATH = CONF[MODE]

_lock = threading.Lock()
def log(msg):
    line = f'[{time.strftime("%H:%M:%S")}] {msg}'
    with _lock:
        print(line, flush=True)
        with open(LOG_PATH, 'a', encoding='utf-8') as f:
            f.write(line + '\n')

def sh(sql):
    r = subprocess.run(['wsl','-d','Ubuntu-24.04','docker','exec','learn-loop-mysql',
                        'mysql','--default-character-set=utf8mb4','-N','-B',
                        '-ulearnloop','-plearnloop123','learn_loop','-e',sql],
                       capture_output=True, timeout=120)
    try:
        return r.stdout.decode('utf-8').strip()
    except Exception:
        return r.stdout.decode('gbk','ignore').strip()

def chat(messages, max_tokens=4096, retries=4):
    headers = {'Authorization': f'Bearer {ZHIPU_API_KEY}', 'Content-Type': 'application/json'}
    body = {'model': 'glm-4-flash', 'messages': messages,
            'temperature': 0.55, 'max_tokens': max_tokens}
    last = None
    for attempt in range(retries):
        try:
            r = requests.post(ZHIPU_CHAT, headers=headers, json=body, timeout=300)
            if r.status_code in (429, 500, 502, 503):
                raise RuntimeError(f'HTTP {r.status_code}')
            r.raise_for_status()
            return r.json()['choices'][0]['message']['content']
        except Exception as e:
            last = e
            time.sleep(2 + attempt * 3 + random.random())
    raise RuntimeError(f'AI failed: {last}')

COMMON = """读者是完全零基础的初学者，可能只有一点点编程概念。
硬性要求：
1. 任何专业术语第一次出现，必须立刻用"（也就是……）"的方式用大白话解释，不许假定读者知道。
2. 每个抽象概念都必须配一个生活中的具体例子。
3. 讲解要井井有条：先给整体地图，再逐块展开，层层递进，不要跳步。
4. 多用小标题、列表、表格、代码块，不要写成大段散文。
5. 语气像一位耐心的老师，承认难点并把它拆小。
6. 只输出正文，不要任何前言、后记、免责声明；不要用 ``` 包裹整篇。"""

PART1_PROMPT = """你在写知识库卡片的前半部分。

领域：{domain}
知识点：{name}

""" + COMMON + """

请输出以下 5 个部分（Markdown，## 标题），合计 3000 字左右：

## 零基础导读
- 用 2~3 句话说明：这张卡讲什么、学完你能做到什么
- 明确写出"前置知识：无"或需要的最小前置知识（并简要补充该前置知识）
- 画一张概念地图（用嵌套列表表示这张卡的知识结构：分几块、每块包含哪些子概念）

## 一句话理解
先给一个生活类比（越日常越好，比如做饭、快递、图书馆、交通），再用一句话给出准确定义。

## 为什么需要它
- 不用它会遇到什么具体麻烦？举一个真实开发或使用中的场景
- 它出现的背景：是为了解决什么问题

## 核心概念逐个讲
至少 6 个关键术语，每个都用固定三小段讲：
- 是什么（大白话定义）
- 生活例子（具体场景）
- 代码里/实际中长什么样（给一小段代码或一个实际形态）
术语之间要说明关系（谁包含谁、谁依赖谁）。

## 它是怎么工作的
分步骤讲清内部流程：第 1 步……第 2 步……，每一步说明"输入什么、做什么、输出什么"，
并给出一个文字版流程图（用箭头和缩进表示），最后用一段话串起整个过程。"""

PART2_PROMPT = """你在写知识库卡片的后半部分。前面部分已经讲过概念和工作原理，现在写实践部分。

领域：{domain}
知识点：{name}

""" + COMMON + """

请输出以下 4 个部分（Markdown，## 标题），合计 3000 字左右：

## 完整示例一：最小可运行
- 一段完整、可直接运行的最小示例（该领域最常用的语言；前端用 HTML/JS，Python 领域用 Python，Java 领域用 Java）
- 每一行或每个关键代码块后都要有中文注释说明"这行在干什么、为什么这么写"
- 代码后写清：运行结果是什么、为什么是这个结果、如果改一个地方会发生什么

## 完整示例二：真实项目场景
- 一个更接近实际工作的例子（比示例一多出哪些真实要素：异常处理、边界情况、组合使用等）
- 同样逐行注释
- 明确写出"它和示例一的区别"

## 版本演进与差异对比
- 必须给出一张 Markdown 表格：版本/方案、发布时间或背景、关键变化、当前是否推荐
- 给出新旧版本（或不同方案）的代码写法对比，用两个代码块并列说明"旧写法"和"新写法"
- 说明升级时要注意的兼容性问题
- 如果这个知识点本身没有"版本"概念，就对比至少 3 种不同实现方式/替代工具的差异与取舍

## 常见误区与自测
先列 5 条零基础最容易犯的错误，每条格式为：
- 错误理解：…… → 为什么错：…… → 正确理解：……（尽量配一段错误代码和正确代码对比）
然后给出 10 个由浅入深的自测/面试问题及简答（Q: …… A: ……）。"""

# ---------- 按模式取目标知识点 ----------
WHERE_EXTRA = ''
if MODE == 'fix':
    WHERE_EXTRA = f"""
  AND p.id IN (SELECT kp.id FROM knowledge_point kp JOIN knowledge_card kc ON kc.knowledge_point_id=kp.id
               WHERE kp.domain_id BETWEEN {DOM_LO} AND {DOM_HI}
               GROUP BY kp.id
               HAVING MAX(CHAR_LENGTH(kc.content))<4500
                   OR MAX(kc.content LIKE '%它是怎么工作的%')=0
                   OR MAX(kc.content LIKE '%版本演进与差异对比%')=0
                   OR MAX(kc.content LIKE '%零基础导读%')=0)"""

rows = []
for line in sh(f"""
SELECT p.id, p.name, d.name FROM knowledge_point p
JOIN knowledge_domain d ON d.id=p.domain_id
WHERE d.id BETWEEN {DOM_LO} AND {DOM_HI}{WHERE_EXTRA} ORDER BY d.id, p.id;""").split('\n'):
    if line.strip():
        p = line.split('\t')
        rows.append((int(p[0]), p[1], p[2]))

log(f'模式={MODE} 待处理知识点: {len(rows)} 个，并发 {WORKERS}')
card_map = {}
for line in sh(f"""
SELECT c.knowledge_point_id, c.id FROM knowledge_card c
JOIN (SELECT knowledge_point_id, MAX(version) mv FROM knowledge_card GROUP BY knowledge_point_id) t
  ON t.knowledge_point_id=c.knowledge_point_id AND t.mv=c.version
WHERE c.knowledge_point_id IN (SELECT id FROM knowledge_point WHERE domain_id BETWEEN {DOM_LO} AND {DOM_HI});""").split('\n'):
    if line.strip():
        p = line.split('\t')
        card_map[int(p[0])] = int(p[1])
log(f'已有卡（将原地升级）: {len(card_map)} 张')

# 断点续跑：最新卡正文超过 4500 字且三个关键章节齐全，视为已完成
done = set()
for line in sh(f"""
SELECT DISTINCT c.knowledge_point_id FROM knowledge_card c
JOIN (SELECT knowledge_point_id, MAX(version) mv FROM knowledge_card GROUP BY knowledge_point_id) t
  ON t.knowledge_point_id=c.knowledge_point_id AND t.mv=c.version
WHERE CHAR_LENGTH(c.content) > 4500
  AND c.content LIKE '%它是怎么工作的%'
  AND c.content LIKE '%版本演进与差异对比%'
  AND c.content LIKE '%零基础导读%'
  AND c.knowledge_point_id IN (SELECT id FROM knowledge_point WHERE domain_id BETWEEN {DOM_LO} AND {DOM_HI});""").split('\n'):
        if line.strip():
            done.add(int(line.strip()))
before = len(rows)
rows = [r for r in rows if r[0] not in done]
log(f'已完成强化卡（跳过）: {len(done)} 张，本次待处理: {len(rows)}/{before}')

stats = {'ok': 0, 'fail': 0, 'fail_ids': [], 'chars': 0}

def build(item):
    pid, pname, dname = item
    for attempt in range(1, 4):
        try:
            sysmsg = {'role': 'system', 'content': '你是极擅长教学的资深工程师，善于把复杂技术讲给零基础小白听。'}
            with ThreadPoolExecutor(max_workers=2) as inner:
                f1 = inner.submit(chat, [sysmsg,
                                         {'role': 'user', 'content': PART1_PROMPT.format(domain=dname, name=pname)}])
                f2 = inner.submit(chat, [sysmsg,
                                         {'role': 'user', 'content': PART2_PROMPT.format(domain=dname, name=pname)}])
                p1, p2 = f1.result(), f2.result()
            if not p1 or not p2 or len(p1) + len(p2) < 3500:
                raise RuntimeError(f'内容过短 {len(p1 or "")}+{len(p2 or "")}')
            content = p1.strip() + '\n\n' + p2.strip()

            payload = {'knowledgePointId': pid, 'title': pname, 'content': content}
            if pid in card_map:
                r = requests.put(f'{APP_BASE}/api/knowledge/cards/{card_map[pid]}', json=payload, timeout=300)
            else:
                r = requests.post(f'{APP_BASE}/api/knowledge/cards', json=payload, timeout=300)
            data = r.json()
            if data.get('code') == 0:
                chunks = data.get('data', {}).get('indexedChunks')
                log(f'  OK point={pid} [{dname}] {pname} 字数={len(content)} 切片={chunks}')
                return ('ok', pid, len(content))
            raise RuntimeError(f'后端 {json.dumps(data, ensure_ascii=False)[:150]}')
        except Exception as e:
            log(f'  RETRY({attempt}) point={pid} {pname}: {e}')
            time.sleep(3 * attempt)
    log(f'  FAIL point={pid} {pname}')
    return ('fail', pid, 0)

t0 = time.time()
with ThreadPoolExecutor(max_workers=WORKERS) as ex:
    futs = [ex.submit(build, it) for it in rows]
    for i, f in enumerate(as_completed(futs), 1):
        status, pid, chars = f.result()
        if status == 'ok':
            stats['ok'] += 1
            stats['chars'] += chars
        else:
            stats['fail'] += 1
            stats['fail_ids'].append(pid)
        if i % 10 == 0:
            avg = int(stats['chars'] / max(1, stats['ok']))
            log(f'进度: {i}/{len(rows)} 成功={stats["ok"]} 失败={stats["fail"]} '
                f'平均字数={avg} 耗时={int(time.time()-t0)}s')

log('=' * 60)
log(f'完成：成功={stats["ok"]} 失败={stats["fail"]} 平均字数={int(stats["chars"]/max(1,stats["ok"]))} '
    f'耗时={int(time.time()-t0)}s')
if stats['fail_ids']:
    log(f'失败知识点: {stats["fail_ids"]}')
