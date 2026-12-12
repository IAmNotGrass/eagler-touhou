// GIF raster decoding and disposal composition; upstream GIFLIB is in work/vendor.
#ifndef TH175_PROBE_GIF_HPP
#define TH175_PROBE_GIF_HPP
#include <gif_lib.h>
#include <algorithm>
#include <cstring>
#include <memory>
#include <stdexcept>
#include <string>
#include <vector>

namespace probe_gif {
struct Frame {std::vector<unsigned char> rgba;int delay_ms;};
struct Image {int width,height;std::vector<Frame> frames;};
struct Reader {const std::vector<char> &bytes;size_t position=0;explicit Reader(const std::vector<char> &b):bytes(b){}};
inline int read(GifFileType *file,GifByteType *out,int count) {
    Reader &reader=*(Reader*)file->UserData;
    size_t amount=std::min((size_t)count,reader.bytes.size()-reader.position);
    std::memcpy(out,reader.bytes.data()+reader.position,amount);reader.position+=amount;return (int)amount;
}
inline void close(GifFileType *file){int error;DGifCloseFile(file,&error);}
inline std::runtime_error error(int code) {const char *message=GifErrorString(code);return std::runtime_error(std::string("GIF decode: ")+(message?message:"unknown error"));}
inline Image decode(const std::vector<char> &bytes) {
    Reader reader(bytes);int code=0;
    std::unique_ptr<GifFileType,void(*)(GifFileType*)> file(DGifOpen(&reader,read,&code),close);
    if(!file)throw error(code);
    int width=file->SWidth,height=file->SHeight;
    if(width<=0 || height<=0 || (size_t)width*height>16*1024*1024)throw std::runtime_error("GIF canvas size limit");
    if(DGifSlurp(file.get())!=GIF_OK)throw error(file->Error);
    if(file->ImageCount<=0 || (size_t)width*height*file->ImageCount>64*1024*1024)throw std::runtime_error("GIF frame size limit");
    Image result;result.width=width;result.height=height;
    // Native AnimationSet_GIF decodes every frame on its own: rows start at the
    // canvas origin (Left/Top are ignored), disposal modes are not applied, and a
    // pixel is its palette colour with alpha 0 when it is the transparent index.
    // A graphic control extension sets delay and transparency; frames without one
    // keep the previous frame's values (the native reader reuses one record).
    int transparent=-1;unsigned delay=0;
    for(int frame=0;frame<file->ImageCount;++frame) {
        const SavedImage &saved=file->SavedImages[frame];const GifImageDesc &desc=saved.ImageDesc;
        if(desc.Left<0 || desc.Top<0 || desc.Width<=0 || desc.Height<=0 || desc.Left+desc.Width>width || desc.Top+desc.Height>height)
            throw std::runtime_error("GIF frame outside canvas");
        ColorMapObject *palette=desc.ColorMap?desc.ColorMap:file->SColorMap;
        if(!palette)throw std::runtime_error("GIF palette missing");
        for(int e=0;e<saved.ExtensionBlockCount;++e){const ExtensionBlock &block=saved.ExtensionBlocks[e];
            if(block.Function==GRAPHICS_EXT_FUNC_CODE && block.ByteCount==4){
                transparent=(block.Bytes[0]&1)?block.Bytes[3]:-1;delay=block.Bytes[1]|(block.Bytes[2]<<8);}
        }
        std::vector<unsigned char> rgba((size_t)width*height*4,0);
        // Expand the palette once per frame instead of branching on
        // transparency for each pixel. Keep the RGB of transparent indices.
        unsigned char colors[256][4];
        if(palette->ColorCount<1 || palette->ColorCount>256)throw std::runtime_error("invalid GIF palette size");
        for(int i=0;i<palette->ColorCount;++i){
            auto color=palette->Colors[i];
            colors[i][0]=color.Red;colors[i][1]=color.Green;colors[i][2]=color.Blue;
            colors[i][3]=i==transparent?0:255;
        }
        for(int y=0;y<desc.Height;++y)for(int x=0;x<desc.Width;++x) {
            int index=saved.RasterBits[(size_t)y*desc.Width+x];
            if(index>=palette->ColorCount)throw std::runtime_error("GIF palette index outside table");
            std::memcpy(rgba.data()+((size_t)y*width+x)*4,colors[index],4);
        }
        result.frames.push_back({std::move(rgba),(int)delay*10});
    }
    return result;
}
}
#endif
