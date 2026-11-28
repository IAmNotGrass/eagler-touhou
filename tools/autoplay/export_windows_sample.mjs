#!/usr/bin/env node
import {spawnSync} from 'node:child_process';
import {copyFileSync, existsSync, mkdirSync, readFileSync, statSync, writeFileSync} from 'node:fs';
import {dirname, join, resolve} from 'node:path';
import {fileURLToPath} from 'node:url';
import {parseArgs} from 'node:util';

const {values: options} = parseArgs({options: {
  game: {type: 'string'}, recorder: {type: 'string'}, sample: {type: 'string'},
  out: {type: 'string'}, 'host-trace': {type: 'string'}, python: {type: 'string', default: 'py'},
}});
if (process.platform !== 'win32') throw Error('This exporter requires the Windows original and recorder');
for (const name of ['game', 'recorder', 'sample', 'out']) {
  if (!options[name]) throw Error(`--${name} is required`);
}
const sample = resolve(options.sample), recorder = resolve(options.recorder), out = resolve(options.out);
const input = join(sample, 'input.txt');
const result = JSON.parse(readFileSync(join(sample, 'result.json'), 'utf8'));
const {frames} = result;
if (!Number.isSafeInteger(frames) || frames < 2 || frames > 300000 ||
    !result.reachedTarget || !result.changedFromSeed || !result.comparison?.startsWith('identical: ')) {
  throw Error('The training output must be an improved, verified sample');
}
if (!readFileSync(input, 'utf8').trimEnd().endsWith(`# end after frame ${frames - 1}`)) throw Error('Input has the wrong length');
if (!existsSync(recorder) || !existsSync(join(dirname(recorder), 'th175rec.dll'))) {
  throw Error('Supply the recorder launcher with its DLL next to it');
}
const sandbox = join(out, 'game'), first = join(out, 'recording'), second = join(out, 'playback');
const replay = join(out, 'sample.rpy');
mkdirSync(dirname(out), {recursive: true});
mkdirSync(out);
mkdirSync(sandbox);
mkdirSync(first);
mkdirSync(second);
for (const name of ['game.exe', 'data.cga', 'data.cgb', 'steam_api.dll']) {
  copyFileSync(join(options.game, name), join(sandbox, name));
}
for (const name of ['save.dat', 'system.dat']) copyFileSync(join(sample, 'saves', name), join(sandbox, name));

const env = Object.fromEntries(Object.entries(process.env).filter(([key]) => !/^(?:TH175REC_|SteamAppId$|SteamGameId$)/i.test(key)));
Object.assign(env, {SteamAppId: '1440500', SteamGameId: '1440500'});
// The saved .rpy supplies its liquid results during normal playback.
const recordingEnv = {...env, TH175REC_LIQUID_FRAME_SYNC: '1'};
const args = ['--batch', '--game-dir', sandbox, '--frames', String(frames)];
const rectrace = fileURLToPath(new URL('../rectrace.py', import.meta.url));
function run(command, parameters, log, childEnv = env) {
  const done = spawnSync(command, parameters, {cwd: sandbox, env: childEnv, windowsHide: true, encoding: 'utf8'});
  if (done.error) throw done.error;
  writeFileSync(log, done.stdout + done.stderr);
  return done.status;
}
if (run(recorder, [...args, '--trace', first, '--input', input, '--record', replay],
  join(out, 'recording.txt'), recordingEnv) !== 0) {
  throw Error('Windows recording failed. See recording.txt');
}
const recorded = readFileSync(join(first, 'status.txt'), 'utf8');
const size = statSync(replay).size;
if (!recorded.split(/\r?\n/).includes(`frames ${frames}`) || !recorded.includes(`replay ${size} `)) {
  throw Error('Windows recorder did not finish the requested input');
}
if (run(options.python, ['-I', rectrace, 'replay-info', replay, '--game-dir', sandbox], join(out, 'replay-info.txt')) !== 0) {
  throw Error('Invalid Windows replay. See replay-info.txt');
}
if (run(recorder, [...args, '--log-dir', second, '--play', replay, '--no-record'], join(out, 'playback.txt')) !== 0) {
  throw Error('Windows playback failed. See playback.txt');
}
const played = readFileSync(join(second, 'status.txt'), 'utf8').split(/\r?\n/);
const sync = played.find(line => line.startsWith('sync '))?.split(' ').map(Number);
if (!played.includes(`playback ${frames} ${frames}`) || !sync?.[1] || sync[2] !== 0) {
  throw Error('Windows replay did not pass all sync checks. See playback/status.txt');
}
const portComparison = options['host-trace'] ? run(options.python, ['-I', rectrace, 'compare',
  join(first, 'trace.bin'), resolve(options['host-trace']), '--port', '--until', String(frames - 1)],
  join(out, 'host-comparison.txt')) : null;
const summary = {frames, bytes: size, replay, syncChecks: sync[1], portComparison};
writeFileSync(join(out, 'result.json'), JSON.stringify(summary, null, 2) + '\n');
console.log(JSON.stringify(summary));
