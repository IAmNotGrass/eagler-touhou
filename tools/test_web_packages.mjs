#!/usr/bin/env node
// Browser reader compared with independent Python/native extraction hashes.
import assert from 'node:assert/strict';
import {openAsBlob} from 'node:fs';
import {readFile} from 'node:fs/promises';
import {createHash} from 'node:crypto';
import {resolve} from 'node:path';
import {xor,pathHash,readIndex,importPackages} from '../web/packages.mjs';
assert.equal(Buffer.from(xor(new Uint8Array(7),1)).toString('hex'),'7d46e28ffb8dc4');
for(const [seed,expected] of [[0xffffffff,'f3a74c5a71ee2ee9ef3410'],[0x80000000,'f3a74c5a71ee2ee9ef3410'],[0,'71ee2ee9ef3410786d7bf2'],[0x7fffffff,'75616acbf3a74c5a71ee2e']])assert.equal(Buffer.from(xor(new Uint8Array(11),seed,28)).toString('hex'),expected);
assert.equal(pathHash('lib/script/boot.nut'),'b18b0f1e');
assert.equal(pathHash('data/script/main.nut'),'80757f86');
function fixture(records){
  const table=new Uint8Array(records.length*24),v=new DataView(table.buffer);
  records.forEach(([hash,start,size],i)=>{v.setBigUint64(i*24,BigInt(hash),true);v.setBigUint64(i*24+8,BigInt(start),true);v.setBigUint64(i*24+16,BigInt(size),true);});
  const offset=8,tail=new Uint8Array(32),f=new DataView(tail.buffer);
  f.setUint32(20,24,true);f.setUint32(24,records.length,true);f.setUint32(28,32,true);
  return new File([new Uint8Array(8),xor(table,offset^table.length),xor(tail,(offset+table.length)^32)],'test.cga');
}
assert.equal((await readIndex(fixture([[123,0,8]])))[0].size,8);
for(const records of [[[123,7,9]],[[123,0,8],[123,0,8]],[[0x100000000,0,8]],[[123,0x20000000000000n,0]]])await assert.rejects(()=>readIndex(fixture(records)));
await assert.rejects(()=>readIndex(new File(['short'],'bad.cga')));
await assert.rejects(()=>importPackages([]));
const directory=process.argv[2];
if(directory){
  const manifest=JSON.parse(await readFile(new URL('../work/extract/manifest.json',import.meta.url))),expected=manifest.effective;
  const files=await Promise.all(['data.cgb','game.exe','data.cga'].map(async name=>new File([await openAsBlob(resolve(directory,name))],name)));
  let checked=0,bytes=0;const started=performance.now();
  const result=await importPackages(files,{onBatch:rows=>{for(const row of rows){assert.equal(row.bytes.length,expected[row.hash].size);assert.equal(createHash('sha256').update(row.bytes).digest('hex'),expected[row.hash].sha256,row.hash);checked++;bytes+=row.bytes.length;}}});
  assert.equal(checked,Object.keys(expected).length);assert.equal(result.entries,checked);assert.equal(result.totalBytes,bytes);
  // A valid index alone cannot authorize a stale translated shader.
  await assert.rejects(()=>importPackages(files,{shaders:[{hash:'b18b0f1e',sourceSha256:'0'.repeat(64)}]}),/不匹配/);
  console.log(JSON.stringify({success:true,checked,bytes,seconds:(performance.now()-started)/1000,packages:result.packages}));
}else console.log('WEB_PACKAGE_SYNTHETIC success=true');
