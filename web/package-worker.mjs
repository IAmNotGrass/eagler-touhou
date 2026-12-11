import {describeGameFiles,importPackages,shaderSourceProblem} from './packages.mjs';
let acknowledge;
self.onmessage=async({data})=>{
  if(data.type==='ack'){acknowledge?.();return;}
  if(data.type==='describe'){
    try{postMessage({type:'described',files:await describeGameFiles(data.files,progress=>postMessage({type:'progress',...progress}))});}
    catch(error){postMessage({type:'error',error:error.message});}
    return;
  }
  if(data.type==='check-shaders'){
    try{postMessage({type:'checked-shaders',problem:await shaderSourceProblem(data.files,data.shaders)});}
    catch(error){postMessage({type:'error',error:error.message});}
    return;
  }
  if(data.type!=='import')return;
  try{
    const result=await importPackages(data.files,{
      shaders:data.shaders,
      onProgress:progress=>postMessage({type:'progress',...progress}),
      onBatch:entries=>new Promise(resolve=>{acknowledge=resolve;postMessage({type:'batch',entries},entries.map(row=>row.bytes.buffer));}),
    });
    postMessage({type:'done',result});
  }catch(error){postMessage({type:'error',error:error.message});}
};
