#!/usr/bin/env node
// The page's "原版着色器" picker (web/shell.mjs, notes/30 "网页的画面"): a bundle made from
// other .fx sources is refused before anything loads and the pickers stay usable; a file
// that is not a bundle is refused; a sound one is used for every shader it has (the page
// translates none of them itself) and the game runs. Pictures against the original are
// run_web_oracle.mjs --shaders.
import {mkdirSync, readFileSync, writeFileSync} from 'node:fs';
import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';
import {parseArgs} from 'node:util';

const {values: options} = parseArgs({options: {
  url: {type: 'string', default: 'http://127.0.0.1:8176/'}, game: {type: 'string'},
  shaders: {type: 'string', default: 'work/dxvk-shaders/th175-shaders.json'},
  playwright: {type: 'string'}, browser: {type: 'string'}, work: {type: 'string', default: 'work/web-shader-import-tests'},
}});
if (!options.game) throw Error('--game is required');
const site = new URL(options.url);
if (site.protocol !== 'http:' || !['127.0.0.1', 'localhost'].includes(site.hostname)) throw Error('--url must point to a local HTTP server');
const work = resolve(options.work);
mkdirSync(work, {recursive: true});

// Copies of the bundle: one whose first shader names another .fx (one hash digit changed),
// one that is JSON of another kind.
const bundle = JSON.parse(readFileSync(options.shaders, 'utf8'));
const first = bundle.shaders[0];
const other = structuredClone(bundle);
other.shaders[0].sourceSha256 = (first.sourceSha256[0] === '0' ? '1' : '0') + first.sourceSha256.slice(1);
writeFileSync(resolve(work, 'other-source.json'), JSON.stringify(other));
writeFileSync(resolve(work, 'not-a-bundle.json'), JSON.stringify({schema: 'th175/private-browser-assets/1', files: []}));

const {chromium} = await import(options.playwright ? pathToFileURL(resolve(options.playwright)).href : 'playwright');
const browser = await chromium.launch({headless: true, executablePath: options.browser,
  args: ['--autoplay-policy=no-user-gesture-required', '--enable-webgl', '--enable-gpu']});
const results = {};
const status = page => page.locator('#status').textContent();
const pickersUsable = async page => {
  for (const id of ['#start', '#packages', '#replay', '#shaders']) if (!await page.locator(id).isEnabled()) return false;
  return true;
};
async function open(shaders) {
  const context = await browser.newContext();
  await context.route('**/*', route => new URL(route.request().url()).origin === site.origin ? route.continue() : route.abort());
  const page = await context.newPage();
  const log = [];
  page.on('console', message => log.push(message.text()));
  await page.goto(site.href);
  await page.locator('#packages').setInputFiles(['game.exe', 'data.cga', 'data.cgb'].map(name => resolve(options.game, name)));
  await page.locator('#shaders').setInputFiles(shaders);
  return {context, page, log, chosen: await status(page)};
}
async function refused(file, expect, name) {
  const {context, page, chosen} = await open(file);
  await page.locator('#start').click();
  await page.waitForFunction(() => /^启动失败/.test(document.querySelector('#status').textContent), undefined, {timeout: 120000});
  results[name] = {chosen, status: await status(page), started: await page.evaluate(() => !!window.th175Module), pickersUsable: await pickersUsable(page)};
  if (results[name].status !== expect || results[name].started || !results[name].pickersUsable) throw Error(`${name}: ` + JSON.stringify(results[name]));
  await context.close();
}
try {
  await refused(resolve(work, 'other-source.json'), `启动失败：原版着色器不能用在这份游戏上：${first.path} 与生成着色器时的不同`, 'otherSource');
  await refused(resolve(work, 'not-a-bundle.json'), '启动失败：原版着色器文件格式不对（要 th175/dxvk-shaders-webgl/1）', 'notBundle');
  {
    const {context, page, log, chosen} = await open(resolve(options.shaders));
    await page.locator('#start').click();
    await page.waitForFunction(() => window.th175Module?.th175Status?.frames >= 600 || /^(启动失败|运行停止)/.test(document.querySelector('#status').textContent), undefined, {timeout: 240000});
    await page.waitForTimeout(500);
    results.used = await page.evaluate(() => {
      const core = window.th175Module;
      return {state: core?.th175Status ?? null, ownTranslations: core?.th175ShaderStats?.converted ?? null,
        mapRows: core ? core.FS.readFile('/original-shaders.tsv', {encoding: 'utf8'}).split('\n').filter(Boolean).length : 0};
    });
    results.used.chosen = chosen;
    results.used.status = await status(page);
    results.used.linked = log.filter(line => line.startsWith('SHADER linked ')).length;
    results.used.shaderErrors = log.filter(line => /WEB_SHADER_ERROR|GL shader (compile|link)/.test(line));
    const note = `（原版着色器 ${bundle.shaders.length} 个）`;
    if (!chosen.includes('原版着色器') || results.used.state?.phase !== 'running' || !results.used.status.endsWith(note) || results.used.mapRows !== bundle.shaders.length
      || results.used.ownTranslations !== 0 || !results.used.linked || results.used.shaderErrors.length) {
      throw Error('bundle not used: ' + JSON.stringify(results.used));
    }
    await page.locator('canvas').screenshot({path: resolve(work, 'running.png')});
    await context.close();
  }
  writeFileSync(resolve(work, 'result.json'), JSON.stringify({success: true, ...results}, null, 1) + '\n');
  console.log(`WEB_ORIGINAL_SHADERS other_source=refused not_bundle=refused used=${results.used.mapRows}_shaders linked=${results.used.linked} own_translations=${results.used.ownTranslations} frames=${results.used.state.frames}`);
} finally {
  await browser.close();
}
