// Conversion is synchronous at the native shader-create call; preparation is async.
// The compiler program contains Khronos code, while shader bytes come from MEMFS.
export function decodeShader(bytes){
  try{return new TextDecoder('utf-8',{fatal:true}).decode(bytes);}
  catch{return new TextDecoder('shift_jis',{fatal:true}).decode(bytes);}
}
export function adaptShader(path,source,digest){
  if(path==='data/shader/retro_crt.fx'&&digest==='36c97162cf47f930276218c8bdb7a707c90e7f9d952cbdf812532c1a9f5bea39'){
    const before='switch (px % 3)';
    if(source.split(before).length!==2)throw Error('retro CRT switch adaptation mismatch');
    return source.replace(before,'switch ((int)(px % 3))');
  }
  return source;
}
// One compiler serves every instance of the game on the page (the launcher's replays run in their own).
let compilerReady=null;
export async function prepareShaderRuntime(core){
  compilerReady??=import('./shader-compiler.mjs').then(({default:createCompiler})=>createCompiler({print:console.log,printErr:console.error}));
  const compiler=await compilerReady.catch(error=>{compilerReady=null;throw error;});
  let retroDigest='';
  if(core.FS.analyzePath('/assets/44226b08').exists){
    const bytes=core.FS.readFile('/assets/44226b08');
    retroDigest=Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',bytes)),n=>n.toString(16).padStart(2,'0')).join('');
  }
  core.FS.mkdirTree('/shaders');core.FS.writeFile('/shaders.tsv','');
  core.th175ShaderStats={converted:0,layoutVerified:0,syntaxVerified:0,milliseconds:0,files:[]};
  core.th175CompileShader=(hash,path,entry,profile)=>{
    try{
      if(!/^[a-f0-9]{8}$/.test(hash)||entry!=='main'||profile!=='ps_4_0')throw Error('unsupported shader entry/profile');
      const started=performance.now(),bytes=core.FS.readFile('/assets/'+hash);
      const result=compiler.convert(adaptShader(path,decodeShader(bytes),hash==='44226b08'?retroDigest:''));
      if(!result.ok||!result.layoutVerified||!result.syntaxVerified)throw Error(result.error||'shader layout verification failed');
      const target='/shaders/'+hash+'.frag';core.FS.writeFile(target,result.glsl);
      const stats=core.th175ShaderStats;stats.converted++;stats.layoutVerified++;stats.syntaxVerified++;stats.milliseconds+=performance.now()-started;
      stats.files.push({hash,path,layout:result.layout,target});
      console.log('WEB_SHADER_CONVERTED '+path+' layout=verified');return true;
    }catch(error){core.th175ShaderError=path+': '+error.message;console.error('WEB_SHADER_ERROR '+core.th175ShaderError);return false;}
  };
}
