#!/usr/bin/env node
import {readFile,writeFile} from 'node:fs/promises';
import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';
import {shaderGpuChecks} from './web_shader_gpu.mjs';
const args=process.argv.slice(2),option=(key,fallback)=>{const i=args.indexOf(key);return i<0?fallback:args[i+1];};
const {chromium}=await import(pathToFileURL(resolve(option('--playwright',process.env.TH175_PLAYWRIGHT_MODULE))));
const work=resolve(option('--work','work/web-shader-tests'));
const report=JSON.parse(await readFile(work+'/result.json'));
const sources=await Promise.all(report.files.map(async row=>({...row,target:'/shaders/'+row.hash+'.frag',source:await readFile(work+'/'+row.hash+'.frag','utf8')})));
const browser=await chromium.launch({headless:true,executablePath:option('--browser',process.env.TH175_BROWSER),args:['--no-sandbox','--enable-unsafe-swiftshader','--use-angle=swiftshader']});
try{
  const page=await browser.newPage();await page.goto(option('--url','http://127.0.0.1:8176/'));
  const result=await page.evaluate(shaderGpuChecks,sources);await writeFile(work+'/gpu.log',result.lines.join('\n')+'\n');
  if(result.code!==0||!result.lines.some(s=>s.includes('SHADER_CHECK cases=11')))throw Error(JSON.stringify(result));
  console.log(JSON.stringify(result));
}finally{await browser.close();}
