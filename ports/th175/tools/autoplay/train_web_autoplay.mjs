#!/usr/bin/env node
import {spawn} from 'node:child_process';
import {createHash} from 'node:crypto';
import {copyFileSync, mkdirSync, readFileSync, writeFileSync} from 'node:fs';
import {join, resolve} from 'node:path';
import {fileURLToPath} from 'node:url';
import {createInterface} from 'node:readline';
import {parseArgs} from 'node:util';
import {better, evaluate} from './practice_score.mjs';

const {values: opts} = parseArgs({options: {
  game: {type: 'string'}, saves: {type: 'string'}, 'seed-input': {type: 'string'},
  'seed-replay': {type: 'string'}, 'seed-prefix': {type: 'string'},
  out: {type: 'string'}, frames: {type: 'string'}, from: {type: 'string'}, to: {type: 'string'},
  trials: {type: 'string', default: '12'}, seed: {type: 'string', default: '1'},
  focus: {type: 'string'}, edits: {type: 'string', default: '1'},
  character: {type: 'string', default: 'marisa'}, target: {type: 'string'},
  defensive: {type: 'boolean'}, 'max-knockdowns': {type: 'string'}, runner: {type: 'string'},
  'collect-risk': {type: 'boolean'}, 'dodge-model': {type: 'string'},
  url: {type: 'string'}, browser: {type: 'string'}, playwright: {type: 'string'},
  speed: {type: 'string', default: '4'}, timeout: {type: 'string'}, python: {type: 'string'},
  'windows-recorder': {type: 'string'},
}});
for (const name of ['game', 'saves', 'out', 'frames', 'from']) {
  if (!opts[name]) throw Error(`--${name} is required`);
}
if (opts['seed-input'] && opts['seed-replay']) throw Error('Supply only one of --seed-input and --seed-replay');
if (opts['windows-recorder'] && process.platform !== 'win32') throw Error('--windows-recorder requires Windows');
if (opts['dodge-model'] && !opts.defensive) throw Error('--dodge-model requires --defensive');
const integer = (value, min, max) => {
  const n = Number(value);
  if (!Number.isSafeInteger(n) || n < min || n > max) throw Error(`Invalid integer: ${value}`);
  return n;
};
const frames = integer(opts.frames, 2, 300000), trials = integer(opts.trials, 1, 9999);
const from = integer(opts.from, 1, frames - 1), to = integer(opts.to ?? frames, from + 1, frames);
const seedPrefix = integer(opts['seed-prefix'] ?? frames, 1, frames);
const focus = integer(opts.focus ?? to - from, 1, to - from);
const edits = integer(opts.edits, 1, 8);
const initialSeed = integer(opts.seed, 0, 0xffffffff);
const maxKnockdowns = integer(opts['max-knockdowns'] ?? frames, 0, frames);
const model = opts['dodge-model'] ? JSON.parse(readFileSync(opts['dodge-model'], 'utf8')).dodgeKnobs : undefined;
if (opts['dodge-model'] && (!Array.isArray(model) || model.length !== 3 ||
    !model.every(value => Number.isSafeInteger(value) && value >= 0 && value <= 500) || model[2] === 0)) {
  throw Error('Invalid dodge model');
}
const target = opts.target ?? `ending/${opts.character}`;
if (!/^[a-z][a-z0-9_]*$/.test(opts.character) ||
    !/^(?:tutorial:[1-9][0-9]*|[a-z][a-zA-Z0-9_/]*)$/.test(target)) throw Error('Invalid character or target');

const keyCodes = {LEFT: 0x25, UP: 0x26, RIGHT: 0x27, DOWN: 0x28, X: 0x58, Z: 0x5a, C: 0x43,
  ENTER: 0x0d, ESC: 0x1b, SPACE: 0x20, BACKSPACE: 0x08};
const codes = Object.values(keyCodes);
const bit = (name) => 1 << codes.indexOf(keyCodes[name]);
const horizontal = bit('LEFT') | bit('RIGHT'), vertical = bit('UP') | bit('DOWN');
const tactics = [['RIGHT'], ['LEFT'], ['UP'], ['UP', 'LEFT', 'Z'], ['UP', 'RIGHT', 'Z'],
  ['LEFT', 'Z'], ['RIGHT', 'Z'], ['Z'], ['DOWN', 'X'], ['X'], ['C'], ['RIGHT', 'C'],
  ['RIGHT', 'X'], ['UP', 'X'], ['UP', 'RIGHT', 'X'], []];
const controller = readFileSync(new URL('./practice_agent.nut', import.meta.url), 'utf8');
const defensive = opts.defensive || opts['collect-risk'] ? readFileSync(new URL('./defensive_policy.nut', import.meta.url), 'utf8') : '';
const runner = opts.runner ? resolve(opts.runner) : fileURLToPath(new URL('./run_web_autoplay.mjs', import.meta.url));
const bootstrapAgent = fileURLToPath(new URL('./story_route.nut', import.meta.url));
const rectrace = fileURLToPath(new URL('../rectrace.py', import.meta.url));
const python = opts.python ?? (process.platform === 'win32' ? 'py' : 'python3');
const out = resolve(opts.out);
const common = ['--game', opts.game, '--frames', String(frames)];
for (const name of ['url', 'browser', 'playwright', 'speed', 'timeout']) {
  if (opts[name]) common.push(`--${name}`, opts[name]);
}

function readKeys(lines) {
  const keys = new Uint16Array(frames);
  for (const row of lines) {
    const line = row.split('#', 1)[0].trim();
    if (!line) continue;
    const parts = line.split(/\s+/);
    if (parts.length < 2 || parts.length > 3 || !/^\d+$/.test(parts[0])) throw Error(`Expected a keyboard row: ${row}`);
    const [start, key, hold = '1'] = parts;
    const at = integer(start, 0, 0xffffffff);
    if (at >= seedPrefix) continue;
    const index = codes.indexOf(keyCodes[key.toUpperCase()] ?? Number(key));
    if (index < 0 || !/^\d+$/.test(hold)) throw Error(`Unsupported key span: ${row}`);
    const length = integer(hold, 1, 0xffffffff);
    for (let i = at; i < Math.min(seedPrefix, at + length); ++i) keys[i] |= 1 << index;
  }
  return keys;
}

function makeAgent(keys, path, knobs) {
  const spans = [], starts = Array(codes.length).fill(0);
  for (let i = 0, previous = 0; i <= keys.length; ++i) {
    const mask = keys[i] ?? 0, changes = mask ^ previous;
    for (let k = 0; changes >> k; ++k) {
      if (!(changes & (1 << k))) continue;
      if (mask & (1 << k)) starts[k] = i;
      else spans.push([starts[k], codes[k], i - starts[k]]);
    }
    previous = mask;
  }
  spans.sort((a, b) => a[0] - b[0] || a[1] - b[1]);
  const collect = !knobs && opts['collect-risk'];
  const settings = knobs ?? [94, 17, 24, 27];
  const observe = collect ? 'practice_measure_only <- true;\npractice_collect_risk <- true;\n' : '';
  const policy = knobs || collect
    ? `practice_control_from <- ${from};\npractice_knobs <- ${JSON.stringify(settings)};\n${observe}${defensive}\n` : '';
  writeFileSync(path, `practice_character <- "${opts.character}";\npractice_actions <- ${JSON.stringify(spans)};\n${policy}${controller}`);
}

let rng = initialSeed;
function random(n) {
  rng = (Math.imul(rng, 1664525) + 1013904223) >>> 0;
  return Math.floor(rng / 0x100000000 * n);
}
function mutate(parent) {
  const keys = parent.keys.slice(), changes = [];
  const center = parent.result?.frame ?? from;
  const left = Math.max(from, Math.min(center - Math.floor(focus / 3), to - focus));
  for (let i = 0; i < edits; ++i) {
    const begin = left + random(focus);
    const end = Math.min(left + focus, begin + 12 + random(105));
    const tactic = tactics[random(tactics.length)];
    const mask = tactic.reduce((value, key) => value | bit(key), 0);
    const replace = (mask & horizontal ? horizontal : 0) | (mask & vertical ? vertical : 0) | mask;
    for (let n = begin; n < end; ++n) keys[n] = mask ? (keys[n] & ~replace) | mask : 0;
    changes.push({begin, end, tactic});
  }
  return {keys, changes};
}
const digest = (keys) => createHash('sha256').update(Buffer.from(keys.buffer)).digest('hex');

async function run(command, args, logFile, echo = false) {
  const lines = [];
  const child = spawn(command, args, {windowsHide: true, stdio: ['ignore', 'pipe', 'pipe']});
  const closed = new Promise((resolve, reject) => {
    child.once('error', reject);
    child.once('close', code => resolve(code));
  });
  for (const stream of [child.stdout, child.stderr]) {
    createInterface({input: stream}).on('line', line => {
      lines.push(line);
      if (echo) console.log(line);
    });
  }
  const code = await closed;
  writeFileSync(logFile, lines.join('\n') + '\n');
  return {code, lines};
}
function browserRun(args, logFile) {
  return run(process.execPath, [runner, ...common, ...args], logFile);
}

mkdirSync(out, {recursive: true});
mkdirSync(join(out, 'attempts')); // Refuse to reuse an existing training directory.
const startingSaves = join(out, 'start-saves');
mkdirSync(startingSaves);
for (const name of ['save.dat', 'system.dat']) copyFileSync(join(opts.saves, name), join(startingSaves, name));
let inputLines;
if (opts['seed-input']) {
  inputLines = readFileSync(opts['seed-input'], 'utf8').split(/\r?\n/);
} else if (opts['seed-replay']) {
  const seedScript = join(out, 'decoded-seed.txt');
  const decoded = await run(python, ['-I', rectrace, 'replay-input', opts['seed-replay'], seedScript], join(out, 'seed-decode.log'));
  if (decoded.code !== 0) throw Error('Cannot read seed replay. See seed-decode.log');
  // Learn from the ordinary key holds. Raw queries, game results, and sync hashes
  // from the source replay must never force the outcome of a new attempt.
  inputLines = readFileSync(seedScript, 'utf8').split(/\r?\n/).filter(line => /^\d+\s/.test(line));
} else {
  const bootstrap = join(out, 'bootstrap');
  const episode = await browserRun(['--agent', bootstrapAgent, '--profile', opts.character,
    '--saves', startingSaves, '--out', bootstrap], join(out, 'bootstrap.log'));
  if (episode.code !== 0) throw Error('Cannot seed from the built-in agent. See bootstrap.log');
  inputLines = readFileSync(join(bootstrap, 'input.txt'), 'utf8').split(/\r?\n/);
}
const startingKeys = readKeys(inputLines);
const seen = new Set([digest(startingKeys)]);
const history = [];
let best;
for (let i = 0; i <= trials; ++i) {
  const location = join(out, 'attempts', String(i).padStart(4, '0'));
  mkdirSync(location);
  let candidate = {keys: startingKeys, changes: []};
  if (i && opts.defensive) {
    const presets = [[84, 16, 22, 22], [106, 18, 30, 31], [126, 19, 28, 33]];
    const spacing = presets[i - 1] ?? (best.knobs ?? presets[i % presets.length]).slice(0, 4).map((value, slot) =>
      Math.max([48, 8, 12, 5][slot], value + random(13) - 6));
    const knobs = [...spacing, ...(model ?? [])];
    candidate = {keys: startingKeys, changes: [], knobs};
  } else if (i) {
    let attempt = 0;
    do { candidate = mutate(best); }
    while (seen.has(digest(candidate.keys)) && ++attempt < 100);
    const hash = digest(candidate.keys);
    if (seen.has(hash)) break;
    seen.add(hash);
  }
  const agent = join(location, 'policy.nut');
  makeAgent(candidate.keys, agent, candidate.knobs);
  const game = join(location, 'game');
  const attemptLog = join(location, 'run.log');
  const attempt = await browserRun(['--agent', agent, '--saves', startingSaves, '--out', game], attemptLog);
  if (attempt.code !== 0 && !best) throw Error(`Starting episode failed. See ${attemptLog}`);
  const evaluation = attempt.code === 0 ? evaluate(attempt.lines, {target, maxKnockdowns}) : null;
  const kept = evaluation !== null && (!best || better(evaluation.score, best.score));
  if (kept) best = {...evaluation, index: i, keys: candidate.keys, knobs: candidate.knobs, agent, game};
  const row = {index: i, changes: candidate.changes, knobs: candidate.knobs, kept, evaluation, exitCode: attempt.code};
  history.push(row);
  writeFileSync(join(out, 'history.json'), JSON.stringify(history, null, 2) + '\n');
  console.log(JSON.stringify(row));
}
if (!best?.result) throw Error('No episode reached the selected character story');

const first = join(out, 'verified-agent'), second = join(out, 'verified-input');
const originalSaves = join(best.game, 'saves');
const sample = best.reached && best.index > 0 ? join(out, 'sample') : join(out, 'best-partial');
const a = await browserRun(['--agent', best.agent, '--saves', originalSaves, '--out', first, '--trace'], join(out, 'verified-agent.log'));
if (a.code !== 0) throw Error('Best candidate failed during verification. See verified-agent.log');
const input = join(first, 'input.txt'), saves = join(first, 'saves');
if (!readFileSync(input).equals(readFileSync(join(best.game, 'input.txt'))) ||
    JSON.stringify(evaluate(a.lines, {target, maxKnockdowns})) !== JSON.stringify({score: best.score, result: best.result, reached: best.reached})) {
  throw Error('Best candidate changed its input or outcome during verification');
}
const b = await browserRun(['--input', input, '--saves', saves, '--out', second, '--trace'], join(out, 'verified-input.log'));
if (b.code !== 0) throw Error('Input-only replay failed. See verified-input.log');
const compare = await run(python,
  ['-I', rectrace, 'compare', join(first, 'trace.bin'), join(second, 'trace.bin')], join(out, 'comparison.txt'), true);
if (compare.code !== 0 || !compare.lines.some(line => line.startsWith('identical: '))) throw Error('Replay did not pass strict trace comparison');
mkdirSync(join(sample, 'saves'), {recursive: true});
copyFileSync(input, join(sample, 'input.txt'));
for (const name of ['save.dat', 'system.dat']) copyFileSync(join(saves, name), join(sample, 'saves', name));
const summary = {target, character: opts.character, frames, trials: history.length - 1, from, to, seed: initialSeed,
  seedPrefix, focus, edits, maxKnockdowns, knobs: best.knobs,
  selectedTrial: best.index, result: best.result, reachedTarget: best.reached, changedFromSeed: best.index > 0,
  comparison: compare.lines.find(line => line.startsWith('identical: '))};
writeFileSync(join(sample, 'result.json'), JSON.stringify(summary, null, 2) + '\n');
console.log(JSON.stringify({...summary, directory: sample}));
if (opts['windows-recorder'] && best.reached && best.index > 0) {
  const exporter = fileURLToPath(new URL('./export_windows_sample.mjs', import.meta.url));
  const exported = await run(process.execPath, [exporter, '--game', opts.game, '--recorder', opts['windows-recorder'],
    '--sample', sample, '--out', join(out, 'original'), '--host-trace', join(second, 'trace.bin'), '--python', python],
    join(out, 'windows-export.log'), true);
  if (exported.code !== 0) throw Error('Windows export failed. The verified host sample is still available');
}
