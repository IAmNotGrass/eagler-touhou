#!/usr/bin/env node
// Measure submitted frames separately from the 60 Hz game clock in a real WebGL2 build.
import {parseArgs} from 'node:util';
import {resolve,basename} from 'node:path';
import {pathToFileURL} from 'node:url';
import {createHash} from 'node:crypto';
import {readFileSync,mkdirSync,writeFileSync} from 'node:fs';
const {values:o}=parseArgs({options:{
  url:{type:'string',default:'http://127.0.0.1:8176/'},game:{type:'string'},replay:{type:'string'},
  browser:{type:'string'},playwright:{type:'string'},work:{type:'string',default:'work/mobile-profile'},
  rates:{type:'string',default:'1'},dpr:{type:'string',default:'2.75'},'use-angle':{type:'string'},
}});
const url=new URL(o.url),rates=o.rates.split(',').map(Number);
if(!o.game||url.protocol!=='http:'||!['127.0.0.1','localhost'].includes(url.hostname))throw Error('Use --game and a loopback --url');
if(!Number.isFinite(+o.dpr)||+o.dpr<1||+o.dpr>5)throw Error('Use --dpr between 1 and 5');
if(![1,o.replay?3:1].includes(rates.length)||rates.some(r=>!(r>=1&&r<=30)))throw Error('Invalid rate');
const {chromium}=await import(o.playwright?pathToFileURL(resolve(o.playwright)).href:'playwright');
const args=['--autoplay-policy=no-user-gesture-required','--enable-webgl','--enable-gpu'];
if(o['use-angle'])args.push('--use-angle='+o['use-angle']);
const browser=await chromium.launch({headless:true,executablePath:o.browser,args});
const viewport={width:844,height:390};
const report={browser:browser.version(),viewport,rates,windows:[],replay:o.replay?basename(o.replay):null};
if(o.replay){
  const data=readFileSync(o.replay);
  report.sha256=createHash('sha256').update(data).digest('hex');
  report.reference=report.sha256==='6615adc3cae72be3ece7f897651695ea7c07fcc941e3d12f5f1ee917d67b2a06';
  if(!report.reference)console.warn('Different replay: check that the frame windows really cover combat before comparing results.');
}
mkdirSync(o.work,{recursive:true});
const save=()=>writeFileSync(resolve(o.work,'report.json'),JSON.stringify(report,null,2)+'\n');
try{
  const context=await browser.newContext({isMobile:true,hasTouch:true,viewport,deviceScaleFactor:Number(o.dpr)});
  await context.route('**/*',r=>new URL(r.request().url()).origin===url.origin?r.continue():r.abort());
  const page=await context.newPage(),cdp=await context.newCDPSession(page);
  page.on('pageerror',err=>console.error(err.message));
  await page.goto(url.href);
  await page.locator('#packages').setInputFiles(['game.exe','data.cga','data.cgb'].map(n=>resolve(o.game,n)));
  if(o.replay)await page.locator('#replay').setInputFiles(resolve(o.replay));
  await page.locator('#start').tap();
  const reach=async frame=>{
    await page.waitForFunction(f=>{
      const s=window.th175Module?.th175Status;
      if(s?.phase==='failed'||s?.phase==='stopped'||/^(启动失败|运行停止)/.test(document.querySelector('#status').textContent))
        throw Error(s?.error||document.querySelector('#status').textContent);
      return s?.frames>=f;
    },frame,{timeout:240000});
  };
  await reach(100);
  report.device=await page.evaluate(()=>{
    const gl=document.querySelector('canvas').getContext('webgl2');
    const ext=gl.getExtension('WEBGL_debug_renderer_info');
    return {renderer:ext?gl.getParameter(ext.UNMASKED_RENDERER_WEBGL):gl.getParameter(gl.RENDERER),
      size:[gl.drawingBufferWidth,gl.drawingBufferHeight],dpr:devicePixelRatio};
  });
  console.log(report.device);save();
  const rate=async value=>cdp.send('Emulation.setCPUThrottlingRate',{rate:value});
  const begin=()=>page.evaluate(()=>{
    const m=window.th175Module;
    m._th175_perf(1);
    window.sampleStart={t:performance.now(),frame:m.th175Status.frames,scene:m.th175Status.scene};
  });
  const end=async (name,slowdown)=>{
    const win=await page.evaluate(()=>{
      const m=window.th175Module,start=window.sampleStart;
      const seconds=(performance.now()-start.t)/1000;
      m._th175_perf(1);
      const p=m.th175Perf,s=m.th175Status;
      const presents=p.calls-p.perCall[0];
      return {from:start.frame,to:s.frames,scene:[start.scene,s.scene],seconds,logicFps:p.ticks/seconds,
        submitFps:presents/seconds,presents,heap:s.wasmHeapMiB,performance:p};
    });
    report.windows.push({name,slowdown,...win});save();
    console.log(name,slowdown,win.from,win.to,win.scene,'logic',win.logicFps.toFixed(1),'submit',win.submitFps.toFixed(1),
      'max gap',win.performance.presentGapMax,'late',win.performance.presentsLate,'cost',win.performance.meanMs);
  };
  const sample=async(name,index,from,to)=>{
    const r=rates[index]??rates[0];
    await reach(from);await begin();await reach(to);await end(name,r);
  };
  if(o.replay){
    // Fixed Reimu Hard stage 1 windows. Never modify replay time or skip game frames.
    await reach(900);await rate(rates[0]);
    await sample('menu-load',0,1100,4100);
    await sample('fight-a',0,4400,5300);
    await rate(rates[1]??rates[0]);
    await sample('fight-b',1,5500,6400);
    await rate(rates[2]??rates[0]);
    await sample('fight-c',2,6600,7500);
    await rate(1);
    await page.screenshot({path:resolve(o.work,'battle.png')});
  }else{
    await reach(1500);
    await rate(rates[0]);
    await sample('title',0,1800,2520);
    const press=async(bit,hold=5)=>{
      const box=await page.locator('[data-action="'+bit+'"]').boundingBox();
      if(!box)throw Error('Missing touch button');
      const point={x:box.x+box.width/2,y:box.y+box.height/2,id:1};
      const touch=(type,...touchPoints)=>cdp.send('Input.dispatchTouchEvent',{type,touchPoints});
      await touch('touchStart',point);
      const f=await page.evaluate(()=>window.th175Module.th175Status.frames);
      await reach(f+hold);await touch('touchEnd');await reach(f+120);
    };
    await begin();
    for(let i=0;i<3;i++)await press(1);
    await end('select-load',rates[0]);
    if(await page.evaluate(()=>window.th175Module.th175Status.scene==='title'))throw Error('Touch controls did not leave the title');
    const base=await page.evaluate(()=>window.th175Module.th175Status.frames);
    await sample('select',0,base+30,base+630);
    await page.screenshot({path:resolve(o.work,'select.png')});
    await begin();await press(1);await press(1);
    await end('enter-story',rates[0]);
    await page.screenshot({path:resolve(o.work,'story.png')});
  }
  report.completed=true;save();
}finally{await browser.close();}
