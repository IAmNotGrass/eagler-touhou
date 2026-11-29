#!/usr/bin/env node
// Fit the dodge decision to imminent hits observed in an actual play session.
import {readFileSync, writeFileSync} from 'node:fs';
import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';
import {parseArgs} from 'node:util';

const {values: opts} = parseArgs({options: {
  observations: {type: 'string'}, out: {type: 'string'}, browser: {type: 'string'}, playwright: {type: 'string'},
  url: {type: 'string', default: 'http://127.0.0.1:8176/'},
}});
if (!opts.observations || !opts.out) throw Error('--observations and --out are required');
const url = new URL(opts.url);
if (url.protocol !== 'http:' || !['localhost', '127.0.0.1'].includes(url.hostname)) throw Error('Use a local host URL');
const lines = readFileSync(opts.observations, 'utf8').split(/\r?\n/);
const hits = lines.flatMap(line => {
  const match = /^AUTOPLAY_HIT (\d+) \d+$/.exec(line);
  return match ? [Number(match[1])] : [];
});
const data = [];
let nextHit = 0;
for (const line of lines) {
  if (!line.startsWith('AUTOPLAY_RISK ')) continue;
  const [frame, projectile, contact] = line.split(' ').slice(1).map(Number);
  if (![frame, projectile, contact].every(Number.isFinite)) throw Error(`Malformed risk observation: ${line}`);
  while (hits[nextHit] <= frame) ++nextHit;
  // Keep nearby frames together so the same hit cannot appear in both splits.
  if (frame % 900 >= 880) continue;
  data.push(projectile, contact, Number(hits[nextHit] <= frame + 20), Number(Math.floor(frame / 900) % 5 === 4));
}
if (!data.length || !hits.length) throw Error('The recording needs risk observations and real hits');
const configs = [[100, 100, 220]];
for (const projectile of [50, 75, 100, 125, 150, 175, 200]) {
  for (const contact of [0, 35, 70, 100, 135, 170, 200]) {
    for (let threshold = 40; threshold <= 440; threshold += 25) configs.push([projectile, contact, threshold]);
  }
}
const {chromium} = await import(opts.playwright ? pathToFileURL(resolve(opts.playwright)).href : 'playwright');
const browser = await chromium.launch({headless: true, executablePath: opts.browser,
  args: ['--enable-unsafe-webgpu', '--enable-gpu', '--ignore-gpu-blocklist', '--use-angle=d3d11']});
let output;
try {
  const page = await browser.newPage();
  await page.goto(url.href);
  output = await page.evaluate(async ({data, configs}) => {
    const adapter = await navigator.gpu?.requestAdapter({powerPreference: 'high-performance'});
    if (!adapter || adapter.info.isFallbackAdapter) throw Error('A hardware WebGPU adapter is required');
    const device = await adapter.requestDevice();
    const upload = values => {
      const buffer = device.createBuffer({size: values.length * 4, usage: GPUBufferUsage.STORAGE | GPUBufferUsage.COPY_DST});
      device.queue.writeBuffer(buffer, 0, new Float32Array(values));
      return buffer;
    };
    const candidateData = upload(configs.flatMap(c => [...c, 0]));
    const observations = upload(data);
    const bytes = configs.length * 8 * 4;
    const result = device.createBuffer({size: bytes, usage: GPUBufferUsage.STORAGE | GPUBufferUsage.COPY_SRC});
    const copy = device.createBuffer({size: bytes, usage: GPUBufferUsage.COPY_DST | GPUBufferUsage.MAP_READ});
    const module = device.createShaderModule({code: `
      @group(0) @binding(0) var<storage,read> rows: array<vec4<f32>>;
      @group(0) @binding(1) var<storage,read> params: array<vec4<f32>>;
      @group(0) @binding(2) var<storage,read_write> scores: array<u32>;
      @compute @workgroup_size(64)
      fn main(@builtin(global_invocation_id) id: vec3<u32>) {
        let index = id.x;
        if (index >= arrayLength(&params)) { return; }
        let p = params[index];
        var counts: array<u32, 8>;
        for (var i = 0u; i < arrayLength(&rows); i += 1u) {
          let row = rows[i];
          let predicted = dot(row.xy, p.xy) >= p.z;
          let rowOffset = u32(row.w) * 4u + u32(row.z) * 2u + select(0u, 1u, predicted);
          counts[rowOffset] += 1u;
        }
        for (var j = 0u; j < 8u; j += 1u) { scores[index * 8u + j] = counts[j]; }
      }
    `});
    const pipeline = await device.createComputePipelineAsync({layout: 'auto', compute: {module, entryPoint: 'main'}});
    const group = device.createBindGroup({layout: pipeline.getBindGroupLayout(0), entries:
      [observations, candidateData, result].map((buffer, binding) => ({binding, resource: {buffer}}))});
    const encoder = device.createCommandEncoder();
    const pass = encoder.beginComputePass();
    pass.setPipeline(pipeline);
    pass.setBindGroup(0, group);
    pass.dispatchWorkgroups(Math.ceil(configs.length / 64));
    pass.end();
    encoder.copyBufferToBuffer(result, 0, copy, 0, bytes);
    device.queue.submit([encoder.finish()]);
    await copy.mapAsync(GPUMapMode.READ);
    return {gpu: {vendor: adapter.info.vendor, architecture: adapter.info.architecture},
      statistics: Array.from(new Uint32Array(copy.getMappedRange()))};
  }, {data, configs});
} finally {
  await browser.close();
}

function describe(index, split) {
  const offset = index * 8 + split * 4;
  const [tn, fp, fn, tp] = output.statistics.slice(offset, offset + 4);
  if (tp + fn === 0 || tn + fp === 0) throw Error('Each split needs both hits and safe observations');
  const recall = tp / (tp + fn), specificity = tn / (tn + fp);
  return {tp, fn, tn, fp, recall, specificity, score: recall * 0.65 + specificity * 0.35};
}
let winner = 0;
for (let i = 1; i < configs.length; ++i) {
  if (describe(i, 0).score > describe(winner, 0).score) winner = i;
}
const baseline = describe(0, 1), validation = describe(winner, 1);
const outcome = {gpu: output.gpu, optionsTried: configs.length, observations: data.length / 4,
  dodgeKnobs: validation.score > baseline.score ? configs[winner] : configs[0], baseline, validation, candidate: configs[winner]};
writeFileSync(opts.out, JSON.stringify(outcome, null, 2) + '\n', {flag: 'wx'});
console.log(JSON.stringify(outcome));
