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
// The entries of the three packages as they are mounted: in a fixed order, later ones winning.
async function mountedEntries(files){
  const selected=new Map();
  for(const file of files){const name=file.name.toLowerCase();if(!packageNames.includes(name)||selected.has(name))throw Error('请选择 game.exe、data.cga、data.cgb 各一份');selected.set(name,file);}
  if(selected.size!==3)throw Error('需要同时选择 game.exe、data.cga 和 data.cgb');
  const effective=new Map(),packages=[];
  // Mount order is fixed, independently of the order returned by the picker.
  for(const name of packageNames){const entries=await readIndex(selected.get(name));packages.push({name,entries:entries.length});for(const entry of entries)effective.set(entry.hash,entry);}
  return {effective,packages};
}
const hex=buffer=>Array.from(new Uint8Array(buffer),b=>b.toString(16).padStart(2,'0')).join('');
// The original's shaders made for WebGL 2 (th175-shaders.json from tools/dxvk_shaders.py,
// notes/30) apply only to the .fx sources they were made from: why they do not apply to
// these packages (the first source that is missing or differs), or null. Reads the indexes
// and those few files only, so the page can refuse before it loads anything.
export async function shaderSourceProblem(files,shaders){
  const {effective}=await mountedEntries(files);
  for(const shader of shaders){
    const row=effective.get(shader.hash);if(!row)return '游戏里没有 '+shader.path;
    if(hex(await crypto.subtle.digest('SHA-256',await block(row.file,row.offset,row.size)))!==shader.sourceSha256)return shader.path+' 与生成着色器时的不同';
  }
  return null;
}
export async function importPackages(files,{onBatch=()=>{},onProgress=()=>{},shaders=[]}={}){
  const {effective,packages}=await mountedEntries(files);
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
// SHA-256 over a File in slices, so the 300 MB package is never read whole. A replay
// names the game.exe, data.cga and data.cgb it was recorded with by size and SHA-256,
// and is played only against those (as th175rec.exe checks, notes/30).
const K=Uint32Array.from([0x428a2f98,0x71374491,0xb5c0fbcf,0xe9b5dba5,0x3956c25b,0x59f111f1,0x923f82a4,0xab1c5ed5,0xd807aa98,0x12835b01,0x243185be,0x550c7dc3,0x72be5d74,0x80deb1fe,0x9bdc06a7,0xc19bf174,
  0xe49b69c1,0xefbe4786,0x0fc19dc6,0x240ca1cc,0x2de92c6f,0x4a7484aa,0x5cb0a9dc,0x76f988da,0x983e5152,0xa831c66d,0xb00327c8,0xbf597fc7,0xc6e00bf3,0xd5a79147,0x06ca6351,0x14292967,
  0x27b70a85,0x2e1b2138,0x4d2c6dfc,0x53380d13,0x650a7354,0x766a0abb,0x81c2c92e,0x92722c85,0xa2bfe8a1,0xa81a664b,0xc24b8b70,0xc76c51a3,0xd192e819,0xd6990624,0xf40e3585,0x106aa070,
  0x19a4c116,0x1e376c08,0x2748774c,0x34b0bcb5,0x391c0cb3,0x4ed8aa4a,0x5b9cca4f,0x682e6ff3,0x748f82ee,0x78a5636f,0x84c87814,0x8cc70208,0x90befffa,0xa4506ceb,0xbef9a3f7,0xc67178f2]);
export class Sha256{
  constructor(){this.state=Uint32Array.from([0x6a09e667,0xbb67ae85,0x3c6ef372,0xa54ff53a,0x510e527f,0x9b05688c,0x1f83d9ab,0x5be0cd19]);this.block=new Uint8Array(64);this.filled=0;this.bytes=0;this.w=new Uint32Array(64);}
  compress(data,at){
    const w=this.w,s=this.state;
    for(let i=0;i<16;i++,at+=4)w[i]=data[at]<<24|data[at+1]<<16|data[at+2]<<8|data[at+3];
    for(let i=16;i<64;i++){const x=w[i-15],y=w[i-2];w[i]=((x>>>7|x<<25)^(x>>>18|x<<14)^(x>>>3))+w[i-7]+((y>>>17|y<<15)^(y>>>19|y<<13)^(y>>>10))+w[i-16];}
    let a=s[0],b=s[1],c=s[2],d=s[3],e=s[4],f=s[5],g=s[6],h=s[7];
    for(let i=0;i<64;i++){
      const t1=(h+((e>>>6|e<<26)^(e>>>11|e<<21)^(e>>>25|e<<7))+((e&f)^(~e&g))+K[i]+w[i])|0;
      const t2=(((a>>>2|a<<30)^(a>>>13|a<<19)^(a>>>22|a<<10))+((a&b)^(a&c)^(b&c)))|0;
      h=g;g=f;f=e;e=(d+t1)|0;d=c;c=b;b=a;a=(t1+t2)|0;
    }
    s[0]+=a;s[1]+=b;s[2]+=c;s[3]+=d;s[4]+=e;s[5]+=f;s[6]+=g;s[7]+=h;
  }
  update(data){
    let at=0;this.bytes+=data.length;
    if(this.filled){
      at=Math.min(64-this.filled,data.length);this.block.set(data.subarray(0,at),this.filled);this.filled+=at;
      if(this.filled<64)return this;
      this.compress(this.block,0);this.filled=0;
    }
    for(;at+64<=data.length;at+=64)this.compress(data,at);
    if(at<data.length){this.block.set(data.subarray(at),0);this.filled=data.length-at;}
    return this;
  }
  hex(){
    const bits=this.bytes*8,tail=new Uint8Array(this.filled<56?64:128),view=new DataView(tail.buffer);
    tail.set(this.block.subarray(0,this.filled));tail[this.filled]=0x80;
    view.setUint32(tail.length-8,Math.floor(bits/4294967296));view.setUint32(tail.length-4,bits>>>0);
    for(let at=0;at<tail.length;at+=64)this.compress(tail,at);
    return Array.from(this.state,n=>n.toString(16).padStart(8,'0')).join('');
  }
}
export async function describeGameFiles(files,onProgress=()=>{}){
  const selected=[...files],totalBytes=selected.reduce((sum,file)=>sum+file.size,0),result=[];let loadedBytes=0;
  for(const file of selected){
    const hash=new Sha256();
    for(let offset=0;offset<file.size;offset+=8*1024*1024){
      const bytes=new Uint8Array(await file.slice(offset,offset+8*1024*1024).arrayBuffer());
      hash.update(bytes);loadedBytes+=bytes.length;onProgress({loadedBytes,totalBytes});
    }
    result.push({name:file.name.toLowerCase(),size:file.size,sha256:hash.hex()});
  }
  return result;
}
