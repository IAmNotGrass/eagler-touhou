#!/usr/bin/env node
// Replay a recorded input script in the local browser host and write a TH175REC trace.
import {closeSync, mkdirSync, openSync, readFileSync, readSync, writeFileSync, writeSync} from 'node:fs';
import {dirname, join, resolve} from 'node:path';
import {pathToFileURL} from 'node:url';
import {parseArgs} from 'node:util';

const {values: options} = parseArgs({options: {
  url: {type: 'string', default: 'http://127.0.0.1:8176/'},
  game: {type: 'string'}, input: {type: 'string'}, saves: {type: 'string'},
  out: {type: 'string'}, frames: {type: 'string'}, browser: {type: 'string'},
  playwright: {type: 'string'}, timeout: {type: 'string', default: '3600'}, 'script-only': {type: 'boolean'},
  'no-liquid-streams': {type: 'boolean'}, 'vspace-memory': {type: 'string'},
  // --play REPLAY.th175r: chosen in the page's replay picker, as a player does; it brings
  // its own keys, saves, streams and frame count (no --input, --saves, --frames).
  play: {type: 'string'},
  // --frame-hashes OUT: the host's "<frame> <hash>" picture hashes (tools/frame_hashes.py).
  'frame-hashes': {type: 'string'},
  // --shaders MAP: shaders to use instead of the page's own translation, as the desktop
  // host uses the original's (tools/dxvk_shaders.py writes cache.webgl.tsv: "<hash>\t<entry>\t
  // <profile>\t<file>" for the WebGL 2 versions of the shaders DXVK made for the original).
  shaders: {type: 'string'},
  // --capture-frames SPEC --capture-dir DIR: frame-NNNNNN.png of those rendered frames, as
  // the desktop host's options of the same name write them.
  'capture-frames': {type: 'string'}, 'capture-dir': {type: 'string'},
}});
const play = options.play ? resolve(options.play) : null;
for (const key of play ? ['game', 'out'] : ['game', 'input', 'saves', 'out', 'frames']) {
  if (!options[key]) throw Error(`--${key} is required`);
}
if (play && (options.input || options.saves || options['vspace-memory'] || options['no-liquid-streams'])) {
  throw Error('--play brings its own keys, saves and vspace bounds');
}
const frames = play && !options.frames ? null : Number(options.frames), timeout = Number(options.timeout) * 1000;
if (frames !== null && (!Number.isSafeInteger(frames) || frames < 1 || frames > 0xffffffff)) throw Error('invalid --frames');
// The frame count a --play run ends at: --frames, else the replay's INFO.
let expected = frames;
if (play && expected === null) {
  const replay = readFileSync(play);
  if (replay.subarray(0, 8).toString('latin1') !== 'TH175RPL') throw Error('--play is not a th175 replay');
  for (let at = 12; at + 8 <= replay.length; at += 8 + replay.readUInt32LE(at + 4)) {
    if (replay.subarray(at, at + 4).toString('latin1') === 'INFO') expected = replay.readUInt32LE(at + 16);
  }
  if (!expected) throw Error('--play replay has no frame count');
}
if (!Number.isSafeInteger(timeout) || timeout < 1) throw Error('invalid --timeout');
const site = new URL(options.url);
if (site.protocol !== 'http:' || !['127.0.0.1', 'localhost'].includes(site.hostname)) {
  throw Error('--url must point to a local HTTP server');
}
const liquidStreams = !options['no-liquid-streams'];
let input = play ? '' : readFileSync(options.input, 'utf8');
let removedLiquidResults = 0;
if (!liquidStreams) {
  input = input.replace(/^[ \t]*S[ \t]+_liquid_[^\r\n]*(?:\r?\n|$)/gm, () => {
    removedLiquidResults++;
    return '';
  });
}
// Recorder vspace-memory.bin (notes/24): the host reads only the 'A' records,
// so only those are passed into the page.
let vspaceMemory = null;
if (options['vspace-memory']) {
  const log = readFileSync(options['vspace-memory']);
  if (log.subarray(0, 8).toString('latin1') !== 'THVSP001') throw Error('--vspace-memory is not a vspace memory log');
  const kept = [log.subarray(0, 8)];
  for (let offset = 8; offset + 48 <= log.length; offset += 48) {
    if (log.readUInt32LE(offset) === 0x41) kept.push(log.subarray(offset, offset + 48));
  }
  vspaceMemory = Buffer.concat(kept).toString('base64');
}
const shaders = options.shaders ? readFileSync(options.shaders, 'utf8').split('\n').filter(Boolean).map(row => {
  const at = row.lastIndexOf('\t');
  return [row.slice(0, at), readFileSync(row.slice(at + 1), 'utf8')];
}) : [];
const saves = {};
for (const name of play ? [] : ['save.dat', 'system.dat']) {
  try {
    saves[name] = readFileSync(join(options.saves, name)).toString('base64');
  } catch (error) {
    if (error.code !== 'ENOENT') throw error;
  }
}
const {chromium} = await import(options.playwright
  ? pathToFileURL(resolve(options.playwright)).href : 'playwright');
const browser = await chromium.launch({headless: true, executablePath: options.browser,
  args: ['--autoplay-policy=no-user-gesture-required', '--enable-webgl', '--enable-gpu']});
let stream;
let progress;
try {
  const context = await browser.newContext({viewport: {width: 1920, height: 1080}});
  await context.route('**/*', route => new URL(route.request().url()).origin === site.origin
    ? route.continue() : route.abort());
  const page = await context.newPage();
  page.on('pageerror', error => console.error(error.message));
  let callStack = false;
  page.on('console', message => {
    const line = message.text();
    if (/^\s*(?:\*+\s*)?CALLSTACK\b/.test(line)) callStack = true;
    if (/^\s*(?:\*+\s*)?LOCALS\b/.test(line)) callStack = false;
    if (callStack || message.type() === 'error' ||
      /^(SHADOW |KEY_REPLAY |LIQUID |WEB_FRAME_ERROR |SUMMARY |STOP )|AN ERROR HAS OCCUR{1,2}ED/.test(line)) {
      console.error(line);
    }
  });

  const out = resolve(options.out);
  mkdirSync(dirname(out), {recursive: true});
  stream = openSync(out, 'wx+');
  let written = 0;
  await page.exposeFunction('th175AppendTrace', base64 => {
    const chunk = Buffer.from(base64, 'base64');
    let offset = 0;
    while (offset < chunk.length) {
      const count = writeSync(stream, chunk, offset, chunk.length - offset, null);
      if (!count) throw Error('could not write trace chunk');
      offset += count;
    }
    written += chunk.length;
  });
  await page.addInitScript(({input, saves, frames, scriptOnly, liquidStreams, vspaceMemory, play, frameHashes, shaders, capture}) => {
    let queue = Promise.resolve(), writeError;
    window.th175DrainTrace = async () => {
      await queue;
      if (writeError) throw writeError;
    };
    window.th175ConfigureOracle = (core, args) => {
      for (const [name, data] of Object.entries(saves)) {
        core.FS.writeFile('/userdata/' + name, Uint8Array.from(atob(data), ch => ch.charCodeAt(0)));
      }
      if (!play) core.FS.writeFile('/oracle-input.txt', input);
      if (vspaceMemory) core.FS.writeFile('/oracle-vspace.bin', Uint8Array.from(atob(vspaceMemory), ch => ch.charCodeAt(0)));
      const device = core.FS.makedev(80, 0);
      core.FS.registerDevice(device, {write(_stream, bytes, offset, length) {
        if (length <= 0) return 0;
        const chunk = Uint8Array.from(bytes.slice(offset, offset + length));
        queue = queue.then(() => {
          if (writeError) return;
          return window.th175AppendTrace(chunk.toBase64());
        }).catch(error => {writeError = error;});
        return length;
      }});
      core.FS.mkdev('/oracle-trace.bin', 0o666, device);
      const result = [...args];
      if (frameHashes) result.push('--frame-hashes', '/oracle-frames.txt');
      if (capture) {
        core.FS.mkdirTree('/oracle-captures');
        result.push('--capture-frames', capture, '--capture-dir', '/oracle-captures');
      }
      if (shaders.length) {
        core.FS.mkdirTree('/oracle-shaders');
        shaders.forEach(([, text], i) => core.FS.writeFile(`/oracle-shaders/${i}.frag`, text));
        core.FS.writeFile('/oracle-shaders.tsv', shaders.map(([key], i) => `${key}\t/oracle-shaders/${i}.frag\n`).join(''));
        result.push('--shader-map', '/oracle-shaders.tsv');
      }
      if (play) {
        // The page put --play in place of --frames; an explicit --frames cuts it short.
        if (!result.includes('--play')) throw Error('the page did not start the replay');
        if (frames !== null) result.push('--frames', String(frames));
        result.push('--trace', '/oracle-trace.bin');
        return result;
      }
      result[result.indexOf('--frames') + 1] = String(frames);
      result.push('--startup', '--replay', '/oracle-input.txt', '--trace', '/oracle-trace.bin');
      if (scriptOnly) result.push('--oracle-script-only');
      if (!liquidStreams) result.push('--no-liquid-streams');
      if (vspaceMemory) result.push('--vspace-memory', '/oracle-vspace.bin');
      return result;
    };
  }, {input, saves, frames, scriptOnly: options['script-only'] ?? false, liquidStreams, vspaceMemory, play: !!play,
    frameHashes: !!options['frame-hashes'], shaders, capture: options['capture-frames'] ?? null});
  await page.goto(site.href);
  await page.locator('#packages').setInputFiles(
    ['game.exe', 'data.cga', 'data.cgb'].map(name => resolve(options.game, name)));
  if (play) await page.locator('#replay').setInputFiles(play);
  await page.locator('#start').click();
  progress = setInterval(() => {
    void page.evaluate(() => window.th175Module?.th175Status).then(state => {
      if (state?.phase === 'running') console.log(`BROWSER_REPLAY frames=${state.frames}/${expected} wasm_heap_mib=${state.wasmHeapMiB}`);
    }).catch(() => {});
  }, 30000);
  try {
    await page.waitForFunction(() => {
      const status = window.th175Module?.th175Status;
      return status?.phase === 'stopped' || status?.phase === 'failed' ||
        document.querySelector('#status')?.textContent?.startsWith('启动失败');
    }, undefined, {timeout});
  } catch (error) {
    await page.evaluate(() => window.th175DrainTrace());
    throw error;
  }
  const state = await page.evaluate(async () => {
    await window.th175DrainTrace();
    return window.th175Module?.th175Status ?? {error: document.querySelector('#status')?.textContent};
  });
  if (options['frame-hashes']) {
    const hashes = await page.evaluate(() => window.th175Module.FS.readFile('/oracle-frames.txt', {encoding: 'utf8'}));
    mkdirSync(dirname(resolve(options['frame-hashes'])), {recursive: true});
    writeFileSync(resolve(options['frame-hashes']), hashes);
  }
  if (options['capture-frames']) {
    const dir = resolve(options['capture-dir'] ?? 'captures');
    mkdirSync(dir, {recursive: true});
    const names = await page.evaluate(() => window.th175Module.FS.readdir('/oracle-captures').filter(n => n.endsWith('.png')));
    for (const name of names) {
      const data = await page.evaluate(n => window.th175Module.FS.readFile('/oracle-captures/' + n).toBase64(), name);
      writeFileSync(join(dir, name), Buffer.from(data, 'base64'));
    }
  }
  const magic = Buffer.alloc(8);
  readSync(stream, magic, 0, magic.length, 0);
  if (!magic.equals(Buffer.from('TH175REC'))) throw Error(`trace did not start: ${JSON.stringify(state)}`);
  console.log(JSON.stringify({out, written, scriptOnly: options['script-only'] ?? false,
    liquidStreams, removedLiquidResults, ...state}));
  if (state.phase !== 'stopped' || state.frames !== expected) process.exitCode = 1;
} finally {
  clearInterval(progress);
  await browser.close();
  if (stream !== undefined) closeSync(stream);
}
