// Idle work only: never hold up a script or allocate a game resource early.
// The files are the same immutable MEMFS entries that the host will open.
import {pathHash} from './packages.mjs';

const roles=['reimu','marisa','kanako','murasa','yorigami_js','flandre','toutetu'];
const menu=[
  ...roles.flatMap(name=>['neutral','motivated'].map(pose=>'face_15per/'+name+'/'+pose)),
  ...['bg_sample','bg_pattern2','bg_grad','menu_bgmask','bg_pattern','menu_caption_font',
    'menu_bg_01','frame_bg_mini','frame_bg_mini_g1','frame_bg_mini_g2'].map(name=>'menu_frame/'+name),
  'char_select/bg2','burn_noise1','burn_noise2','fog','noise_512x512',
].map(path=>'data/resource/'+path+'.png');
const keyOf=path=>parseInt(pathHash(path),16);
const faces=new Map(roles.map(name=>[keyOf('data/resource/face_15per/'+name+'/neutral.png'),name]));
const maxReady=28*1024*1024;

export function warmPngs(core){
  if(typeof Worker==='undefined')return;
  const cache=new Map(), seen=new Set();
  const stats=core.th175PngStats={hits:0,bytes:0,peak:0,decoded:0};
  let worker, active, selected=false, closed=false, timer;
  let queue=menu.slice();
  function stop(){
    closed=true;
    worker?.terminate();
    clearTimeout(timer);
    cache.clear();queue=[];stats.bytes=0;
    delete core.th175Png;
  }
  function read(path){
    try{
      const name='/assets/'+pathHash(path);
      if(core.FS.stat(name).size<=2048*1024)return core.FS.readFile(name);
    }catch{} // Optional, missing or private partial mount.
  }
  function pump(){
    if(closed || active)return;
    try{
      while(queue.length){
        const path=queue.shift(), key=keyOf(path);
        if(seen.has(key))continue;
        const bytes=read(path);
        if(!bytes || bytes.length<33)continue;
        const view=new DataView(bytes.buffer,bytes.byteOffset,bytes.byteLength);
        if(view.getUint32(0)!==0x89504e47 || view.getUint32(4)!==0x0d0a1a0a ||
           view.getUint32(8)!==13 || view.getUint32(12)!==0x49484452)continue;
        const width=view.getUint32(16),height=view.getUint32(20);
        // The worker also needs decoder scratch, input and an SDL surface.
        if(!width || !height || width>2048 || height>2048 || width*height>1536*1024 ||
           stats.bytes+width*height*4>maxReady)continue;
        if(!worker){
          worker=new Worker(new URL('./png-worker.mjs',import.meta.url),{type:'module'});
          worker.onerror=worker.onmessageerror=stop;
          worker.onmessage=({data})=>{
            if(closed || data===false){stop();return;}
            const job=active;active=null;
            if(!seen.has(job.key) && data instanceof Uint8Array && data.length===job.width*job.height*4){
              cache.set(job.key,{...job,data});
              stats.decoded++;stats.bytes+=data.length;
              stats.peak=Math.max(stats.peak,stats.bytes);
            }
            pump();
          };
        }
        active={key,width,height};
        worker.postMessage({bytes,width,height},[bytes.buffer]);
        return;
      }
      worker?.terminate();worker=null;
    }catch{stop();}
  }
  function story(role){
    if(closed)return;
    // The first neutral portrait requested is a hint about the initial cursor.
    // Read only a name from the mounted opening script, never evaluate it.
    const script=read('data/event/script/'+role+'_stage1.nut');
    const names=script?new TextDecoder().decode(script.subarray(0,16384)).match(/[a-z_]{3,32}/g):null;
    const opponent=Array.from(new Set(names)).slice(0,128).find(n=>{
      if(n===role)return false;
      try{return core.FS.stat('/assets/'+pathHash('data/sprite/'+n+'/cross_r.png')).size>0;}
      catch{return false;}
    });
    queue=['data/sprite/player_'+role+'/cross.png'];
    if(opponent)queue.push('data/sprite/'+opponent+'/cross_r.png','data/sprite/'+opponent+'/spell_cut.png');
    for(let i=1;i<=12;i++){
      const name=String(i).padStart(2,'0');
      queue.push('data/event/pic/'+role+'/'+name+'.png');
      if(opponent)queue.push('data/event/pic/'+opponent+'/'+name+'_r.png');
    }
    pump();
  }
  core.th175Png={
    ready(key){
      seen.add(key);
      if(!selected && faces.has(key)){
        selected=true;
        queueMicrotask(()=>story(faces.get(key)));
      }
      return cache.has(key);
    },
    take(key,width,height,ptr,heap){
      const job=cache.get(key);
      if(!job || job.width!==width || job.height!==height)return false;
      heap.set(job.data,ptr);
      cache.delete(key);
      stats.bytes-=job.data.length;stats.hits++;
      return true;
    },
  };
  timer=setTimeout(stop,120000);
  pump();
}
