#!/usr/bin/env node
// The page's replay picker (web/shell.mjs, notes/30): a replay of another game version is
// refused before anything loads and the pickers stay usable; a damaged one is reported
// from the host's REPLAY_ERROR; a sound one plays, with its progress in the status line.
// --complete checks the final frame. For a desktop trace comparison use run_web_oracle.mjs --play.
import {mkdirSync, readFileSync, writeFileSync} from 'node:fs';
import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';
import {parseArgs} from 'node:util';

const {values: options} = parseArgs({options: {
  complete: {type: 'boolean', default: false},
  url: {type: 'string', default: 'http://127.0.0.1:8176/'}, game: {type: 'string'}, replay: {type: 'string'},
  playwright: {type: 'string'}, browser: {type: 'string'}, work: {type: 'string', default: 'work/web-replay-tests'},
}});
for (const key of ['game', 'replay']) if (!options[key]) throw Error(`--${key} is required`);
const site = new URL(options.url);
if (site.protocol !== 'http:' || !['127.0.0.1', 'localhost'].includes(site.hostname)) throw Error('--url must point to a local HTTP server');
const work = resolve(options.work);
mkdirSync(work, {recursive: true});

// Copies of the replay: one naming another data.cga, one with a changed key byte (its
// checksum no longer matches; the GAME chunk is untouched, so it passes the page's check).
const original = readFileSync(options.replay);
const chunk = tag => {
  for (let at = 12; at + 8 <= original.length; at += 8 + original.readUInt32LE(at + 4)) {
    if (original.subarray(at, at + 4).toString('latin1') === tag) return at;
  }
  throw Error(`replay has no ${tag} chunk`);
};
const frames = original.readUInt32LE(chunk('INFO') + 16);
const game = chunk('GAME');
let cga = -1;
for (let i = 0, p = game + 12; i < original.readUInt32LE(game + 8); i++) {
  const length = original.readUInt16LE(p), name = original.subarray(p + 2, p + 2 + length).toString();
  p += 2 + length;
  if (name === 'data.cga') cga = p + 8;
  p += 40;
}
if (cga < 0) throw Error('replay does not name data.cga');
const wrong = Buffer.from(original);
wrong[cga] ^= 0xff;
const damaged = Buffer.from(original);
damaged[chunk('KEYS') + 12] ^= 1;
writeFileSync(resolve(work, 'wrong-version.th175r'), wrong);
writeFileSync(resolve(work, 'damaged.th175r'), damaged);

const {chromium} = await import(options.playwright ? pathToFileURL(resolve(options.playwright)).href : 'playwright');
const browser = await chromium.launch({headless: true, executablePath: options.browser,
  args: ['--autoplay-policy=no-user-gesture-required', '--enable-webgl', '--enable-gpu']});
const results = {};
const status = page => page.locator('#status').textContent();
async function open(replay) {
  const context = await browser.newContext();
  await context.route('**/*', route => new URL(route.request().url()).origin === site.origin ? route.continue() : route.abort());
  const page = await context.newPage();
  await page.goto(site.href);
  const suffixes = (await page.locator('#replay').getAttribute('accept') ?? '').split(',').map(x => x.trim());
  if (!suffixes.includes('.rpy') || !suffixes.includes('.th175r')) throw Error('Missing replay picker format');
  await page.locator('#packages').setInputFiles(['game.exe', 'data.cga', 'data.cgb'].map(name => resolve(options.game, name)));
  await page.locator('#replay').setInputFiles(replay);
  return {context, page, label: await page.locator('#start').textContent()};
}
try {
  {
    const {context, page, label} = await open(resolve(work, 'wrong-version.th175r'));
    await page.locator('#start').click();
    await page.waitForFunction(() => /^启动失败/.test(document.querySelector('#status').textContent), undefined, {timeout: 120000});
    results.wrongVersion = {label, status: await status(page), started: await page.evaluate(() => !!window.th175Module),
      pickersUsable: await page.locator('#start').isEnabled() && await page.locator('#replay').isEnabled() && await page.locator('#packages').isEnabled()};
    if (label !== '播放录像' || !results.wrongVersion.status.includes('data.cga 不是录像用的版本') || results.wrongVersion.started || !results.wrongVersion.pickersUsable) {
      throw Error('wrong-version replay: ' + JSON.stringify(results.wrongVersion));
    }
    await context.close();
  }
  {
    const {context, page} = await open(resolve(work, 'damaged.th175r'));
    await page.locator('#start').click();
    await page.waitForFunction(() => /^启动失败/.test(document.querySelector('#status').textContent), undefined, {timeout: 240000});
    await page.waitForTimeout(1000);   // the status line must not be overwritten afterwards
    results.damaged = {status: await status(page)};
    if (results.damaged.status !== '启动失败：录像无法播放：checksum mismatch (damaged file)') throw Error('damaged replay: ' + JSON.stringify(results.damaged));
    await context.close();
  }
  {
    const {context, page} = await open(resolve(options.replay));
    await page.locator('#start').click();
    // Completion checks playback length, not the native recorder's SYNC hashes.
    await page.waitForFunction(complete => {
      const state = window.th175Module?.th175Status;
      return (!complete && state?.frames >= 600) || state?.phase === 'stopped' ||
        state?.phase === 'failed' || /^(启动失败|运行停止)/.test(document.querySelector('#status').textContent);
    }, options.complete, {timeout: 240000 + (options.complete ? Math.ceil(frames * 1000 / 20) : 0)});
    await page.waitForFunction(() => window.th175Module?.th175Status?.phase !== 'stopped' ||
      /^录像播放完毕/.test(document.querySelector('#status').textContent), undefined, {timeout: 5000});
    results.plays = {status: await status(page), state: await page.evaluate(() => window.th175Module?.th175Status ?? null)};
    const {state, status: label} = results.plays;
    if (await page.locator('#touch-pad, #show-pad').evaluateAll(els=>els.some(el=>!el.hidden))) throw Error('Live controls visible in replay mode');
    const finished = state?.phase === 'stopped' && state.frames === frames && label === `录像播放完毕（${frames} 帧）`;
    const running = state?.phase === 'running' && state.frames >= 600 && /^正在播放录像 \d+ \/ \d+ 帧$/.test(label);
    if (!finished && (options.complete || !running)) throw Error('replay did not play: ' + JSON.stringify(results.plays));
    await page.locator('canvas').screenshot({path: resolve(work, 'playing.png')});
    await page.screenshot({path: resolve(work, 'playing-page.png')});
    await context.close();
  }
  writeFileSync(resolve(work, 'result.json'), JSON.stringify({success: true, ...results}, null, 1) + '\n');
  console.log(`WEB_REPLAY wrong_version=refused damaged=reported plays=${results.plays.state.frames}_frames`);
} finally {
  await browser.close();
}
