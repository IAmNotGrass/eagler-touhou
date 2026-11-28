#!/usr/bin/env node
// Run the host's autoplay hook in Chromium and export the key script and starting saves.
import {closeSync, copyFileSync, mkdirSync, openSync, readFileSync, writeFileSync, writeSync} from 'node:fs';
import {dirname, join, resolve} from 'node:path';
import {pathToFileURL} from 'node:url';
import {parseArgs} from 'node:util';

const {values: options} = parseArgs({options: {
  url: {type: 'string', default: 'http://127.0.0.1:8176/'},
  game: {type: 'string'}, saves: {type: 'string'}, out: {type: 'string'},
  agent: {type: 'string'}, input: {type: 'string'}, frames: {type: 'string'},
  profile: {type: 'string'},
  browser: {type: 'string'}, playwright: {type: 'string'}, trace: {type: 'boolean'},
  speed: {type: 'string', default: '1'}, timeout: {type: 'string', default: '600'},
}});
for (const key of ['game', 'saves', 'out', 'frames']) {
  if (!options[key]) throw Error(`--${key} is required`);
}
if (!!options.agent === !!options.input) throw Error('Supply exactly one of --agent and --input');
if (options.profile !== undefined && (!options.agent || !/^[a-z][a-z0-9_]*$/.test(options.profile))) {
  throw Error('--profile requires --agent and a lowercase profile name');
}
const frames = Number(options.frames), speed = Number(options.speed), timeout = Number(options.timeout) * 1000;
if (!Number.isSafeInteger(frames) || frames < 2 || frames > 0xffffffff) throw Error('Invalid --frames');
if (!Number.isFinite(speed) || speed < 1 || speed > 4) throw Error('--speed must be between 1 and 4');
if (!Number.isSafeInteger(timeout) || timeout < 1) throw Error('Invalid --timeout');
const url = new URL(options.url);
if (url.protocol !== 'http:' || !['localhost', '127.0.0.1'].includes(url.hostname)) {
  throw Error('--url must point to a local HTTP server');
}

const recording = !!options.agent;
const profile = options.profile === undefined ? '' : `autoplay_profile <- "${options.profile}";\n`;
const script = profile + readFileSync(options.agent ?? options.input, 'utf8');
const saves = Object.fromEntries(['save.dat', 'system.dat'].map(name =>
  [name, readFileSync(join(options.saves, name)).toString('base64')]));
const {chromium} = await import(options.playwright
  ? pathToFileURL(resolve(options.playwright)).href : 'playwright');
const out = resolve(options.out);
mkdirSync(dirname(out), {recursive: true});
mkdirSync(out);
if (recording) {
  mkdirSync(join(out, 'saves'));
  for (const name of Object.keys(saves)) copyFileSync(join(options.saves, name), join(out, 'saves', name));
}
const browser = await chromium.launch({headless: true, executablePath: options.browser,
  args: ['--autoplay-policy=no-user-gesture-required', '--enable-webgl', '--enable-gpu']});
let fd;
try {
  const context = await browser.newContext({viewport: {width: 1920, height: 1080}});
  await context.route('**/*', route => new URL(route.request().url()).origin === url.origin
    ? route.continue() : route.abort());
  const page = await context.newPage();
  page.on('pageerror', error => console.error(error.message));
  page.on('console', message => {
    for (const line of message.text().split('\n')) {
      if (message.type() === 'error' || /^(AUTOPLAY|WEB_FRAME_ERROR|STOP )/.test(line)) console.log(line);
    }
  });
  if (options.trace) {
    fd = openSync(join(out, 'trace.bin'), 'wx');
    await page.exposeFunction('appendAutoplayTrace', encoded => {
      const chunk = Buffer.from(encoded, 'base64');
      for (let offset = 0; offset < chunk.length;) {
        const length = writeSync(fd, chunk, offset, chunk.length - offset);
        if (!length) throw Error('Incomplete trace write');
        offset += length;
      }
    });
  }
  await page.addInitScript(({script, saves, recording, frames, speed, keepTrace}) => {
    // Increase the browser frame pump's rate. The --trace startup path pins the game clock.
    if (speed !== 1) {
      const now = performance.now.bind(performance), start = now();
      Object.defineProperty(performance, 'now', {value: () => start + (now() - start) * speed});
    }
    let writes = Promise.resolve(), writeError;
    window.drainAutoplayTrace = async () => { await writes; if (writeError) throw writeError; };
    window.th175ConfigureOracle = (core, args) => {
      for (const [name, data] of Object.entries(saves)) {
        core.FS.writeFile('/userdata/' + name, Uint8Array.from(atob(data), ch => ch.charCodeAt(0)));
      }
      if (keepTrace) {
        const device = core.FS.makedev(80, 0);
        core.FS.registerDevice(device, {write(_stream, bytes, offset, length) {
          const bytesWritten = Uint8Array.from(bytes.slice(offset, offset + length));
          writes = writes.then(() => {
            if (!writeError) return window.appendAutoplayTrace(bytesWritten.toBase64());
          }).catch(error => { writeError = error; });
          return length;
        }});
        core.FS.mkdev('/autoplay-trace.bin', 0o666, device);
      }
      const input = recording ? '/agent.nut' : '/replay-input.txt';
      core.FS.writeFile(input, script);
      const argv = [...args];
      argv[argv.indexOf('--frames') + 1] = String(frames);
      argv.push('--startup', '--trace', keepTrace ? '/autoplay-trace.bin' : '/dev/null');
      if (recording) argv.push('--autoplay', input, '--record-input', '/recorded-input.txt');
      else argv.push('--replay', input);
      return argv;
    };
  }, {script, saves, recording, frames, speed, keepTrace: !!options.trace});
  await page.goto(url.href);
  await page.locator('#packages').setInputFiles(['game.exe', 'data.cga', 'data.cgb'].map(name => resolve(options.game, name)));
  await page.locator('#start').click();
  await page.waitForFunction(() => ['stopped', 'failed'].includes(window.th175Module?.th175Status?.phase) ||
    /^(启动失败|运行停止)/.test(document.querySelector('#status').textContent), null, {timeout});
  const status = await page.evaluate(async () => {
    await window.drainAutoplayTrace();
    return window.th175Module?.th175Status ?? {error: document.querySelector('#status').textContent};
  });
  if (status.phase !== 'stopped' || status.frames !== frames) throw Error(JSON.stringify(status));
  if (recording) {
    const input = await page.evaluate(() => window.th175Module.FS.readFile('/recorded-input.txt', {encoding: 'utf8'}));
    if (!input.endsWith(`# end after frame ${frames - 1}\n`)) throw Error('Incomplete recorded input');
    writeFileSync(join(out, 'input.txt'), input);
  }
  writeFileSync(join(out, 'status.json'), JSON.stringify(status, null, 2) + '\n');
  console.log(JSON.stringify(status));
} finally {
  await browser.close();
  if (fd !== undefined) closeSync(fd);
}
