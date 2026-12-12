import createDecoder from './png-decoder.mjs';

const decoder=createDecoder();
self.onmessage=async ({data:{bytes,width,height}})=>{
  const m=await decoder, length=width*height*4;
  const input=m._malloc(bytes.length), output=m._malloc(length);
  let rgba=null;
  try{
    if(input && output){
      m.HEAPU8.set(bytes,input);
      if(m._decode_png(input,bytes.length,output,width,height))
        rgba=m.HEAPU8.slice(output,output+length);
    }
  }finally{
    m._free(output);
    m._free(input);
  }
  self.postMessage(rgba,rgba?[rgba.buffer]:[]);
};
self.onunhandledrejection=()=>self.postMessage(false);
