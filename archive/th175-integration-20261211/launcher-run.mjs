// Drives the real eagler-touhou launcher (dev server) with th175: install from the player's
// original files, launch, reach the title, forward keys, exit. Read-only use of the game files.
import {mkdirSync, writeFileSync} from 'node:fs';
import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';

const [playwright, browserPath, url, gameDir, out] = process.argv.slice(2);
mkdirSync(out, {recursive: true});
const {chromium} = await import(pathToFileURL(resolve(playwright)).href);
const browser = await chromium.launch({headless: true, executablePath: browserPath,
  args: ['--autoplay-policy=no-user-gesture-required', '--enable-webgl', '--enable-gpu']});
const log = [];
const note = (...a) => { const line = a.join(' '); log.push(line); console.log(line); };
const t0 = Date.now(), at = () => ((Date.now() - t0) / 1000).toFixed(1) + 's';
try {
  const context = await browser.newContext({viewport: {width: Number(process.env.VW || 1440), height: Number(process.env.VH || 900)}});
  // Runtime events as the launcher receives them.
  await context.addInitScript(() => {
    if (window !== window.top) {
      addEventListener('message', e => { const m = e.data;
        if (m && m.protocol === 'eagler-touhou/1' && m.command) try { window.top.__commands.push(m.command + (m.request ? '#' + m.request : '')); } catch {} });
      return;
    }
    window.__commands = [];
    window.__runtimeEvents = [];
    addEventListener('message', e => { const m = e.data;
      if (m && m.protocol === 'eagler-touhou/1' && (m.event || m.request)) window.__runtimeEvents.push({event: m.event, t: performance.now(), ...m}); });
  });
  const page = await context.newPage();
  const errors = [];
  page.on('pageerror', e => errors.push('pageerror: ' + e.message));
  page.on('console', m => { if (m.type() === 'error') errors.push('console: ' + m.text()); });
  await page.goto(url + '?game=th175', {waitUntil: 'networkidle'});
  const notice = page.getByRole('button', {name: '知道了'});
  if (await notice.isVisible().catch(() => false)) await notice.click();
  try { await page.getByRole('button', {name: '安装游戏'}).click({timeout: 30000}); }
  catch (error) { await page.screenshot({path: out + '/0-stuck.png'}); note('page text', (await page.locator('body').innerText()).replace(/\s+/g, ' ').slice(0, 600)); throw error; }
  await page.screenshot({path: out + '/1-install.png'});
  const [chooser] = await Promise.all([page.waitForEvent('filechooser'), page.locator('[data-install-action="import"]').click()]);
  await chooser.setFiles(['data.cga', 'data.cgb', 'game.exe'].map(name => resolve(gameDir, name)));
  note(at(), 'files chosen');
  const dialog = page.getByRole('dialog').filter({hasText: '游戏数据'});
  await dialog.getByText('已准备').first().waitFor({timeout: 300000});
  note(at(), 'import ready:', (await dialog.innerText()).replace(/\s+/g, ' ').slice(0, 120));
  await page.screenshot({path: out + '/2-imported.png'});
  await page.keyboard.press('Escape');
  await dialog.waitFor({state: 'hidden', timeout: 10000});
  // Installed when the detail page offers to play.
  const play = page.getByRole('button', {name: /开始游戏|开始|游玩|启动/}).first();
  try { await play.waitFor({state: 'visible', timeout: 120000}); }
  catch (error) {
    await page.screenshot({path: out + '/2-stuck.png'});
    note('dialog', JSON.stringify(await page.locator('[role=dialog]').allInnerTexts()));
    note('errors', JSON.stringify(errors.slice(0, 10)));
    throw error;
  }
  note(at(), 'installed; play button:', await play.innerText());
  await page.screenshot({path: out + '/2-installed.png'});
  await play.click();
  let runtime;
  for (let i = 0; i < 600 && !runtime; i++) { runtime = page.frames().find(f => f.url().includes('/th175.html')); if (!runtime) await page.waitForTimeout(100); }
  if (!runtime) throw Error('no Runtime frame');
  note(at(), 'runtime frame', new URL(runtime.url()).pathname + new URL(runtime.url()).search.replace(/runtimeEpoch=\d+/, 'runtimeEpoch=…'));
  const status = () => runtime.evaluate(() => window.th175Module?.th175Status ?? null);
  await runtime.waitForFunction(() => (window.th175Module?.th175Status?.frames ?? 0) >= 1, undefined, {timeout: 240000});
  note(at(), 'first frame', JSON.stringify(await status()));
  try { await runtime.waitForFunction(() => window.th175Module.th175Status.frames >= 1800, undefined, {timeout: Number(process.env.TITLE_WAIT || 240000)}); }
  catch (error) {
    await page.screenshot({path: out + '/3-stuck.png'});
    note('status', JSON.stringify(await status()));
    note('hidden', await runtime.evaluate(() => JSON.stringify({hidden: document.hidden, visibility: document.visibilityState, w: innerWidth, h: innerHeight, focus: document.hasFocus()})));
    const box = await (await runtime.frameElement()).boundingBox();
    note('iframe box', JSON.stringify(box), 'style', await (await runtime.frameElement()).evaluate(e => getComputedStyle(e).display + ' ' + getComputedStyle(e).visibility + ' ' + getComputedStyle(e).opacity));
    note('events', JSON.stringify(await page.evaluate(() => window.__runtimeEvents.map(e => e.event + (e.event === 'error' || e.event === 'exit' ? ':' + JSON.stringify(e) : '')))));
    note('page errors', JSON.stringify(errors.slice(0, 10)));
    throw error;
  }
  const title = await status();
  note(at(), 'title', JSON.stringify(title));
  note('canvas', await runtime.evaluate(() => { const c = document.querySelector('#canvas'); return JSON.stringify({attr: [c.width, c.height], css: [c.clientWidth, c.clientHeight], style: c.getAttribute('style'), dpr: devicePixelRatio, fit: getComputedStyle(c).objectFit}); }));
  await page.screenshot({path: out + '/3-title.png'});
  let after = title;
  for (let i = 0; i < 3 && after.scene === title.scene; i++) {
    await page.keyboard.down('KeyZ'); await page.waitForTimeout(120); await page.keyboard.up('KeyZ');
    const before = after.frames;
    await runtime.waitForFunction(b => window.th175Module.th175Status.frames >= b + 120, before, {timeout: 60000});
    after = await status();
  }
  note(at(), 'after Z', JSON.stringify(after));
  await page.screenshot({path: out + '/4-after-keys.png'});
  await page.getByRole('button', {name: '设置', exact: true}).click();
  await page.screenshot({path: out + '/5-settings.png'});
  await page.getByText('退出游戏', {exact: true}).click();
  await page.getByRole('button', {name: '开始游戏'}).waitFor({timeout: 30000});
  note(at(), 'back on the detail page; runtime frame gone:', !page.frames().some(f => f.url().includes('/th175.html')));
  note('commands', JSON.stringify(await page.evaluate(() => window.__commands)));
  note('last responses', JSON.stringify(await page.evaluate(() => window.__runtimeEvents.filter(e => e.request).slice(-4).map(e => ({request: e.request, ok: e.ok, error: e.error})))));
  note('runtime events', JSON.stringify([...new Set(await page.evaluate(() => window.__runtimeEvents.filter(e => e.event).map(e => e.event)))]));
  await page.screenshot({path: out + '/6-after-exit.png'});
  await page.getByRole('button', {name: '文件管理'}).click();
  await page.waitForTimeout(4000);
  await page.getByText('存档和配置文件管理').click();
  await page.waitForTimeout(4000);
  await page.screenshot({path: out + '/7-files.png'});
  note('files dialog', JSON.stringify((await page.locator('[role=dialog]:visible').allInnerTexts()).map(t => t.replace(/\s+/g, ' ').slice(0, 300))));
  const events = await page.evaluate(() => window.__runtimeEvents.filter(e => e.event).map(e => e.event));
  note('events', [...new Set(events)].join(' '));
  const buttons = await page.locator('button:visible').evaluateAll(list => list.map(b => (b.getAttribute('aria-label') || b.innerText || '').trim()).filter(Boolean));
  note('visible buttons', JSON.stringify(buttons.slice(0, 40)));
  writeFileSync(out + '/result.json', JSON.stringify({log, title, after, events, errors}, null, 2));
  if (errors.length) note('errors', JSON.stringify(errors.slice(0, 10)));
} finally { await browser.close(); }
