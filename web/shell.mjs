import createTh175 from './th175.mjs';
import {prepareShaderRuntime} from './shader-runtime.mjs';
const canvas=document.querySelector('#canvas'),button=document.querySelector('#start'),status=document.querySelector('#status');
const configureOracle=typeof window.th175ConfigureOracle==='function'?window.th175ConfigureOracle:null;
let core,loading=false,saving=false;
const sync=populate=>new Promise((resolve,reject)=>core.FS.syncfs(populate,error=>error?reject(error):resolve()));
async function loadAssets(){
  const response=await fetch('./assets.json');if(!response.ok)throw Error('本机游戏资源清单未准备');
  const manifest=await response.json();if(manifest.schema!=='th175/private-browser-assets/1')throw Error('资源清单格式不符');
  let cursor=0,loaded=0;
  await Promise.all(Array.from({length:6},async()=>{while(cursor<manifest.files.length){
    const file=manifest.files[cursor++];if(!/^\/(?:assets|shaders)\/[a-f0-9]{8}(?:\.frag)?$|^\/(?:mount|shaders)\.tsv$/.test(file.path))throw Error('资源路径无效');
    const response=await fetch(file.url);if(!response.ok)throw Error('无法读取本机资源 '+response.status);
    const bytes=new Uint8Array(await response.arrayBuffer());if(bytes.length!==file.bytes)throw Error('资源大小不符');
    const hash=Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',bytes)),n=>n.toString(16).padStart(2,'0')).join('');
    if(hash!==file.sha256)throw Error('资源校验失败');
    core.FS.mkdirTree(file.path.slice(0,file.path.lastIndexOf('/'))||'/');core.FS.writeFile(file.path,bytes,{canOwn:true});
    loaded+=bytes.length;status.textContent='准备资源 '+Math.floor(loaded/manifest.totalBytes*100)+'%';
  }}));
}
async function loadSelectedPackages(files){
  core.FS.mkdirTree('/assets');const hashes=[];
  const worker=new Worker(new URL('./package-worker.mjs',import.meta.url),{type:'module'});
  try{
    core.th175Import=await new Promise((resolve,reject)=>{
      worker.onerror=event=>reject(Error(event.message||'资源导入 Worker 失败'));
      worker.onmessage=({data})=>{
        try{
          if(data.type==='batch'){
            for(const row of data.entries){core.FS.writeFile('/assets/'+row.hash,row.bytes,{canOwn:true});hashes.push(row.hash);}
            worker.postMessage({type:'ack'});
          }else if(data.type==='progress')status.textContent='导入原版资源 '+Math.floor(data.loadedBytes/data.totalBytes*100)+'%';
          else if(data.type==='done')resolve(data.result);
          else if(data.type==='error')reject(Error(data.error));
        }catch(error){reject(error);}
      };
      status.textContent='正在检查三个原版资源包…';
      worker.postMessage({type:'import',files:Array.from(files)});
    });
  }finally{worker.terminate();}
  core.FS.writeFile('/mount.tsv',hashes.sort().map(hash=>hash+'\t/assets/'+hash+'\n').join(''));
  console.log('LOCAL_PACKAGE_IMPORT '+JSON.stringify(core.th175Import));
  status.textContent='正在准备图形编译器…';await prepareShaderRuntime(core);
}
const picker=document.querySelector('#packages');
const configuration=await (await fetch('./runtime-config.json')).json();
if(!configuration.localAssets){status.textContent='请选择三个原版文件';button.disabled=true;}
picker.addEventListener('change',()=>{button.disabled=!configuration.localAssets&&picker.files.length!==3;status.textContent=picker.files.length?'已选择 '+picker.files.length+' 个原版文件，点击打开标题开始导入':'使用本机准备的游戏资源';});
button.addEventListener('click',async()=>{
  if(loading || core)return;loading=true;button.disabled=true;picker.disabled=true;
  try{
    const audioContext=new AudioContext({sampleRate:48000});await audioContext.resume();
    const options={canvas,noInitialRun:true,SDL3:{audioContext},print:line=>console.log(line),printErr:line=>console.error(line),onAbort:message=>{if(core)core.th175Status={...(core.th175Status||{}),phase:'failed',error:String(message)};status.textContent='运行停止：'+message;}};
    if(new URL(location.href).searchParams.has('traceImports'))options.instantiateWasm=(imports,receive)=>{
      for(const table of Object.values(imports))for(const [name,fn] of Object.entries(table))if(typeof fn==='function')table[name]=(...args)=>{try{return fn(...args);}catch(error){if(error!=='unwind')console.error('WASM_IMPORT_ERROR',name,error);throw error;}};
      WebAssembly.instantiateStreaming(fetch('./th175.wasm'),imports).then(({instance,module})=>receive(instance,module)).catch(console.error);return {};
    };
    core=await createTh175(options);
    window.th175Module=core;core.FS.mkdirTree('/userdata');
    if(!configureOracle){core.FS.mount(core.IDBFS,{},'/userdata');await sync(true);}
    if(picker.files.length)await loadSelectedPackages(picker.files);else await loadAssets();status.textContent='正在启动…';canvas.focus();
    const args=['/mount.tsv','lib/script/boot.nut','--sdl','--invoke-main','--show-window','--frames','4294967295','--shader-map','/shaders.tsv','--user-data','/userdata'];
    core.callMain(configureOracle?configureOracle(core,args):args);
    if(!core.th175Status)throw Error('游戏未进入帧循环');
    button.hidden=true;document.querySelector('#import').hidden=true;
  }catch(error){console.error(error);status.textContent='启动失败：'+error.message;button.textContent='请刷新后重试';}
  finally{loading=false;}
});
canvas.addEventListener('pointerdown',()=>{canvas.focus();void core?.SDL3?.audioContext?.resume();});
window.addEventListener('keydown',event=>{if(document.activeElement===canvas && ['ArrowUp','ArrowDown','ArrowLeft','ArrowRight','Space'].includes(event.code))event.preventDefault();});
setInterval(async()=>{
  if(!core || loading)return;
  const state=core.th175Status;
  if(state?.phase==='failed')status.textContent='运行停止：'+state.error;
  else if(state?.phase==='running')status.textContent=state.frames<1500?'正在播放启动画面…':'游戏运行中';
  if(!configureOracle && core.th175SaveDirty && !saving){saving=true;core.th175SaveDirty=false;try{await sync(false);}catch(error){core.th175SaveDirty=true;console.error('SAVE_SYNC_ERROR',error);}finally{saving=false;}}
},250);

document.addEventListener('visibilitychange',()=>{const audio=core?.SDL3?.audioContext;if(!audio)return;const change=document.hidden?audio.suspend():audio.resume();void change.catch(console.error);});
