// Worker-only PNG predecode. Use the same SDL decoder / RGBA conversion as
// ProbeSDL::png, including RGB images and colour under transparent pixels.
#include <SDL3/SDL.h>
#include <emscripten.h>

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
