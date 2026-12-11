#!/usr/bin/env node
// Browser acceptance of the Wasm host with prepared assets or selected packages.
import {shaderGpuChecks} from './web_shader_gpu.mjs';
import {mkdir,writeFile} from 'node:fs/promises';
import {appendFileSync,writeFileSync} from 'node:fs';
import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';
const args=process.argv.slice(2),option=(key,fallback)=>{const i=args.indexOf(key);return i<0?fallback:args[i+1];};
const modulePath=option('--playwright',process.env.TH175_PLAYWRIGHT_MODULE),browserPath=option('--browser',process.env.TH175_BROWSER);
const {chromium}=await import(modulePath?pathToFileURL(resolve(modulePath)).href:'playwright');
const output=resolve(option('--work',new URL('../work/web-tests',import.meta.url).pathname));await mkdir(output,{recursive:true});
const logs=[],errors=[];writeFileSync(resolve(output,'live.log'),'');
const browser=await chromium.launch({headless:true,...(browserPath?{executablePath:browserPath}:{}),args:['--no-sandbox','--enable-unsafe-swiftshader','--use-angle=swiftshader']});
const context=await browser.newContext({viewport:{width:1340,height:850}}),page=await context.newPage();
page.on('console',message=>{const line=message.type()+': '+message.text();logs.push(line);appendFileSync(resolve(output,'live.log'),line+'\n');});page.on('pageerror',error=>errors.push(String(error)));
let report;
try{
  await page.goto(option('--url','http://127.0.0.1:8175/'));
  const gpu=await page.evaluate(async()=>{const {default:create}=await import('./canvas-checks.mjs');const lines=[];const module=await create({canvas:document.querySelector('canvas'),noInitialRun:true,print:s=>lines.push(s),printErr:s=>lines.push(s)});const code=module.callMain([]);return {code,lines};});
  if(gpu.code!==0 || !gpu.lines.some(s=>s.includes('CANVAS_PLOT_GPU cases=29')))throw Error('WebGL pixel checks failed: '+JSON.stringify(gpu));
  await writeFile(resolve(output,'gpu.log'),gpu.lines.join('\n')+'\n');
  await page.reload();
  const importDirectory=option('--import-dir',null);let forbiddenRequests=0;
  if(importDirectory){
    await page.route(/\/(?:assets\/|shaders\/|shader-assets\.json|assets\.json|mount\.tsv|shaders\.tsv)/,route=>{forbiddenRequests++;return route.abort();});
    await page.locator('#packages').setInputFiles(['data.cgb','game.exe','data.cga'].map(name=>resolve(importDirectory,name)));
  }
  await page.getByRole('button',{name:'打开标题'}).click();
  await page.waitForFunction(()=>window.th175Module?.th175Status?.phase==='failed' || window.th175Module?.th175Status?.frames>=1800 || /^(启动失败|运行停止)/.test(document.querySelector('#status').textContent),{},{timeout:240000});
  const startup=await page.evaluate(()=>({status:window.th175Module?.th175Status,message:document.querySelector('#status').textContent}));
  if(!startup.status || startup.status.phase==='failed')throw Error(startup.status?.error||startup.message);
  report=await page.evaluate(()=>({status:window.th175Module.th175Status,webgl2:!!document.querySelector('canvas').getContext('webgl2'),audio:window.th175Module.SDL3?.audioContext?.state,saveBytes:window.th175Module.FS.stat('/userdata/save.dat').size}));
  report.imported=await page.evaluate(()=>window.th175Module.th175Import||null);
  if(importDirectory && (forbiddenRequests||report.imported?.entries!==6212||report.imported?.totalBytes!==367456503||report.imported?.shaderChecks!==0))throw Error('Local package import acceptance failed');
  report.shaderStats=await page.evaluate(()=>window.th175Module.th175ShaderStats||null);
  let shaderSources=null;
  if(importDirectory){
    if(report.shaderStats?.converted!==44||report.shaderStats?.layoutVerified!==44||report.shaderStats?.syntaxVerified!==44)throw Error('Browser shader conversion acceptance failed');
    shaderSources=await page.evaluate(()=>window.th175Module.th175ShaderStats.files.map(file=>({...file,source:window.th175Module.FS.readFile(file.target,{encoding:'utf8'})})));
  }
  if(report.status.phase==='failed')throw Error(report.status.error);
  if(!report.webgl2 || report.audio!=='running' || report.status.vmstate!==2 || report.saveBytes<=0)throw Error('Browser title acceptance failed');
  await page.locator('canvas').screenshot({path:resolve(output,'title.png')});
  await page.screenshot({path:resolve(output,'title-page.png')});
  // SDL's ScriptProcessorNode output, read in its own callback: an AnalyserNode hung off it
  // without a path to the destination is never pulled by Chrome and reads silence.
  report.audioRms=await page.evaluate(async()=>{const node=window.th175Module.SDL3.audio_playback.scriptProcessorNode,sdl=node.onaudioprocess;let peak=0;node.onaudioprocess=event=>{sdl.call(node,event);for(let c=0;c<event.outputBuffer.numberOfChannels;c++){const data=event.outputBuffer.getChannelData(c);peak=Math.max(peak,Math.sqrt(data.reduce((sum,x)=>sum+x*x,0)/data.length));}};try{await new Promise(r=>setTimeout(r,400));}finally{node.onaudioprocess=sdl;}return peak;});
  if(!(report.audioRms>0.00001))throw Error('Title BGM produced no audio samples');
  const before=report.status.frames;await page.locator('canvas').click();await page.keyboard.down('z');await page.waitForTimeout(90);await page.keyboard.up('z');await page.waitForTimeout(700);
  report.afterInput=await page.evaluate(()=>window.th175Module.th175Status);
  if(report.afterInput.phase!=='running' || report.afterInput.frames<=before)throw Error('Frame/input continuation failed');
  await page.locator('canvas').screenshot({path:resolve(output,'after-input.png')});
  if(args.includes('--story')){
    for(const label of ['difficulty','character-select']){
      const before=await page.evaluate(()=>window.th175Module.th175Status.frames);
      await page.keyboard.down('z');await page.waitForTimeout(90);await page.keyboard.up('z');
      await page.waitForFunction(before=>window.th175Module.th175Status.phase==='failed'||window.th175Module.th175Status.frames>=before+120,before,{timeout:60000});
      report.storySelection=await page.evaluate(()=>window.th175Module.th175Status);
      if(report.storySelection.phase!=='running')throw Error(report.storySelection.error||'Story selection stopped');
      await page.screenshot({path:resolve(output,label+'.png')});
    }
    // Character selection is a thread pushed by menu_frame; current_label can
    // legitimately be empty. Verify the original thread and its resource loads.
    if(!logs.some(line=>line.includes('new thread -> story_select'))||report.storySelection.resources<410)throw Error('Original character selection thread was not reached');
    report.storyInteractions=[];
    for(const [key,label,expected] of [['ArrowRight','marisa','data/resource/face_15per/marisa/neutral.png'],['ArrowLeft','reimu','data/resource/face_15per/reimu/neutral.png'],['x','return-title','next scene -> title']]){
      const before=await page.evaluate(()=>window.th175Module.th175Status.frames),logStart=logs.length;
      await page.keyboard.down(key);await page.waitForTimeout(90);await page.keyboard.up(key);
      await page.waitForFunction(before=>window.th175Module.th175Status.phase==='failed'||window.th175Module.th175Status.frames>=before+240,before,{timeout:60000});
      const state=await page.evaluate(()=>window.th175Module.th175Status);
      if(state.phase!=='running'||!logs.slice(logStart).some(line=>line.includes(expected)))throw Error('Story interaction failed: '+label);
      report.storyInteractions.push({key,label,status:state});
      await page.screenshot({path:resolve(output,label+'.png')});
    }
  }
  if(args.includes('--tutorial')){
    if(!args.includes('--story'))throw Error('--tutorial requires --story to verify menu interactions first');
    const logStart=logs.length;
    for(let i=0;i<4;++i){
      const before=await page.evaluate(()=>window.th175Module.th175Status.frames);
      await page.keyboard.down('z');await page.waitForTimeout(90);await page.keyboard.up('z');
      await page.waitForFunction(before=>window.th175Module.th175Status.phase==='failed'||window.th175Module.th175Status.frames>=before+120,before,{timeout:60000});
      const state=await page.evaluate(()=>window.th175Module.th175Status);if(state.phase==='failed')break;
    }
    const tutorialLogs=logs.slice(logStart),firstError=tutorialLogs.find(line=>line.includes('AN ERROR HAS OCCURED'));
    report.tutorial={completeGame:false,status:await page.evaluate(()=>window.th175Module.th175Status),spawned: tutorialLogs.filter(line=>line.includes('GAMEOBJECT spawn ')),firstError,mapRestored:tutorialLogs.find(line=>line.includes('TILEMAP restored ')),spaceCommitted:tutorialLogs.find(line=>line.includes('VSPACE commit '))};
    // The tutorial used to stop at the then-missing _liquid_generate_static; it now runs on.
    if(!report.tutorial.spawned.some(line=>line.includes('class=draw_effect '))||!report.tutorial.mapRestored?.includes('cols=200 rows=12 grid=32 layers=5 chips=35 textures=2')||!report.tutorial.spaceCommitted?.includes('flags=651 pos=800,160 rect=0,0,128,32 shape=4 mask=16 barrier=15')||firstError||report.tutorial.status.phase!=='running')throw Error('Tutorial milestone failed: '+JSON.stringify(report.tutorial));
    await page.screenshot({path:resolve(output,'tutorial-boundary.png')});
  }
  // Verify the real save can be synchronized into IndexedDB, then read by a
  // fresh Wasm instance on the same origin without starting a second game loop.
  report.saveHash=await page.evaluate(async()=>{const m=window.th175Module;await new Promise((r,j)=>m.FS.syncfs(false,e=>e?j(e):r()));return Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',m.FS.readFile('/userdata/save.dat'))),n=>n.toString(16).padStart(2,'0')).join('');});
  await page.reload();
  report.reloadedSaveHash=await page.evaluate(async()=>{const {default:create}=await import('./th175.mjs');const m=await create({noInitialRun:true,canvas:document.querySelector('canvas')});m.FS.mkdirTree('/userdata');m.FS.mount(m.IDBFS,{},'/userdata');await new Promise((r,j)=>m.FS.syncfs(true,e=>e?j(e):r()));return Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',m.FS.readFile('/userdata/save.dat'))),n=>n.toString(16).padStart(2,'0')).join('');});
  if(report.saveHash!==report.reloadedSaveHash)throw Error('IndexedDB save changed across reload');
  if(shaderSources){
    await page.reload();
    const shaderGpu=await page.evaluate(shaderGpuChecks,shaderSources);
    await writeFile(resolve(output,'shader-gpu.log'),shaderGpu.lines.join('\n')+'\n');
    if(shaderGpu.code!==0||!shaderGpu.lines.some(s=>s.includes('SHADER_CHECK cases=11')))throw Error('Converted shader GPU checks failed: '+JSON.stringify(shaderGpu));
    report.shaderGpu=shaderGpu;
  }
  if(errors.length)throw Error(errors.join('\n'));
  report.success=true;console.log(JSON.stringify(report));
}catch(error){report={...report,success:false,error:String(error),pageErrors:errors,status:await page.evaluate(()=>window.th175Module?.th175Status).catch(()=>null)};await page.screenshot({path:resolve(output,'failure.png')}).catch(()=>{});console.error(JSON.stringify(report));process.exitCode=1;}
finally{await writeFile(resolve(output,'console.log'),logs.join('\n')+'\n');await writeFile(resolve(output,'result.json'),JSON.stringify(report,null,2)+'\n');await browser.close();}
