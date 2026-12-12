// Worker-only image predecode. Use the same SDL decoder / RGBA conversion as
// ProbeSDL::png, including RGB images and colour under transparent pixels.
#include <SDL3/SDL.h>
#include <emscripten.h>
#include "probe_animation.hpp"
#include "probe_gif.hpp"

// Return complete frames in strip order. GIFs that cannot be predecoded
// are left to the normal loader, including its error reporting.
extern "C" EMSCRIPTEN_KEEPALIVE int decode_gif(const char *src,int length,unsigned char *out,
                                              int width,int height,int capacity){
    if(!src || !out || length<13 || length>2097152 || width<1 || height<1 ||
       width>2048 || height>2048 || capacity<1 || capacity>2097152)return 0;
    try{
        std::vector<char> bytes(src,src+length);
        const auto count=probe_animation::gif_delays(bytes).size();
        const size_t stride=(size_t)width*height*4;
        if(!count || count>16384u/height || count>(size_t)capacity/stride)return 0;
        auto image=probe_gif::decode(bytes);
        if(image.width!=width || image.height!=height || image.frames.size()!=count)return 0;
        for(auto &frame:image.frames){
            std::memcpy(out,frame.rgba.data(),stride);
            out+=stride;
        }
        return (int)count;
    }catch(const std::exception &){return 0;}
}

extern "C" EMSCRIPTEN_KEEPALIVE bool decode_png(const void *src,int length,void *rgba,int width,int height){
    if(!src || !rgba || width<=0 || height<=0 || width>2048 || height>2048 || width*height>1536*1024)return false;
    SDL_Surface *surface=SDL_LoadPNG_IO(SDL_IOFromConstMem(src,length),true);
    if(!surface)return false;
    if(surface->format!=SDL_PIXELFORMAT_RGBA32){
        SDL_Surface *converted=SDL_ConvertSurface(surface,SDL_PIXELFORMAT_RGBA32);
        SDL_DestroySurface(surface);
        if(!converted)return false;
        surface=converted;
    }
    bool ok=surface->w==width && surface->h==height;
    if(ok)for(int y=0;y<height;++y)
        SDL_memcpy((Uint8*)rgba+y*width*4,(Uint8*)surface->pixels+y*surface->pitch,width*4);
    SDL_DestroySurface(surface);
    return ok;
}
