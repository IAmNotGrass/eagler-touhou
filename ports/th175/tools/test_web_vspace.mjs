#!/usr/bin/env node
// Targeted VSpace ownership/reentrancy and bare-mode checks in the final Wasm.
import {mkdir,writeFile} from 'node:fs/promises';
import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';
const args=process.argv.slice(2),option=(key,fallback)=>{const i=args.indexOf(key);return i<0?fallback:args[i+1];};
const {chromium}=await import(pathToFileURL(resolve(option('--playwright',process.env.TH175_PLAYWRIGHT_MODULE))));
const output=resolve(option('--work','work/web-vspace-binding-tests'));await mkdir(output,{recursive:true});
const browser=await chromium.launch({headless:true,executablePath:option('--browser',process.env.TH175_BROWSER),args:['--no-sandbox']});
const cases=[{name:'entity',flags:[],marker:'WEB_VSPACE_OK',source:`
local o={x=800,y=160,left=0,top=0,width=128,height=32,shape=4,maskbits=16,barrier=15};
local h=_vspace_regist(o,0x28b);_vspace_commit(h);o.x=0;o.width=0;_vspace_restore(h);
if(o.x!=800||o.width!=128)throw "restore failed";
local w=o.weakref();o=null;collectgarbage();if(w.ref()==null)throw "lost entity";
_vspace_unregist(h);collectgarbage();if(w.ref()!=null)throw "leaked entity";
local C=class{handle=0;function _get(k){if(k=="x"){::_vspace_unregist(handle);return 5;}if(k=="y")return 6;throw "unknown";}};
local p=C();local id=_vspace_regist(p,1);p.handle=id;_vspace_commit(id);_vspace_restore(id);
print("WEB_VSPACE_OK");
`},{name:'bare',flags:['--bare'],marker:'BARE_VSPACE_OK',source:'foreach(k in ["_vspace_regist","_vspace_commit","_vspace_restore","_vspace_unregist"])if(k in getroottable())throw "bare exposed native API";print("BARE_VSPACE_OK");'}];
try{
 const page=await browser.newPage(),checks=[];await page.goto(option('--url','http://127.0.0.1:8176/'));
 const build=await page.evaluate(async()=>await (await fetch('./build.json')).json());
 for(const test of cases){
  await page.reload();const r=await page.evaluate(async test=>{const {default:create}=await import('./th175.mjs'),lines=[];const m=await create({canvas:document.querySelector('canvas'),noInitialRun:true,print:s=>lines.push(s),printErr:s=>lines.push(s)});m.FS.writeFile('/test.nut',test.source);m.FS.writeFile('/test-mount.tsv','540ad5f4\t/test.nut\n');return {code:m.callMain(['/test-mount.tsv','test.nut',...test.flags]),lines};},test);
  await writeFile(output+'/'+test.name+'.log',r.lines.join('\n')+'\n');if(r.code!==0||!r.lines.some(line=>line.includes(test.marker)))throw Error(JSON.stringify(r));checks.push({name:test.name,exit:r.code});
 }
 const report={success:true,wasmBytes:build.wasmBytes,sourceHashes:Object.keys(build.sourceHashes).length,checks};await writeFile(output+'/result.json',JSON.stringify(report,null,2)+'\n');console.log(JSON.stringify(report));
}finally{await browser.close();}
