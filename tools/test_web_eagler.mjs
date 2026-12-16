#!/usr/bin/env node
// The launcher runtime (web/th175.html, web/eagler-shell.mjs) driven as eagler-touhou drives
// it (protocol eagler-touhou/1): a same-origin parent page hands over game.exe, data.cga and
// data.cgb as original-file resources, launches, forwards touch and keyboard input, reads
// and writes saves, and exits. Checks the order ready → configure → launch → first-frame, that
// forwarded keys reach the game (title → story mode), that a wrong-epoch command is ignored
// and a bad save path refused, and that exit saves and reports. Sound goes out through the
// AudioWorklet (web/audio-output.mjs): pagehide and exit hold the music the audio thread plays.
import {mkdirSync, writeFileSync} from 'node:fs';
import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';
import {parseArgs} from 'node:util';

const {values: options} = parseArgs({options: {
  url: {type: 'string', default: 'http://127.0.0.1:8176/'}, game: {type: 'string'},
  playwright: {type: 'string'}, browser: {type: 'string'}, work: {type: 'string', default: 'work/web-eagler-tests'},
}});
if (!options.game) throw Error('--game is required');
const site = new URL(options.url);
if (site.protocol !== 'http:' || !['127.0.0.1', 'localhost'].includes(site.hostname)) throw Error('--url must point to a local HTTP server');
const work = resolve(options.work);
mkdirSync(work, {recursive: true});

// The parent page: what the launcher does, reduced to the protocol.
const harness = `<!doctype html><meta charset="utf-8"><input id="files" type="file" multiple>
<iframe id="runtime" style="width:1280px;height:720px;border:0" allow="autoplay"></iframe>
<script>
const protocol='eagler-touhou/1',game='th175',epoch=7,frame=document.querySelector('#runtime');
window.events=[];window.responses=new Map();let serial=0;
addEventListener('message',e=>{if(e.source!==frame.contentWindow)return;const m=e.data;
  if(m.request)responses.get(m.request)?.(m);else events.push({event:m.event,time:performance.now(),...m});});
window.send=(command,fields={},messageEpoch=epoch)=>new Promise(done=>{const request='r'+(++serial);responses.set(request,done);
  frame.contentWindow.postMessage({protocol,game,epoch:messageEpoch,command,request,...fields},location.origin);
  if(messageEpoch!==epoch)setTimeout(()=>done({ignored:true}),1500);});
window.offer=()=>Array.from(document.querySelector('#files').files,f=>({path:'/'+f.name.toLowerCase(),url:URL.createObjectURL(f),bytes:f.size}));
frame.src='./th175.html?runtimeEpoch='+epoch;
</script>`;

const {chromium} = await import(options.playwright ? pathToFileURL(resolve(options.playwright)).href : 'playwright');
const browser = await chromium.launch({headless: true, executablePath: options.browser,
  args: ['--autoplay-policy=no-user-gesture-required', '--enable-webgl', '--enable-gpu']});
const results = {};
try {
  const context = await browser.newContext();
  await context.route('**/*', route => {
    const url = new URL(route.request().url());
    if (url.origin !== site.origin) return route.abort();
    if (url.pathname === '/eagler-harness.html') return route.fulfill({contentType: 'text/html', body: harness});
    return route.continue();
  });
  const page = await context.newPage();
  const log = [];
  page.on('console', message => log.push(message.text()));
  await page.goto(new URL('/eagler-harness.html', site).href);
  const events = () => page.evaluate(() => window.events.map(e => e.event));
  const waitEvent = (name, timeout = 60000) => page.waitForFunction(name => window.events.some(e => e.event === name), name, {timeout});
  const send = (command, fields = {}, epoch) => page.evaluate(([command, fields, epoch]) => window.send(command, fields, epoch), [command, fields, epoch]);
  await waitEvent('ready');
  results.ready = (await page.evaluate(() => window.events.find(e => e.event === 'ready'))).saveRoot;

  results.wrongEpoch = await send('list', {}, 8);
  results.badPath = await send('read', {path: '../game.exe'});
  await page.locator('#files').setInputFiles(['game.exe', 'data.cga', 'data.cgb'].map(name => resolve(options.game, name)));
  results.configure = await send('configure', {music: 'ogg', options: {touchEnabled:true}, resources: await page.evaluate(() => window.offer())});
  const launchStarted = Date.now();
  results.launch = await send('launch');
  results.launchSeconds = (Date.now() - launchStarted) / 1000;
  await waitEvent('first-frame', 120000);
  results.order = await events();

  // Through the title with the touch equivalent of Z, then the forwarded keyboard.
  const status = () => page.evaluate(() => document.querySelector('#runtime').contentWindow.th175Module.th175Status);
  // The opening plays until about frame 1,800 (as test_web_probe.mjs waits).
  await page.waitForFunction(() => document.querySelector('#runtime').contentWindow.th175Module.th175Status.frames >= 1800, undefined, {timeout: 240000});
  const titleFrames = (await status()).frames;
  // Releasing the host keyboard must not release a key still held by touch.
  await page.evaluate(() => {
    const child = document.querySelector('#runtime').contentWindow;
    window.touchEvents = [];
    for (const event of ['keydown', 'keyup']) child.addEventListener(event, e => touchEvents.push([event, e.code]));
  });
  const neutral = {fireEnabled:false,focusEnabled:false,bombSerial:0,escapeSerial:0,joystickX:0,joystickY:0,touchSensitivity:150};
  await send('keyboard', {code:'ArrowRight',down:true});
  await send('touch-controls', {...neutral,joystickX:32767});
  await send('keyboard-clear');
  await send('touch-cancel');
  await send('direct-touch', {type:'down',id:-7,x:.4,y:.5});
  await send('direct-touch', {type:'move',id:-7,x:.3,y:.5});
  await send('direct-touch', {type:'up',id:-7,x:.3,y:.5});
  await send('touch-controls', {...neutral,joystickX:32767});
  // Move focus to the parent as the launcher does. A synthetic blur leaves
  // document.activeElement on the canvas and prevents a real focus event.
  await page.locator('#files').focus();
  results.touchEvents = await page.evaluate(() => window.touchEvents);
  const expected = ['ArrowRight','ArrowLeft','ArrowRight'].flatMap(code => [['keydown',code],['keyup',code]]);
  if (JSON.stringify(results.touchEvents)!==JSON.stringify(expected)) throw Error('Touch key transitions: '+JSON.stringify(results.touchEvents));
  results.bridge = await page.evaluate(async () => {
    const child = document.querySelector('#runtime').contentWindow;
    const bridge = child.__eaglerDirectInputBridge;
    if (bridge?.schema !== 'eagler-touhou/direct-input/1' || bridge.origin !== location.origin) throw Error('Missing direct input bridge');
    const base = {protocol:'eagler-touhou/1',game:'th175',epoch:7,command:'touch-controls'};
    const at = window.touchEvents.length;
    for (const other of [{epoch:8},{game:'th075'},{request:'r1'},{command:'exit'}]) {
      if (bridge.submit({...base,actionButtons:4,...other}) !== false) throw Error('Invalid bridge submission accepted');
    }
    for(let i=0;i<30;++i)for(const actionButtons of [4,0]){
      if(bridge.submit({...base,controls:{actionButtons}})!==true)throw Error('Input was not consumed');
      await new Promise(done=>setTimeout(done,24));
    }
    const events=window.touchEvents.slice(at);
    if(events.length!==60||events.some(([type,code],i)=>code!=='KeyC'||type!==(i%2?'keyup':'keydown')))throw Error('Missed C edges');
    bridge.submit({...base,actionButtons:4});
    child.dispatchEvent(new child.PageTransitionEvent('pagehide',{persisted:true}));
    const frame=()=>child.th175Module.th175Status.frames;
    const paused=frame();
    await new Promise(done=>setTimeout(done,250));
    if(frame()!==paused||window.touchEvents.at(-1).join()!=='keyup,KeyC')throw Error('pagehide did not release and pause');
    const audio=child.th175Module.th175Audio;if(!audio)throw Error('no AudioWorklet output');
    const heard=()=>[...audio.tracks.values()].map(t=>t.at).join(),held=heard();
    await new Promise(done=>setTimeout(done,150));
    if(heard()!==held)throw Error('pagehide did not hold the music');
    child.dispatchEvent(new child.PageTransitionEvent('pageshow',{persisted:true}));
    return {edges:events.length,paused};
  });
  await page.waitForFunction(f=>document.querySelector('#runtime').contentWindow.th175Module.th175Status.frames > f+2,results.bridge.paused,{timeout:10000});
  // Exercise the real iframe focus transition again before confirming.
  await page.locator('#files').focus();
  for (let i = 0; i < 3 && (await status()).scene === 'title'; i++) {
    const before = (await status()).frames;
    const confirm = down => i === 0 ? send('touch-controls', {...neutral,actionButtons:down?1:0}) :
      send('keyboard', {code: 'KeyZ', down, launcherOwnsFocus: true});
    await confirm(true);
    const pressed = (await status()).frames;
    await page.waitForFunction(pressed => document.querySelector('#runtime').contentWindow.th175Module.th175Status.frames >= pressed + 5, pressed, {timeout: 30000});
    await confirm(false);
    if (!i && !await page.evaluate(() => window.touchEvents.some(([type,code]) => type==='keyup' && code==='KeyZ'))) {
      throw Error('Touch confirm did not reach the runtime');
    }
    await page.waitForFunction(before => document.querySelector('#runtime').contentWindow.th175Module.th175Status.frames >= before + 120, before, {timeout: 60000});
  }
  results.afterKeys = await status();
  results.confirmEvents = await page.evaluate(() => window.touchEvents.filter(([,code]) => code === 'KeyZ'));
  if (results.confirmEvents[0]?.[0] !== 'keydown' || results.confirmEvents[1]?.[0] !== 'keyup') throw Error('Missing confirm events');
  results.titleFrames = titleFrames;
  await page.locator('#runtime').screenshot({path: resolve(work, 'after-keys.png')});

  await waitEvent('frame-health');
  results.health = await page.evaluate(() => ({frame: window.events.find(e => e.event === 'frame-health'), audio: window.events.find(e => e.event === 'audio-health'), info: window.events.find(e => e.event === 'runtime-info')}));
  results.list = await send('list');
  results.writeWhileRunning = await send('write', {path: 'save.dat', bytes: [1, 2, 3]});
  results.exit = await send('exit');
  await waitEvent('exit');
  results.exitEvent = await page.evaluate(() => window.events.find(e => e.event === 'exit'));
  results.exitAudio = await page.evaluate(async () => {
    const audio = document.querySelector('#runtime').contentWindow.th175Module.th175Audio, wait = ms => new Promise(done => setTimeout(done, ms));
    const heard = () => [...audio.tracks.values()].map(t => t.at).join();
    await wait(100); const before = heard(); await wait(200);
    return {tracks: audio.tracks.size, held: heard() === before};
  });
  results.events = await events();
  results.errors = log.filter(line => /WEB_FRAME_ERROR|WEB_SHADER_ERROR|TH175 runtime failure/.test(line));

  const problems = [];
  if (results.ready !== '/savesth175') problems.push('ready.saveRoot');
  if (!results.wrongEpoch.ignored) problems.push('a command of another epoch was answered');
  if (results.badPath.ok !== false) problems.push('a save path outside saves was read');
  if (!results.configure.ok || !results.launch.ok) problems.push('configure/launch failed: ' + JSON.stringify([results.configure, results.launch]));
  const order = ['ready', 'runtime-info', 'first-frame'].map(name => results.order.indexOf(name));
  if (order.some(i => i < 0) || order[0] > order[1] || order[1] > order[2]) problems.push('event order ' + results.order.join(','));
  if (results.afterKeys.scene === 'title' || results.afterKeys.phase !== 'running') problems.push('forwarded keys did not leave the title: ' + JSON.stringify(results.afterKeys));
  if (!results.health.frame || !results.health.audio) problems.push('no health events');
  else if (results.health.audio.backend !== 'worklet') problems.push('audio backend ' + results.health.audio.backend);
  if (!results.exitAudio.held) problems.push('music went on after exit');
  if (results.writeWhileRunning.ok !== false) problems.push('a save was overwritten while running');
  if (!results.exit.ok || results.exitEvent?.status !== 'success') problems.push('exit');
  if (results.errors.length) problems.push('errors: ' + results.errors.join(' | '));
  writeFileSync(resolve(work, 'result.json'), JSON.stringify({success: !problems.length, problems, ...results}, null, 1) + '\n');
  if (problems.length) throw Error(problems.join('; '));
  console.log(`WEB_EAGLER ready→configure→launch→first-frame launch=${results.launchSeconds.toFixed(1)}s keys=${results.afterKeys.scene} saves=${results.list.files.map(f => f.path).join('+') || 'none'} exit=${results.exitEvent.status}`);
} finally {
  await browser.close();
}
