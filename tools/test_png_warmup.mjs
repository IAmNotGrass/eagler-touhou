// node tools/test_png_warmup.mjs — no game files, Wasm build or GPU required.
import assert from 'node:assert/strict';
import {pathHash} from '../web/packages.mjs';
import {warmPngs} from '../web/png-warmup.mjs';

const mockFiles=new Map();
const key=name=>parseInt(pathHash('data/resource/face_15per/'+name+'/neutral.png'),16);
const core={FS:{
  stat(path){
    const bytes=mockFiles.get(path);
    if(!bytes)throw Error('not mounted');
    return {size:bytes.length};
  },
  readFile:path=>mockFiles.get(path).slice(),
}};
function png(name,w,h){
  const path='/assets/'+pathHash('data/resource/face_15per/'+name+'/neutral.png');
  const bytes=new Uint8Array(33),view=new DataView(bytes.buffer);
  [0x89504e47,0x0d0a1a0a,13,0x49484452,w,h].forEach((word,i)=>view.setUint32(i*4,word));
  mockFiles.set(path,bytes);
}
png('reimu',2,1);
png('marisa',1,2);
png('kanako',2048,2048);  // Too large for speculative decode.

const workers=[];
const timers=[];
const saved={Worker:globalThis.Worker,setTimeout:globalThis.setTimeout};
try{
  globalThis.setTimeout=fn=>{timers.push(fn);return undefined;};
  globalThis.Worker=class {
    constructor(){workers.push(this);}
    postMessage(job){this.job=job;}
    terminate(){this.closed=true;}
  };
  warmPngs(core);
  const worker=workers[0],cache=core.th175Png;
  assert.equal(worker.job.width,2);
  assert.equal(cache.ready(key('reimu')),false); // Demand won the race.
  worker.onmessage({data:new Uint8Array(8)});
  assert.equal(cache.ready(key('reimu')),false);
  assert.equal(worker.job.height,2);
  const rgba=Uint8Array.of(1,2,3,0,4,5,6,255);
  worker.onmessage({data:rgba});
  assert.ok(worker.closed);
  assert.equal(core.th175PngStats.decoded,1);
  assert.ok(cache.ready(key('marisa')));
  const heap=new Uint8Array(12);
  assert.equal(cache.take(key('marisa'),2,1,2,heap),false);
  assert.ok(cache.take(key('marisa'),1,2,2,heap));
  assert.deepEqual(heap.slice(2,10),rgba);
  assert.equal(cache.ready(key('marisa')),false);
  assert.equal(core.th175PngStats.bytes,0);
  timers[0]();
  await Promise.resolve(); // An expired hint must not start another worker.
  assert.equal(workers.length,1);
  assert.equal(core.th175Png,undefined);
  // Select an actor with an opening map. Reject a non-local filename, a
  // truncated strip and a texture whose frame count differs from the hint.
  const mount=(path,bytes)=>mockFiles.set('/assets/'+pathHash(path),bytes);
  const encode=s=>new TextEncoder().encode(s);
  mount('data/event/script/reimu_stage1.nut',encode('stage_woods'));
  mount('data/sprite/stage_woods/.index',encode('../skip.gif,32\nfirst.gif,32\nsecond.gif,32\n'));
  const gif=new Uint8Array(35);
  gif.set(encode('GIF89a'));gif[6]=2;gif[8]=1;
  for(const n of ['../skip','first','second'])mount('data/sprite/stage_woods/'+n+'.gif',gif);
  warmPngs(core);
  const gifCache=core.th175Png;
  gifCache.ready(key('reimu'));
  await Promise.resolve();
  const stageWorker=workers.at(-1);
  stageWorker.onmessage({data:null}); // In-flight portrait.
  assert.equal(stageWorker.job.gif,true);
  assert.equal(stageWorker.job.capacity,2097152);
  stageWorker.onmessage({data:new Uint8Array(11)});
  assert.equal(gifCache.ready(parseInt(pathHash('data/sprite/stage_woods/first.gif'),16)),false);
  const strip=Uint8Array.from({length:16},(_,i)=>i);
  stageWorker.onmessage({data:strip});
  const second=parseInt(pathHash('data/sprite/stage_woods/second.gif'),16);
  assert.ok(gifCache.ready(second));
  const pixels=new Uint8Array(16);
  assert.equal(gifCache.take(second,2,1,0,pixels),false);
  assert.equal(gifCache.take(second,2,2,0,pixels),true);
  assert.deepEqual(pixels,strip);
  assert.equal(core.th175PngStats.gifHits,1);
  timers[1]();
  globalThis.Worker=class {constructor(){throw Error('worker unavailable');}};
  warmPngs(core);
  assert.equal(core.th175Png,undefined);
  console.log('PNG warmup: race, size limit, pixel transfer, expiry and fallback passed');
}finally{
  Object.assign(globalThis,saved);
}
