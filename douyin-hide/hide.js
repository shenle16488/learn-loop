/**
 * 抖音作品批量设为「仅自己可见」
 *
 * 用法：
 *   node hide.js --dry                                 只统计，不改动
 *   node hide.js                                       正式执行，处理发布时间 <= boundary 的公开作品
 *   node hide.js --boundary "2026年10月18日 09:15"      指定处理边界（默认值见下）
 *   node hide.js --limit 5                             只处理 N 条（调试用）
 *
 * 特点：
 *   - 用「发布时间 + 标题」做唯一标识，不依赖列表序号
 *   - 自动滚动内部容器触发懒加载，定期重载页面避免 DOM 过大
 *   - 进度写入 progress.json，中断后重跑自动跳过已处理项
 */

const { chromium } = require('playwright-core');
const fs = require('fs');
const path = require('path');

const PROFILE_DIR = path.join(__dirname, '.profile');
const PROGRESS_FILE = path.join(__dirname, 'progress.json');
const LOG_FILE = path.join(__dirname, 'run.log');
const SHOT_DIR = path.join(__dirname, 'shots');
const STATE_FILE = path.join(__dirname, 'state.json');

const MANAGE_URL = 'https://creator.douyin.com/creator-micro/content/manage';
const MIN_DELAY = 8000;
const MAX_DELAY = 10000;
const RELOAD_EVERY = 120;

const args = process.argv.slice(2);
const DRY = args.includes('--dry');
const LIMIT = (() => {
  const i = args.indexOf('--limit');
  return i >= 0 ? Number(args[i + 1]) : Infinity;
})();
const BOUNDARY = (() => {
  const i = args.indexOf('--boundary');
  return i >= 0 ? args[i + 1] : '2026年10月18日 09:15';
})();

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const randDelay = () => MIN_DELAY + Math.floor(Math.random() * (MAX_DELAY - MIN_DELAY));

function logLine(obj) {
  const line = JSON.stringify({ t: new Date().toISOString(), ...obj });
  fs.appendFileSync(LOG_FILE, line + '\n', 'utf8');
  console.log(obj.msg || `${obj.dt || ''} ${obj.result || ''} ${obj.title || ''}`.trim());
}

function loadProgress() {
  try {
    const p = JSON.parse(fs.readFileSync(PROGRESS_FILE, 'utf8'));
    return { done: new Set(p.done || []), stat: p.stat || { hidden: 0, failed: 0, skipped: 0 } };
  } catch {
    return { done: new Set(), stat: { hidden: 0, failed: 0, skipped: 0 } };
  }
}

function saveProgress(done, stat) {
  fs.writeFileSync(
    PROGRESS_FILE,
    JSON.stringify({ done: [...done], stat, boundary: BOUNDARY, updatedAt: new Date().toISOString() }),
    'utf8'
  );
}

async function shot(page, name) {
  try {
    fs.mkdirSync(SHOT_DIR, { recursive: true });
    await page.screenshot({ path: path.join(SHOT_DIR, `${name}.png`) });
  } catch {}
}

/** 读取当前渲染的所有作品卡片 */
async function readCards(page) {
  return page.evaluate(() => {
    const norm = (txt) => {
      const m = txt.match(/(\d{4})年(\d{1,2})月(\d{1,2})日\s*(\d{1,2}):(\d{2})/);
      if (!m) return '';
      const p = (n) => String(n).padStart(2, '0');
      return `${m[1]}年${p(+m[2])}月${p(+m[3])}日 ${p(+m[4])}:${m[5]}`;
    };
    return [...document.querySelectorAll('article')].map((a, i) => {
      const txt = a.innerText || '';
      const titleEl = a.querySelector('[class*="creator-work-card__title"]');
      const isPrivate = [...a.querySelectorAll('*')].some(
        (e) => e.children.length === 0 && (e.innerText || '').trim() === '私密'
      );
      return {
        i,
        dt: norm(txt),
        title: (titleEl ? titleEl.innerText : '').replace(/\s+/g, ' ').trim().slice(0, 50),
        isPrivate,
        hasPerm: txt.includes('设置权限'),
        limited: txt.includes('不适宜公开'),
      };
    });
  });
}

/** 向下滚动内部列表容器 */
async function scrollList(page, px = 900) {
  return page.evaluate((step) => {
    const a = document.querySelector('article');
    if (!a) return { ok: false };
    let el = a.parentElement;
    while (el && el !== document.documentElement) {
      const st = getComputedStyle(el);
      if (el.scrollHeight > el.clientHeight + 40 && /auto|scroll/.test(st.overflowY)) {
        el.scrollTop += step;
        return { ok: true, top: Math.round(el.scrollTop), sh: el.scrollHeight, ch: el.clientHeight };
      }
      el = el.parentElement;
    }
    window.scrollBy(0, step);
    return { ok: false, top: Math.round(window.scrollY), sh: document.documentElement.scrollHeight, ch: window.innerHeight };
  }, px);
}

async function saveState(ctx, page) {
  try {
    const cookies = await ctx.cookies();
    const ls = await page.evaluate(() => {
      const o = {};
      for (let i = 0; i < localStorage.length; i++) {
        const k = localStorage.key(i);
        o[k] = localStorage.getItem(k);
      }
      return o;
    });
    fs.writeFileSync(STATE_FILE, JSON.stringify({ cookies, ls }), 'utf8');
  } catch {}
}

async function restoreState(ctx, page) {
  try {
    if (!fs.existsSync(STATE_FILE)) return;
    const { cookies, ls } = JSON.parse(fs.readFileSync(STATE_FILE, 'utf8'));
    if (cookies && cookies.length) await ctx.addCookies(cookies);
    if (ls && Object.keys(ls).length) {
      await page.addInitScript((obj) => {
        try {
          for (const k of Object.keys(obj)) localStorage.setItem(k, obj[k]);
        } catch {}
      }, ls);
    }
  } catch {}
}

async function openManage(page, ctx) {
  const ready = () =>
    /作品\s*\(\s*\d+\s*\)/.test(document.body.innerText) ||
    document.body.innerText.includes('设置权限');

  await restoreState(ctx, page);
  await page.goto(MANAGE_URL, { waitUntil: 'domcontentloaded' });

  // 先给页面 20 秒渲染机会，避免刚打开还没渲染就误判成未登录
  await page.waitForFunction(ready, null, { timeout: 20000 }).catch(() => {});

  if (!(await page.evaluate(ready))) {
    console.log('需要登录：请在弹出的 Chrome 窗口里扫码登录（最长等 6 分钟）…');
    await shot(page, 'need-login');
    await page.waitForFunction(
      () => document.body.innerText.includes('内容管理') || /作品\s*\(\s*\d+\s*\)/.test(document.body.innerText),
      null,
      { timeout: 360000 }
    );
    await page.goto(MANAGE_URL, { waitUntil: 'domcontentloaded' });
  }
  await page.waitForFunction(() => /作品\s*\(\s*\d+\s*\)/.test(document.body.innerText), null, { timeout: 60000 });
  await page.waitForFunction(() => document.querySelectorAll('article').length > 0, null, { timeout: 60000 });
  await sleep(1200);
  await saveState(ctx, page);
}

/** 处理一条作品 */
async function hideOne(page, cand) {
  const art = page.locator('article').nth(cand.i);
  await art.scrollIntoViewIfNeeded({ timeout: 8000 }).catch(() => {});
  await art.hover({ timeout: 8000 }).catch(() => {});
  await art.locator('div').filter({ hasText: /^设置权限$/ }).first().click({ timeout: 15000 });
  await page.waitForSelector('.semi-modal-content', { state: 'visible', timeout: 15000 });
  await sleep(400);

  const ins = await page.evaluate(() =>
    [...document.querySelectorAll('.semi-modal-content input')]
      .slice(0, 3)
      .map((i) => ({ label: (i.closest('label')?.innerText || '').trim(), checked: i.checked }))
  );
  if (ins.find((x) => x.label === '仅自己可见')?.checked) {
    await page.locator('.semi-modal-content button', { hasText: '取消' }).first().click();
    await page.waitForSelector('.semi-modal-content', { state: 'hidden', timeout: 10000 }).catch(() => {});
    return 'already-private';
  }

  await page.locator('.semi-modal-content label', { hasText: '仅自己可见' }).first().click({ timeout: 10000 });
  await sleep(250);
  await page.locator('.semi-modal-content button', { hasText: '保存' }).first().click({ timeout: 10000 });

  const toast = page.locator('.semi-toast-content').first();
  let result = 'failed';
  try {
    await toast.waitFor({ state: 'visible', timeout: 8000 });
    const t = (await toast.innerText()).trim();
    if (/成功/.test(t)) result = 'hidden';
  } catch {}
  await page.waitForSelector('.semi-modal-content', { state: 'hidden', timeout: 10000 }).catch(() => {});

  // 兜底：用卡片上的「私密」标记再确认一次
  if (result !== 'hidden') {
    for (let k = 0; k < 4; k++) {
      const again = await page.evaluate((idx) => {
        const a = document.querySelectorAll('article')[idx];
        if (!a) return true;
        return [...a.querySelectorAll('*')].some((e) => e.children.length === 0 && (e.innerText || '').trim() === '私密');
      }, cand.i);
      if (again) {
        result = 'hidden';
        break;
      }
      await sleep(800);
    }
  }
  return result;
}

async function main() {
  const ctx = await chromium.launchPersistentContext(PROFILE_DIR, {
    channel: 'chrome',
    headless: false,
    viewport: { width: 1440, height: 900 },
    args: ['--disable-blink-features=AutomationControlled', '--start-maximized'],
  });
  const page = ctx.pages()[0] || (await ctx.newPage());
  page.setDefaultTimeout(20000);
  page.on('dialog', (d) => d.accept().catch(() => {}));

  let closing = false;
  const gracefulClose = async (msg) => {
    if (closing) return;
    closing = true;
    logLine({ msg });
    try {
      await saveState(ctx, page);
    } catch {}
    try {
      await ctx.close();
    } catch {}
  };
  process.on('SIGINT', async () => {
    await gracefulClose('收到中断信号，保存状态并关闭浏览器…');
    process.exit(0);
  });
  process.on('SIGTERM', async () => {
    await gracefulClose('收到终止信号，保存状态并关闭浏览器…');
    process.exit(0);
  });

  await openManage(page, ctx);
  logLine({ msg: `已进入作品管理页，处理边界：${BOUNDARY}` });

  const { done, stat } = loadProgress();
  if (done.size && !DRY) logLine({ msg: `断点续跑，历史已完成 ${done.size} 条` });

  let processed = 0;
  let sinceReload = 0;
  let stall = 0;

  while (true) {
    const cards = await readCards(page);
    const inRange = cards.filter((c) => !c.isPrivate && c.dt && c.dt <= BOUNDARY);
    const cand = inRange.find((c) => c.hasPerm && !done.has(c.dt + '|' + c.title));

    // 处理不了的作品（不适宜公开 / 无设置权限按钮）直接记为跳过，避免反复尝试
    if (!cand && inRange.length) {
      for (const c of inRange) {
        if (!c.hasPerm && !done.has(c.dt + '|' + c.title)) {
          done.add(c.dt + '|' + c.title);
          stat.skipped += 1;
          logLine({ dt: c.dt, title: c.title, result: c.limited ? 'skip-limited' : 'skip-no-permission' });
          saveProgress(done, stat);
        }
      }
    }

    if (!cand) {
      const s = await scrollList(page, 900);
      await sleep(1200);
      const grew = (await readCards(page)).length > cards.length;
      const atBottom = s.ok ? s.top + s.ch >= s.sh - 10 : false;
      if (atBottom && !grew) {
        stall += 1;
        if (stall >= 8) {
          logLine({ msg: '已到列表底部且无更多内容，任务结束' });
          break;
        }
        await sleep(1500);
      } else {
        stall = 0;
      }
      continue;
    }
    stall = 0;

    const key = cand.dt + '|' + cand.title;

    if (DRY) {
      logLine({ dt: cand.dt, result: 'would-hide', title: cand.title });
      done.add(key);
      processed += 1;
      if (processed >= LIMIT) break;
      continue;
    }

    let result = 'failed';
    try {
      result = await hideOne(page, cand);
    } catch (e) {
      await shot(page, `err-${processed}`);
      logLine({ dt: cand.dt, title: cand.title, result: 'error', err: String(e.message || e).slice(0, 160) });
    }

    // 失败就地重试一次（多数是瞬时超时）
    if (result === 'failed') {
      await sleep(2500);
      const still = await readCards(page);
      const again = still.find((c) => c.dt === cand.dt && c.title === cand.title);
      if (again && !again.isPrivate) {
        try {
          const r2 = await hideOne(page, again);
          if (r2 === 'hidden' || r2 === 'already-private') result = r2;
        } catch (e) {
          logLine({ dt: cand.dt, title: cand.title, result: 'retry-error', err: String(e.message || e).slice(0, 160) });
        }
      } else if (again && again.isPrivate) {
        result = 'hidden';
      }
    }

    done.add(key);
    if (result === 'hidden') stat.hidden += 1;
    else if (result === 'already-private') stat.skipped += 1;
    else stat.failed += 1;
    processed += 1;
    sinceReload += 1;

    logLine({ dt: cand.dt, title: cand.title, result });
    saveProgress(done, stat);

    if (processed >= LIMIT) {
      logLine({ msg: `达到本次上限 ${LIMIT}，停止` });
      break;
    }

    if (result === 'hidden') await sleep(randDelay());
    else await sleep(1200);

    if (sinceReload >= RELOAD_EVERY) {
      logLine({ msg: `重载页面继续（本段已处理 ${sinceReload} 条）` });
      await openManage(page, ctx);
      sinceReload = 0;
    }
  }

  logLine({
    msg: `本次结束：新隐藏 ${stat.hidden}，跳过已私密 ${stat.skipped}，失败 ${stat.failed}，本次处理 ${processed}`,
  });
  await ctx.close();
}

main().catch(async (e) => {
  console.error('运行出错：', e);
  logLine({ msg: 'ERROR', err: String(e && e.message ? e.message : e) });
  process.exit(1);
});
