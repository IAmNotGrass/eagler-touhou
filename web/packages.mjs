// AVS reader reconstructed from the local engine. Payloads stay in the browser.
export const packageNames=['game.exe','data.cga','data.cgb'];
export function pathHash(name){let hash=0x811c9dc5;for(const byte of new TextEncoder().encode(name))hash=Math.imul(hash^byte,0x1000193)>>>0;return hash.toString(16).padStart(8,'0');}
export function xor(bytes,seed,position=0){
  for(let i=0;i<bytes.length;i+=4){
    let state=(seed+Math.floor(position/4)+i/4)|0,key=0;
    for(let j=0;j<4;j++){
      const quotient=Math.trunc(state/44488);
      state=(state-quotient*44488)*48271-quotient*3399;
      if(state<=0)state+=2147483647;
      key=(key<<8)|(state&255);
    }
    for(let j=0;j<4 && i+j<bytes.length;j++)bytes[i+j]^=key>>>(8*j);
  }
  return bytes;
}
async function block(file,offset,length){
  const bytes=new Uint8Array(await file.slice(offset,offset+length).arrayBuffer());
  if(bytes.length!==length)throw Error('资源包读取不完整：'+file.name);
  return xor(bytes,(offset^length)>>>0);
}
export async function readIndex(file){
  if(!Number.isSafeInteger(file.size)||file.size<32)throw Error('资源包过短：'+file.name);
  const tail=await block(file,file.size-32,32),footer=new DataView(tail.buffer);
  const count=footer.getUint32(24,true),offset=file.size-32-count*24;
  if(footer.getUint32(16,true)!==0||footer.getUint32(20,true)!==24||footer.getUint32(28,true)!==32||!count||count>100000||offset<0)throw Error('不支持或已损坏的资源包：'+file.name);
  const bytes=await block(file,offset,count*24),view=new DataView(bytes.buffer),seen=new Set(),entries=[];
  const uint64=at=>{const value=view.getUint32(at,true)+view.getUint32(at+4,true)*4294967296;if(!Number.isSafeInteger(value))throw Error('资源包数值超出范围');return value;};
  for(let i=0;i<count;i++){
    const at=i*24,hash=uint64(at),start=uint64(at+8),size=uint64(at+16);
    if(hash>0xffffffff||seen.has(hash)||start>offset||size>offset-start)throw Error('资源索引无效：'+file.name);
    seen.add(hash);entries.push({hash:hash.toString(16).padStart(8,'0'),offset:start,size,file});
  }
  return entries;
}
export async function importPackages(files,{onBatch=()=>{},onProgress=()=>{},shaders=[]}={}){
  const selected=new Map();
  for(const file of files){const name=file.name.toLowerCase();if(!packageNames.includes(name)||selected.has(name))throw Error('请选择 game.exe、data.cga、data.cgb 各一份');selected.set(name,file);}
  if(selected.size!==3)throw Error('需要同时选择 game.exe、data.cga 和 data.cgb');
  const effective=new Map(),packages=[];
  // Mount order is fixed, independently of the order returned by the picker.
  for(const name of packageNames){const entries=await readIndex(selected.get(name));packages.push({name,entries:entries.length});for(const entry of entries)effective.set(entry.hash,entry);}
  if(effective.has(pathHash('.block_filter')))throw Error('此原型尚未支持 .block_filter 删除规则');
  for(const hash of ['lib/script/boot.nut','data/script/main.nut'].map(pathHash))if(!effective.has(hash))throw Error('资源包缺少启动脚本');
  const totalBytes=Array.from(effective.values()).reduce((sum,row)=>sum+row.size,0);
  if(totalBytes>512*1024*1024)throw Error('此原型暂支持解密后总量不超过 512 MiB 的资源');
  const checks=new Map(shaders.map(row=>[row.hash,row.sourceSha256]));
  for(const hash of checks.keys())if(!effective.has(hash))throw Error('游戏版本与本机 shader 缓存不匹配');
  let loadedBytes=0,batch=[],batchBytes=0;
  const flush=async()=>{if(!batch.length)return;await onBatch(batch);batch=[];batchBytes=0;onProgress({loadedBytes,totalBytes,entries:effective.size});};
  for(const [hash,row] of effective){
    const bytes=await block(row.file,row.offset,row.size);
    if(checks.has(hash)){
      const digest=Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',bytes)),b=>b.toString(16).padStart(2,'0')).join('');
      if(digest!==checks.get(hash))throw Error('游戏 shader 与本机转换缓存不匹配：'+hash);
    }
    batch.push({hash,bytes});batchBytes+=bytes.length;loadedBytes+=bytes.length;
    if(batchBytes>=4*1024*1024||batch.length>=128)await flush();
  }
  await flush();return {packages,entries:effective.size,totalBytes,shaderChecks:checks.size};
}
