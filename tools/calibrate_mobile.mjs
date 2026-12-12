#!/usr/bin/env node
// Estimate desktop CPU slowdown rates for the mobile profiles used in notes/32.
// See https://github.com/ChromeDevTools/devtools-frontend/blob/dda1a1535588f71e42e51e9ed3f41fa3ad08b22c/front_end/panels/mobile_throttling/CalibrationController.ts
import {parseArgs} from 'node:util';
import {mkdirSync,writeFileSync} from 'node:fs';
import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';
const {values:o}=parseArgs({options:{
  browser:{type:'string'},playwright:{type:'string'},work:{type:'string',default:'work/mobile-profile'},'use-angle':{type:'string'},
}});
mkdirSync(o.work,{recursive:true});
const {chromium}=await import(o.playwright?pathToFileURL(resolve(o.playwright)).href:'playwright');
const args=['--enable-webgl','--enable-gpu'];
if(o['use-angle'])args.push('--use-angle='+o['use-angle']);
const browser=await chromium.launch({headless:true,executablePath:o.browser,args});
try{
const page=await browser.newPage({isMobile:true,hasTouch:true,viewport:{width:844,height:390},deviceScaleFactor:2.75});
const cdp=await page.context().newCDPSession(page);
const info=await page.evaluate(async()=>{
 const gl=document.createElement('canvas').getContext('webgl2');
 if(!gl)throw Error('WebGL2 unavailable');
 const debug=gl.getExtension('WEBGL_debug_renderer_info');
 const renderer=debug?gl.getParameter(debug.UNMASKED_RENDERER_WEBGL):gl.getParameter(gl.RENDERER);
 const ts=[];for(let i=0;i<90;++i)ts.push(await new Promise(requestAnimationFrame));
 return {renderer,rafHz:89000/(ts.at(-1)-ts[0])};
});
console.log(info);
// Two workloads and targets from Chrome DevTools CalibrationController.ts.
function score(){
 let t=Date.now(),strings=0;
 while(Date.now()-t<125){
   let s='';for(let j=0;j<10000;j++)s+='a';
   if(s.length===1)throw Error('unexpected length');
   ++strings;
 }
 const gc=Math.round(strings*100/(Date.now()-t)),a=[],b=[];
 for(let i=0;i<100000;i++)a[i]=b[i]=i;
 let copies=0;t=Date.now();
 while(copies%10 || Date.now()-t<125){
   const src=copies%2?b:a,dst=copies%2?a:b;
   for(let j=0;j<src.length;j++)dst[j]=src[j];
   copies++;
 }
 return (gc+Math.round(copies*100/(Date.now()-t)))/2;
}
const measure=async(rate,n=2)=>{
 await cdp.send('Emulation.setCPUThrottlingRate',{rate});
 const v=[];for(let i=0;i<n;i++)v.push(await page.evaluate(score));
 return v.sort((a,b)=>a-b)[n>>1];
};
await measure(1);
const base=await measure(1,5);
const results={...info,chrome:browser.version(),base};
console.log('base',base);
for(const [name,target] of [['mid',1000],['low',264]]){
 if(base<target){results[name]={error:'CPU slower than target'};continue;}
 let lo=1,hi=Math.max(2,base/target*1.7),best;
 for(let i=0;i<8;i++){
  const rate=+(i?(lo+hi)/2:Math.max(1,base/target)).toFixed(2);
  const value=await measure(rate,3);
  console.log(name,rate,value);
  if(!best||Math.abs(value-target)<Math.abs(best.value-target))best={rate,value};
  if(Math.abs(value-target)<target*.04)break;
  if(value<target)hi=rate;else lo=rate;
 }
 best.repeat=await measure(best.rate,5);best.within10Percent=Math.abs(best.repeat-target)<=target*.1;results[name]=best;
}
writeFileSync(resolve(o.work,'rates.json'),JSON.stringify(results,null,2));
console.log(results);
}finally{await browser.close();}
