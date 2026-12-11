// Runs against ESSL emitted from player-supplied inputs; no game shader is embedded.
export async function shaderGpuChecks(sources){
      const {default:create}=await import('./shader-checks.mjs');const lines=[];
      const check=await create({canvas:document.querySelector('canvas'),noInitialRun:true,print:s=>lines.push(s),printErr:s=>lines.push(s)});
      check.FS.mkdirTree('/shaders');check.FS.mkdirTree('/results');
      for(const file of sources)check.FS.writeFile(file.target,file.source);
      check.FS.writeFile('/cache.tsv',sources.map(f=>f.hash+'\tmain\tps_4_0\t'+f.target+'\n').join(''));
      const {default:createCompiler}=await import('./shader-compiler.mjs'),compiler=await createCompiler();
      const fixture=compiler.convert('cbuffer C{int i;uint u;bool b;float f;float2 v;float2 pad;float a[2];row_major float4x4 m;};float4 main():SV_Target{return float4((i==1065353216 && u==1073741824 && b)?v.x:0,a[1],m[2][1],f);}');
      if(!fixture.ok)throw Error(fixture.error);check.FS.writeFile('/mixed.frag',fixture.glsl);
      const code=check.callMain(['/shaders/6c02e185.frag','/shaders/28509ba8.frag','/results','/shaders/1a92117e.frag','/mixed.frag','/shaders/44226b08.frag','/cache.tsv']);
      return {code,lines};
    }
