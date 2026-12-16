// The game inside the eagler-touhou launcher (launcher/docs/GAME_ADAPTER_CONTRACT.md there):
// protocol eagler-touhou/1 to the parent page, the player's game.exe, data.cga and data.cgb
// as original-file resources, saves in /savesth175. The game itself starts as on the
// standalone page (shell.mjs): the packages are decrypted in a worker into /assets.
import createTh175 from './th175.mjs';
import {warmPngs} from './png-warmup.mjs';
import {prepareAudio} from './audio-output.mjs';
import {prepareShaderRuntime} from './shader-runtime.mjs';
import {launcherInput} from './launcher-input.mjs';

const game='th175',protocol='eagler-touhou/1',query=new URLSearchParams(location.search);
const epoch=Number(query.get('runtimeEpoch')),validEpoch=Number.isSafeInteger(epoch)&&epoch>0;
const saveRoot='/savesth175',saveFiles=['save.dat','system.dat'],originalNames=['game.exe','data.cga','data.cgb'];
const build=/*TH175_EAGLER_BUILD*/{version:'development',completeGame:true};
const canvas=document.querySelector('#canvas'),loading=document.querySelector('#loading'),panel=document.querySelector('#error');
const originals=new Map(),input=launcherInput(key);
let core=null,launched=false,stopping=false,failed=false,firstFrame=false,suspended=false,music='none',options={},commands=Promise.resolve(),health=0;

const emit=(event,fields={})=>parent.postMessage({protocol,game,epoch,...(event?{event}:{}),...fields},location.origin);
const sync=populate=>new Promise((resolve,reject)=>core.FS.syncfs(populate,error=>error?reject(error):resolve()));
function fatal(e){
  if(failed)return;failed=true;clearInterval(health);
  const message=e?.message||String(e);
  input.clear();
  try{core?._th175_pause(1);}catch{}
  console.error('TH175 runtime failure',e);
  panel.textContent=message;loading.textContent='';
  emit('error',{error:message,stack:String(e?.stack||'').slice(0,32768)});
}

// Original files: the launcher hands each one over as a same-origin URL. They stay Blobs
// (outside the Wasm heap) until the worker decrypts them into /assets at launch.
async function resource(r){
  const name=/^\/(game\.exe|data\.cga|data\.cgb)$/i.exec(r?.path??'')?.[1]?.toLowerCase();
  if(!name)throw Error('Unsupported TH175 resource path: '+r?.path);
  const url=new URL(r.url,location.href);
  if(url.origin!==location.origin||!['http:','https:','blob:'].includes(url.protocol))throw Error('Invalid resource origin');
  const response=await fetch(url);if(!response.ok)throw Error('TH175 resource HTTP '+response.status);
  const blob=await response.blob(),expected=r.bytes??r.size;
  if(!blob.size||(expected!=null&&blob.size!==expected))throw Error('Invalid TH175 resource size: '+name);
  originals.set(name,new File([blob],name));
}
async function importOriginals(){
  core.FS.mkdirTree('/assets');const hashes=[];
  const worker=new Worker(new URL('./package-worker.mjs',import.meta.url),{type:'module'});
  try{
    core.th175Import=await new Promise((resolve,reject)=>{
      worker.onerror=event=>reject(Error(event.message||'TH175 package worker failed'));
      worker.onmessage=({data})=>{
        try{
          if(data.type==='batch'){
            const assets=core.th175Assets??=new Map();
            for(const row of data.entries){
              const path='/assets/'+row.hash;
              core.FS.writeFile(path,row.bytes,{canOwn:true});
              assets.set(parseInt(row.hash,16),row.bytes);
              hashes.push(row.hash);
            }
            worker.postMessage({type:'ack'});
          }else if(data.type==='progress'){
            loading.textContent='正在准备游戏数据… '+Math.floor(data.loadedBytes/data.totalBytes*100)+'%';
            emit('transfer',{mode:'runtime',loaded:data.loadedBytes,total:data.totalBytes});
          }
          else if(data.type==='done')resolve(data.result);
          else if(data.type==='error')reject(Error(data.error));
        }catch(error){reject(error);}
      };
      worker.postMessage({type:'import',files:originalNames.map(name=>originals.get(name))});
    });
  }finally{worker.terminate();}
  core.FS.writeFile('/mount.tsv',hashes.sort().map(hash=>hash+'\t/assets/'+hash+'\n').join(''));
}

// Keys the launcher forwards while it owns the focus reach SDL as the page's own keys do.
const keyNames={Space:' ',Enter:'Enter',Escape:'Escape',Backspace:'Backspace',Tab:'Tab',ShiftLeft:'Shift',ShiftRight:'Shift',ControlLeft:'Control',ControlRight:'Control',AltLeft:'Alt',AltRight:'Alt',ArrowUp:'ArrowUp',ArrowDown:'ArrowDown',ArrowLeft:'ArrowLeft',ArrowRight:'ArrowRight'};
function key(code,down){
  const name=keyNames[code]??(/^Key[A-Z]$/.test(code)?code.slice(3).toLowerCase():/^Digit[0-9]$/.test(code)?code.slice(5):code);
  window.dispatchEvent(new KeyboardEvent(down?'keydown':'keyup',{code,key:name,bubbles:true,cancelable:true}));
}

function userPath(value){
  if(typeof value!=='string')throw Error('Invalid save path');
  const path=value.replace(/^\/savesth175\//,'').replace(/^\//,'');
  if(!saveFiles.includes(path))throw Error('Invalid save path');
  return path;
}
async function stop(status='success'){
  if(stopping||!launched)return;stopping=true;clearInterval(health);
  try{core._th175_pause(1);input.clear();await sync(false);launched=false;emit('exit',{code:0,status});}
  finally{stopping=false;}
}
function watch(){
  let frames=0,last=performance.now(),gap=0,previous=last;
  const tick=time=>{gap=Math.max(gap,time-previous);previous=time;if(launched)requestAnimationFrame(tick);};
  requestAnimationFrame(tick);
  health=setInterval(()=>{
    const state=core.th175Status;if(!state)return;
    if(state.phase==='failed'){fatal(Error(state.error||'TH175 stopped'));return;}
    if(!firstFrame&&state.frames>=1){firstFrame=true;loading.textContent='';emit('first-frame');}
    if(state.phase==='stopped'){void stop().catch(fatal);return;}
    const now=performance.now(),seconds=(now-last)/1000;
    emit('frame-health',{fps:(state.frames-frames)/seconds,simulationFps:(state.frames-frames)/seconds,maxGapMs:gap});
    const audio=core.SDL3?.audioContext;
    emit('audio-health',{backend:core.th175Audio?'worklet':'script',minQueuedMs:core.th175Audio?.takeLowQueuedMs()??undefined,ready:!!audio,suspended:audio?.state!=='running',musicEnabled:music!=='none',outputLatencyMs:audio?.outputLatency!=null?audio.outputLatency*1000:undefined});
    frames=state.frames;last=now;gap=0;
    if(core.th175SaveDirty){core.th175SaveDirty=false;void sync(false).catch(error=>{core.th175SaveDirty=true;console.error('SAVE_SYNC_ERROR',error);});}
  },1000);
}

function handleInput(m){
  const active=launched&&!stopping&&!failed&&!suspended&&!document.hidden;
  switch(m.command){
  case 'keyboard':if(active)input.keyboard(m.code,m.down===true);break;
  case 'keyboard-clear':input.clearKeyboard();break;
  case 'touch-cancel':input.cancelTouch();break;
  case 'touch-controls':if(active&&options.touchEnabled!==false)input.controls(m);break;
  case 'direct-touch':if(active&&options.touchEnabled!==false)input.direct(m);break;
  default:return false;
  }
  return true;
}
// Only unacknowledged input can skip the async resource/save command queue.
if(validEpoch&&parent!==window)window.__eaglerDirectInputBridge=Object.freeze({
  schema:'eagler-touhou/direct-input/1',protocol,game,epoch,origin:location.origin,
  submit(m){
    if(m?.protocol!==protocol||m.game!==game||m.epoch!==epoch||m.request!=null||!launched)return false;
    return handleInput(m);
  },
});

async function command(m){
  if(handleInput(m))return {};
  switch(m.command){
  case 'configure':
    if(launched)throw Error('Cannot configure a running game');
    if(!['ogg','none'].includes(m.music))throw Error('Unsupported TH175 music mode');
    music=m.music;options={...(m.options||{})};
    input.controls({touchSensitivity:options.touchSensitivity});
    for(const r of [...(m.sharedResources||[]),...(m.runtimeResources||[]),...(m.resources||[])])await resource(r);
    return {};
  case 'resources':for(const r of m.resources||[])await resource(r);return {};
  case 'launch':{
    if(launched)return {};
    const missing=originalNames.filter(name=>!originals.has(name));
    if(missing.length)throw Error('TH175 original files are missing: '+missing.join(', '));
    loading.textContent='正在准备游戏数据…';await importOriginals();
    loading.textContent='正在准备图形编译器…';await prepareShaderRuntime(core);
    core._th175_mute_bgm(music==='none'?1:0);core._th175_pause(0);
    loading.textContent='正在启动…';canvas.focus();
    const args=['/mount.tsv','lib/script/boot.nut','--sdl','--invoke-main','--show-window','--frames','4294967295','--shader-map','/shaders.tsv','--user-data',saveRoot];
    // Development: with localStorage "th175.recordInput" set to "1", the session writes the keys
    // the game reads to /record/input.txt (the format of tools/run_recorder.py --input) and keeps
    // the saves it started from in /record/saves, so it can be played on the original.
    if(localStorage.getItem('th175.recordInput')==='1'){
      core.FS.mkdirTree('/record/saves');
      for(const name of saveFiles){const path=saveRoot+'/'+name;if(core.FS.analyzePath(path).exists)core.FS.writeFile('/record/saves/'+name,core.FS.readFile(path));}
      args.push('--record-input','/record/input.txt');
    }
    // Development: localStorage "th175.playReplay" holding a .rpy or .th175r (base64) plays it instead,
    // to its last frame, with the starting saves it carries (as the standalone page's --play).
    const replay=localStorage.getItem('th175.playReplay');
    if(replay){core.FS.writeFile('/replay.th175r',Uint8Array.from(atob(replay),c=>c.charCodeAt(0)));args.splice(args.indexOf('--frames'),2,'--play','/replay.th175r');}
    warmPngs(core);
    core.callMain(args);
    if(!core.th175Status)throw Error('TH175 did not enter its frame loop');
    launched=true;firstFrame=false;
    emit('runtime-info',{renderer:'SDL3 / WebGL2 / C++',architecture:'wasm32-webgl2',...build});
    watch();return {};
  }
  case 'exit':await stop();return {};
  case 'sync':if(launched)await sync(false);return {};
  case 'list':{
    const files=[];
    for(const name of saveFiles){const path=saveRoot+'/'+name;if(core.FS.analyzePath(path).exists)files.push({path:name,size:core.FS.stat(path).size});}
    return {files};
  }
  case 'read':return {bytes:Array.from(core.FS.readFile(saveRoot+'/'+userPath(m.path)))};
  case 'write':{
    if(launched)throw Error('Exit the game before importing saves');
    const path=userPath(m.path),bytes=new Uint8Array(m.bytes||[]);
    if(!bytes.length||bytes.length>16*1024*1024)throw Error('Invalid save size');
    core.FS.writeFile(saveRoot+'/'+path,bytes);await sync(false);return {};
  }
  case 'remove':if(launched)throw Error('Exit the game before removing saves');core.FS.unlink(saveRoot+'/'+userPath(m.path));await sync(false);return {};
  default:throw Error('Unsupported Runtime command');
}}
window.addEventListener('message',event=>{
  const m=event.data;
  if(event.source!==parent||event.origin!==location.origin||m?.protocol!==protocol||m.game!==game||!validEpoch||m.epoch!==epoch||typeof m.command!=='string')return;
  commands=commands.then(async()=>{
    if(await initialized===false)return;
    try{const result=await command(m);if(typeof m.request==='string')emit(undefined,{request:m.request,ok:true,...result});}
    catch(e){if(typeof m.request==='string')emit(undefined,{request:m.request,ok:false,error:String(e?.message||e)});else fatal(e);}
  }).catch(fatal);
});
window.addEventListener('blur',input.clear);
window.addEventListener('pagehide',event=>{if(!event.persisted)core?.th175Audio?.close();suspended=true;input.clear();try{core?._th175_pause(1);}catch{}if(core)void sync(false).catch(()=>{});});
window.addEventListener('pageshow',event=>{
  if(!event.persisted||!suspended)return;
  suspended=false;
  if(launched&&!failed&&!stopping)core._th175_pause(0);
});
document.addEventListener('visibilitychange',()=>{if(document.hidden)input.clear();const audio=core?.SDL3?.audioContext;if(!audio)return;void (document.hidden?audio.suspend():audio.resume()).catch(()=>{});});
for(const type of ['pointerdown','keydown'])window.addEventListener(type,()=>{canvas.focus();void core?.SDL3?.audioContext?.resume().catch(()=>{});},{capture:true});
canvas.addEventListener('webglcontextlost',event=>{event.preventDefault();fatal(Error('WebGL context lost; restart the game.'));});
const initialized=(async()=>{
  if(!validEpoch||parent===window)throw Error('Launch TH175 through eagler-touhou');
  const audioContext=parent.__touhouAudioContext??new AudioContext({sampleRate:48000});
  core=await createTh175({canvas,noInitialRun:true,SDL3:{audioContext},print:line=>console.log(line),printErr:line=>console.error(line),
    onAbort:message=>{if(core)core.th175Status={...(core.th175Status||{}),phase:'failed',error:String(message)};}});
  window.th175Module=core;core.th175Audio=await prepareAudio(audioContext);
  core.FS.mkdirTree(saveRoot);core.FS.mount(core.IDBFS,{},saveRoot);await sync(true);
  emit('ready',{saveRoot});
})().catch(e=>{fatal(e);return false;});
