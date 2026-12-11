#!/usr/bin/env node
// Run the shared Canvas pixel suite in an actual WebGL2 context.
import {mkdir,writeFile} from 'node:fs/promises';
import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';
const args=process.argv.slice(2),option=(key,fallback)=>{const i=args.indexOf(key);return i<0?fallback:args[i+1];};
const {chromium}=await import(pathToFileURL(resolve(option('--playwright',process.env.TH175_PLAYWRIGHT_MODULE))));
const output=resolve(option('--work','work/web-sprite-tests'));await mkdir(output,{recursive:true});
const browser=await chromium.launch({headless:true,executablePath:option('--browser',process.env.TH175_BROWSER),args:['--no-sandbox','--enable-unsafe-swiftshader','--use-angle=swiftshader']});
try{
  const page=await browser.newPage();await page.goto(option('--url','http://127.0.0.1:8176/'));
  const result=await page.evaluate(async()=>{const {default:create}=await import('./canvas-checks.mjs'),lines=[];const m=await create({canvas:document.querySelector('canvas'),noInitialRun:true,print:s=>lines.push(s),printErr:s=>lines.push(s)});return {code:m.callMain([]),lines};});
  result.success=result.code===0&&result.lines.some(s=>s.includes('CANVAS_PLOT_GPU cases=29'));
  await writeFile(output+'/gpu.log',result.lines.join('\n')+'\n');await writeFile(output+'/result.json',JSON.stringify(result,null,2)+'\n');
  if(!result.success)throw Error(JSON.stringify(result));console.log(JSON.stringify(result));
}finally{await browser.close();}
