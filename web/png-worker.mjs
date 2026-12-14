import createDecoder from './png-decoder.mjs';

const decoder=createDecoder();
self.onmessage=async ({data:{bytes,width,height,gif,capacity}})=>{
  const m=await decoder, length=width*height*4;
  if(gif && !(capacity>=length && capacity<=2097152)){self.postMessage(null);return;}
  const input=m._malloc(bytes.length), output=m._malloc(gif?capacity:length);
  let rgba=null;
  try{
    if(input && output){
      m.HEAPU8.set(bytes,input);
      const frames=gif ? m._decode_gif(input,bytes.length,output,width,height,capacity)
        : m._decode_png(input,bytes.length,output,width,height);
      if(frames)rgba=m.HEAPU8.slice(output,output+length*frames);
    }
  }finally{
    m._free(output);
    m._free(input);
  }
  self.postMessage(rgba,rgba?[rgba.buffer]:[]);
};
self.onunhandledrejection=()=>self.postMessage(false);
