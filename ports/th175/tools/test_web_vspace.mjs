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
`},{name:'reads',flags:['--bare'],marker:'WEB_VM_READS_OK',source:`
local parent={k=41};
local t={x=1};
t.setdelegate(parent);
local name="x";
if(t[name]!=1 || t.k!=41)throw "table or delegate";
delete t.x;
parent.x<-2;
if(t[name]!=2)throw "stale slot";
t.x<-3;
for(local i=0;i<128;i++)t[i]<-i;
if(t.x!=3 || t[83]!=83)throw "rehash";
local a=[t,19];
local idx=1;
if(a[idx]!=19 || a[0].x!=3)throw "array";
local caught=false;
try { local unused=a[10]; } catch(e) { caught=true; }
if(!caught)throw "missing bounds error";
local calls=0;
local Base=class { value=7; function read(){return this.value;} };
local Child=class extends Base { function _get(k){calls++;return k=="missing"?17:null;} };
local c=Child();
if(c.read()!=7 || c["missing"]!=17 || calls!=1)throw "instance fallback";
local key="read";
c.value=9;
if(c[key]()!=9 || calls!=1)throw "method binding";
local target={z=4};
t.w<-target.weakref();
if(t.w.z!=4)throw "weak value";
target=null;collectgarbage();
if(t.w!=null)throw "dead weak value";
print("WEB_VM_READS_OK");
`},{name:'float-to-int',flags:['--bare'],marker:'WEB_FTOI_OK',source:`
// x86 cvttss2si, as the original: NaN and out-of-range values give INT_MIN (notes/22 #56, #76).
local zero=0.0,nan=zero/0;
foreach(v in [nan,1e20,-1e20,zero/zero*2])if(v.tointeger()!=-2147483648)throw "float->int "+v+" gave "+v.tointeger();
if((-0.5).tointeger()!=0||(2.75).tointeger()!=2)throw "truncation";
print("WEB_FTOI_OK");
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
