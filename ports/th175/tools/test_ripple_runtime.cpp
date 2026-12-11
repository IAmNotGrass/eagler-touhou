// Verify the uploaded R8-compatible component values through actual OpenGL sampling.
#include "probe_sdl.hpp"
#include "probe_ripple.hpp"
#include <fstream>
#include <iostream>
#include <iterator>
int main(int argc,char **argv){
    if(argc!=3)return 2;
    try{
        std::ifstream file(argv[1],std::ios::binary);std::vector<unsigned char> reference((std::istreambuf_iterator<char>(file)),{});
        if(reference.size()!=65536)throw std::runtime_error("original warm128 byte reference missing");
        ProbeSDL backend;backend.init(false);probe_ripple::State state;probe_ripple::Shared shared;
        auto image=backend.rgba(256,256,state.rgba());
        std::unique_ptr<SDL_Texture,void(*)(SDL_Texture*)> target(SDL_CreateTexture(backend.renderer(),SDL_PIXELFORMAT_RGBA32,SDL_TEXTUREACCESS_TARGET,256,256),SDL_DestroyTexture);
        if(!target)throw std::runtime_error(SDL_GetError());
        auto shader=backend.gl().compile("#version 330\nin vec2 input_texcord;out vec4 result;uniform sampler2D image;void main(){result=texture(image,input_texcord);}");
        int cases=0;
        for(int tick=1;tick<=256;++tick){state.step(shared);auto expected=state.rgba();
            if(!SDL_UpdateTexture(image->frames[0],nullptr,expected.data(),256*4))throw std::runtime_error(SDL_GetError());
            if(tick==1 || tick==2 || tick==7 || tick==128 || tick==256){
                auto actual=backend.gl().render(*shader,image->frames[0],target.get(),256,256,{{1,1,1,1}});
                if(actual!=expected)throw std::runtime_error("ripple texture channel/readback mismatch");
                if(tick==128){for(int i=0;i<65536;++i)if(actual[i*4]!=reference[i])throw std::runtime_error("GPU differs from original warm128 bytes");
                    SDL_Surface *surface=SDL_CreateSurfaceFrom(256,256,SDL_PIXELFORMAT_RGBA32,actual.data(),256*4);
                    if(!surface)throw std::runtime_error(SDL_GetError());bool ok=SDL_SavePNG(surface,argv[2]);SDL_DestroySurface(surface);if(!ok)throw std::runtime_error(SDL_GetError());}
                ++cases;
            }
        }
        backend.clear(20,30,40,255);SDL_Texture *dot=backend.dot();SDL_SetTextureColorMod(dot,210,60,40);backend.draw(dot,20,30,80,50);SDL_DestroyTexture(dot);backend.verify_test_pixels();
        std::cout<<"RIPPLE_GPU cases="<<cases<<" pixels="<<cases*65536<<" exact=true original_warm128=true SDL_state=verified\n";return 0;
    }catch(const std::exception &e){std::cerr<<e.what()<<"\n";return 1;}
}
