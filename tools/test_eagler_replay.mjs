#!/usr/bin/env node
// The launcher's replay workspace (web/eagler-shell.mjs, notes/25 "touhouonline 启动器里播放"),
// driven the way eagler-touhou drives it: protocol eagler-touhou/1 from a parent page, and the
// playback commands of common/browser/local-replay.mjs. Checks that seeking (forward, and
// backward through a restart) lands on the same game state as playing straight through, that
// a paused replay stays put, that 1x runs at 60 frames a second, and that the instances a
// restart drops are freed. State = the host's th175Status (frames, vm state, attempts,
// completed loads, live canvases, resources, scene).
//
// The served build needs local-replay.mjs next to th175.html (tools/build-eagler.mjs copies
// it in the launcher; for a tools/build_web_probe.py build copy it from the launcher's
// common/browser/).
import {readFileSync} from 'node:fs';
import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';
import {parseArgs} from 'node:util';

const {values: o} = parseArgs({options: {
  url: {type: 'string', default: 'http://127.0.0.1:8176/'}, game: {type: 'string'},
  replay: {type: 'string', multiple: true}, playwright: {type: 'string'}, browser: {type: 'string'},
  mid: {type: 'string', default: '3000'}, restarts: {type: 'string', default: '4'}, shots: {type: 'string'},
}});
for (const key of ['game', 'replay', 'playwright']) if (!o[key]) throw Error(`--${key} is required`);
const site = new URL(o.url);
if (site.protocol !== 'http:' || !['127.0.0.1', 'localhost'].includes(site.hostname)) throw Error('--url must point to a local HTTP server');
const harness = `<!doctype html><meta charset="utf-8"><input id="files" type="file" multiple>
<iframe id="runtime" style="width:1280px;height:720px;border:0" allow="autoplay"></iframe>
<script>
const protocol='eagler-touhou/1',game='th175',epoch=7,frame=document.querySelector('#runtime');
window.events=[];window.responses=new Map();window.playback=null;let serial=0;
addEventListener('message',e=>{if(e.source!==frame.contentWindow)return;const m=e.data;
  if(m.request)responses.get(m.request)?.(m);else{if(m.playback!==undefined)window.playback=m.playback;events.push({event:m.event,time:performance.now(),error:m.error});}});
window.send=(command,fields={})=>new Promise(done=>{const request='r'+(++serial);responses.set(request,done);
  frame.contentWindow.postMessage({protocol,game,epoch,command,request,...fields},location.origin);});
window.offer=()=>Array.from(document.querySelector('#files').files,f=>({path:'/'+f.name.toLowerCase(),url:URL.createObjectURL(f),bytes:f.size}));
frame.src='./th175.html?runtimeEpoch='+epoch;
</script>`;

const {chromium} = await import(pathToFileURL(resolve(o.playwright)).href);
const browser = await chromium.launch({headless: true, executablePath: o.browser,
  args: ['--autoplay-policy=no-user-gesture-required', '--enable-webgl', '--enable-gpu', '--ignore-gpu-blocklist', '--js-flags=--expose-gc']});
const ok = (cond, what) => { if (!cond) throw Error('FAILED: ' + what); console.log('ok  ' + what); };
try {
  const context = await browser.newContext({viewport: {width: 1300, height: 760}});
  await context.route('**/*', route => {
    const url = new URL(route.request().url());
    if (url.origin !== site.origin) return route.abort();
    if (url.pathname === '/harness.html') return route.fulfill({contentType: 'text/html', body: harness});
    return route.continue();
  });
  const page = await context.newPage();
  const log = [];
  page.on('console', m => { log.push(m.text()); if (/error|fail|REPLAY|WEB_FRAME/i.test(m.text())) console.log('  console: ' + m.text().slice(0, 300)); });
  page.on('pageerror', e => console.log('  pageerror: ' + e.message));
  await page.goto(new URL('/harness.html', site).href);
  const waitEvent = (name, timeout = 120000) => page.waitForFunction(n => window.events.some(e => e.event === n), name, {timeout});
  const send = async (command, fields = {}) => {
    const r = await page.evaluate(([c, f]) => window.send(c, f), [command, fields]);
    if (!r.ok) throw Error(command + ' ' + JSON.stringify(fields).slice(0, 80) + ': ' + r.error);
    return r;
  };
  const playback = () => page.evaluate(() => window.playback);
  const status = () => page.evaluate(() => {
    const m = document.querySelector('#runtime').contentWindow.th175ReplayModule; if (!m) return null;
    const s = m.th175Status; return {frames: s.frames, vmstate: s.vmstate, attempts: s.attempts, completed: s.completed, canvases: s.canvases, resources: s.resources, scene: s.scene};
  });
  const until = async (test, what, timeout = 600000) => {
    const start = Date.now();
    for (;;) { const p = await playback(); if (p && test(p)) return p; if (Date.now() - start > timeout) throw Error('timeout: ' + what + ' ' + JSON.stringify(p)); await page.waitForTimeout(100); }
  };
  await waitEvent('ready');
  await page.setInputFiles('#files', ['game.exe', 'data.cga', 'data.cgb'].map(n => resolve(o.game, n)));
  const names = [];
  for (const file of o.replay) {
    const name = 'replay/' + file.split('/').pop().replace(/\.th175r$/, '.rpy');
    await send('write', {path: name, bytes: Array.from(readFileSync(file))});
    names.push(name);
  }
  await send('write', {path: 'replay/broken.rpy', bytes: [1, 2, 3]}).then(() => ok(false, 'junk replay refused'), e => ok(/不是/.test(e.message), 'junk replay refused: ' + e.message));
  const resources = await page.evaluate(() => window.offer());
  await send('configure', {music: 'ogg', options: {replayViewer: true}, resources});
  let t = Date.now();
  await send('launch');
  await waitEvent('first-frame');
  console.log(`launch (package import) ${Date.now() - t} ms`);
  const list = (await send('list')).files.map(f => f.path);
  ok(names.every(n => list.includes(n)), 'list has the replays: ' + list.join(', '));

  for (const name of names) {
    console.log('== ' + name);
    const d = (await send('playback', {action: 'inspect', path: name})).description;
    console.log('  description ' + JSON.stringify(d));
    const total = d.stages[0].frames, mid = Math.min(Number(o.mid), total - 1), early = Math.floor(mid / 3);
    t = Date.now();
    await send('playback', {action: 'open', path: name, stage: 1});
    let p = await until(p => p.frame >= 60 && !p.seeking, 'first second');
    console.log(`  open + first 60 frames ${Date.now() - t} ms; total ${p.total}, paused ${p.paused}, rate ${p.rate}`);
    ok(p.total === total, 'total frames = INFO frames');
    // Forward seek from where it plays (paused first: a paused seek stops at its target).
    await send('playback', {action: 'pause'});
    t = Date.now();
    await send('playback', {action: 'seek', value: mid});
    p = await until(p => !p.seeking && p.frame >= mid, 'seek forward');
    const seekMs = Date.now() - t;
    ok(p.frame === mid, 'paused seek stops at its frame');
    const a = await status();
    console.log(`  seek ${'→'} ${mid}: ${seekMs} ms (${(seekMs / mid).toFixed(2)} ms/frame), frame ${p.frame}: ${JSON.stringify(a)}`);
    // Backward: restarts the replay, runs ahead to `early`, then forward again to `mid`.
    t = Date.now();
    await send('playback', {action: 'seek', value: early});
    p = await until(p => !p.seeking && p.frame >= early, 'seek back');
    console.log(`  seek back to ${early}: ${Date.now() - t} ms, frame ${p.frame}`);
    await send('playback', {action: 'seek', value: mid});
    p = await until(p => !p.seeking && p.frame >= mid, 'seek forward again');
    const b = await status();
    ok(JSON.stringify(a) === JSON.stringify(b), `same state at ${mid} after restart + two seeks`);
    // Paused stays put.
    const before = (await playback()).frame; await page.waitForTimeout(700);
    ok((await playback()).frame === before, 'paused replay does not advance');
    // Play drawn at full speed to the end, and compare with seeking straight to the end.
    await send('playback', {action: 'rate', value: 0});
    await send('playback', {action: 'play'});
    t = Date.now();
    p = await until(p => p.ended, 'play to the end');
    const endA = await status();
    console.log(`  full speed ${mid}→${p.frame} drawn: ${Date.now() - t} ms; end ${JSON.stringify(endA)}`);
    ok(p.frame === total, 'ended at the last frame');
    await send('playback', {action: 'seek', value: total});   // ended: restarts, then runs ahead undrawn
    p = await until(p => p.ended && !p.seeking, 'seek to the end');
    const endB = await status();
    ok(JSON.stringify(endA) === JSON.stringify(endB), 'drawn run and seek reach the same end state');
    // Normal speed shows frames (rate 1 resumes after a restart).
    await send('playback', {action: 'seek', value: early});
    await until(p => !p.seeking && p.frame >= early, 'seek to early');
    await send('playback', {action: 'rate', value: 1}); await send('playback', {action: 'play'});
    const f0 = (await playback()).frame; await page.waitForTimeout(2000); const f1 = (await playback()).frame;
    console.log(`  1x for 2 s: ${f1 - f0} frames`);
    ok(f1 - f0 > 90 && f1 - f0 < 150, '1x plays about 60 frames a second');
    if (o.shots) await page.screenshot({path: resolve(o.shots, name.split('/').pop() + '.png')});
  }
  // Each backward seek replaces the instance; the dropped ones (each a whole Wasm memory) must be freed.
  await page.evaluate(() => {window.dropped = 0; window.freed = 0; window.registry = new FinalizationRegistry(() => ++window.freed);});
  const restarts = Number(o.restarts);
  await send('playback', {action: 'pause'});
  for (let i = 0; i < restarts; ++i) {
    await page.evaluate(() => {window.registry.register(document.querySelector('#runtime').contentWindow.th175ReplayModule, 0); ++window.dropped;});
    await send('playback', {action: 'seek', value: 300});
    await until(p => !p.seeking && p.frame === 300, 'restart ' + i);
    await send('playback', {action: 'seek', value: 600});
    await until(p => !p.seeking && p.frame === 600, 'forward ' + i);
  }
  for (let i = 0; i < 4 && await page.evaluate(() => window.freed < window.dropped); ++i) {
    await page.evaluate(() => {window.gc(); document.querySelector('#runtime').contentWindow.gc();});
    await page.waitForTimeout(1000);
  }
  const freed = await page.evaluate(() => window.freed);
  ok(freed === restarts, `instances dropped by ${restarts} restarts are freed (${freed})`);
  await send('exit');
  console.log('ALL OK');
} finally { await browser.close(); }
