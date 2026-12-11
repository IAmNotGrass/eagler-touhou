// Real GPU tests of locally supplied, translated game shaders against independent CPU references.
#include "probe_sdl.hpp"
#include <cmath>
#include <cstring>
#include <cstdint>
#include <sstream>
#include <fstream>
#include <iostream>
#include <iterator>
#include <sys/stat.h>
using Pixels=std::vector<unsigned char>;
static std::string read(const char *path){std::ifstream f(path);if(!f)throw std::runtime_error("cannot read shader");return std::string((std::istreambuf_iterator<char>(f)),{});}
static float clamp(float x){return std::max(0.0f,std::min(1.0f,x));}
static std::array<float,4> sample(const Pixels &p,int width,int height,int x,int y){x=std::max(0,std::min(width-1,x));y=std::max(0,std::min(height-1,y));size_t i=((size_t)y*width+x)*4;return {p[i]/255.0f,p[i+1]/255.0f,p[i+2]/255.0f,p[i+3]/255.0f};}
static std::array<float,4> guide(const Pixels &p,int w,int h,int x,int y,const std::array<float,4> &color,float maximum) {
    auto c=sample(p,w,h,x,y),r=sample(p,w,h,x+1,y),l=sample(p,w,h,x-1,y),u=sample(p,w,h,x,y-1),b=sample(p,w,h,x,y+1);float v=(y+0.5f)/h;
    if(c[3]<0.7f){if(r[3]>0.7f || l[3]>0.7f || u[3]>0.7f || b[3]>0.7f){float value=0.9f*clamp((v/maximum)*0.25f+0.75f);return {value,value,value,1};}return {0,0,0,0};}
    float shade=clamp((1-v/maximum)*0.4f+0.6f);for(int i=0;i<3;++i)c[i]*=shade;c[3]=1;
    if(l[3]<0.7f || u[3]<0.7f)for(int i=0;i<3;++i)c[i]*=0.65f;
    for(int i=0;i<4;++i)c[i]*=color[i];return c;
}
static std::array<float,4> border(const Pixels &p,int w,int h,int x,int y,const std::array<float,4> &color,float thickness) {
    auto c=sample(p,w,h,x,y);c[3]=std::min((c[0]-0.5f)*3.8f+0.5f,1.0f);
    if(c[0]!=1 && thickness!=0){int radius=std::max(1,std::min(16,(int)thickness+1)),hits=0;float sum=0;
        for(int dx=-radius;dx<=radius;++dx)for(int dy=-radius;dy<=radius;++dy)if(std::sqrt((float)(dx*dx+dy*dy))<=thickness){auto picked=sample(p,w,h,x+dx,y+dy);if(picked[0]>=0.35f){c={1,1,1,1};++hits;}sum+=picked[0];}
        if(hits>0)c[3]=c[3]*0.5f+c[3]*sum*0.5f;
    }else c={1,1,1,1};
    for(int i=0;i<4;++i)c[i]*=clamp(color[i]);return c;
}
static void save(const std::string &path,Pixels &pixels,int width,int height){SDL_Surface *surface=SDL_CreateSurfaceFrom(width,height,SDL_PIXELFORMAT_RGBA32,pixels.data(),width*4);if(!surface)throw std::runtime_error(SDL_GetError());bool ok=SDL_SavePNG(surface,path.c_str());SDL_DestroySurface(surface);if(!ok)throw std::runtime_error(SDL_GetError());}
// Exercise a nonzero indexed UBO range AND an unrelated generic buffer binding.
// A second mode uses BindBufferBase, whose dynamically sized binding must survive.
template<class T> static T proc(const char *name){auto p=reinterpret_cast<T>(SDL_GL_GetProcAddress(name));if(!p)throw std::runtime_error(name);return p;}
struct UniformBindings {
    using Gen=void(*)(GLsizei,GLuint*);using Bind=void(*)(GLenum,GLuint);using Base=void(*)(GLenum,GLuint,GLuint);
    using Range=void(*)(GLenum,GLuint,GLuint,GLintptr,GLsizeiptr);using Data=void(*)(GLenum,GLsizeiptr,const void*,GLenum);
    using Get=void(*)(GLenum,GLint*);using GetI=void(*)(GLenum,GLuint,GLint*);using Get64=void(*)(GLenum,GLuint,GLint64*);using Del=void(*)(GLsizei,const GLuint*);
    Gen gen=proc<Gen>("glGenBuffers");Bind bind=proc<Bind>("glBindBuffer");Base base=proc<Base>("glBindBufferBase");Range range=proc<Range>("glBindBufferRange");Data data=proc<Data>("glBufferData");
    Get get=proc<Get>("glGetIntegerv");GetI geti=proc<GetI>("glGetIntegeri_v");Get64 get64=proc<Get64>("glGetInteger64i_v");Del del=proc<Del>("glDeleteBuffers");
    GLuint buffers[2]={};GLint alignment=0;std::array<GLint64,4> expected;
    std::array<GLint64,4> snapshot(){GLint generic=0,indexed=0;GLint64 offset=0,size=0;get(GL_UNIFORM_BUFFER_BINDING,&generic);geti(GL_UNIFORM_BUFFER_BINDING,0,&indexed);get64(GL_UNIFORM_BUFFER_START,0,&offset);get64(GL_UNIFORM_BUFFER_SIZE,0,&size);return {{generic,indexed,offset,size}};}
    UniformBindings(){gen(2,buffers);get(GL_UNIFORM_BUFFER_OFFSET_ALIGNMENT,&alignment);bind(GL_UNIFORM_BUFFER,buffers[0]);data(GL_UNIFORM_BUFFER,alignment+256,nullptr,GL_DYNAMIC_DRAW);bind(GL_UNIFORM_BUFFER,buffers[1]);data(GL_UNIFORM_BUFFER,32,nullptr,GL_DYNAMIC_DRAW);configure(false);}
    void configure(bool whole){if(whole)base(GL_UNIFORM_BUFFER,0,buffers[0]);else range(GL_UNIFORM_BUFFER,0,buffers[0],alignment,128);bind(GL_UNIFORM_BUFFER,buffers[1]);expected=snapshot();}
    void verify(){if(snapshot()!=expected)throw std::runtime_error("UBO indexed/generic/range state was not restored");}
    ~UniformBindings(){base(GL_UNIFORM_BUFFER,0,0);bind(GL_UNIFORM_BUFFER,0);del(2,buffers);}
};
static float bitfloat(uint32_t bits){float value;std::memcpy(&value,&bits,4);return value;}
static void compare(const Pixels &actual,const std::array<float,4> &expected,int tolerance,size_t &compared,int &worst){for(size_t i=0;i<actual.size();++i){int value=(int)std::lround(clamp(expected[i%4])*255),delta=std::abs(value-actual[i]);++compared;worst=std::max(worst,delta);if(delta>tolerance)throw std::runtime_error("mixed UBO byte/stride mismatch");}}
static void additional(ProbeSDL &backend,ProbeGL &gl,const char *wavelet,const char *mixed,const char *retro,const char *cache,size_t &compared,int &worst) {
    // Link every prepared startup shader on the actual GL driver, including shaders
    // not yet reached by script initialization. Conversion alone cannot verify links.
    std::ifstream table(cache);std::string row;size_t linked=0;
    while(std::getline(table,row)){auto pos=row.rfind('\t');if(pos==std::string::npos)throw std::runtime_error("bad test cache");gl.compile(read(row.substr(pos+1).c_str()));++linked;}
    if(linked!=44)throw std::runtime_error("expected 44 startup shader programs");
    // Avoid half-integer CRT round thresholds after rasterizer interpolation.
    // This grid gives x fractions .25/.75 and odd thirty-seconds in y.
    int w=256,h=128;Pixels input((size_t)w*h*4);
    for(int y=0;y<h;++y)for(int x=0;x<w;++x){size_t i=((size_t)y*w+x)*4;input[i]=x;input[i+1]=y;input[i+2]=(x+y)/2;input[i+3]=255;}
    SDL_Surface *surface=SDL_CreateSurfaceFrom(w,h,SDL_PIXELFORMAT_RGBA32,input.data(),w*4);
    std::unique_ptr<SDL_Texture,void(*)(SDL_Texture*)> source(SDL_CreateTextureFromSurface(backend.renderer(),surface),SDL_DestroyTexture);SDL_DestroySurface(surface);
    std::unique_ptr<SDL_Texture,void(*)(SDL_Texture*)> target(SDL_CreateTexture(backend.renderer(),SDL_PIXELFORMAT_RGBA32,SDL_TEXTUREACCESS_TARGET,w,h),SDL_DestroyTexture);
    if(!source || !target)throw std::runtime_error(SDL_GetError());
    UniformBindings bindings;
    auto constants=gl.compile(read(mixed));
    for(int test=0;test<3;++test){bindings.configure(test==1);constants->clear();
        std::vector<float> values(test==2?5:32,0);values[0]=1;values[1]=2;values[2]=test==1?0:1;values[3]=test==0?0.75f:1;values[4]=test==0?0.25f:1;
        if(test<2){values[12]=test==0?0.5f:0.25f;values[25]=test==0?0.75f:0.125f;}
        for(float value:values)constants->push(value);
        Pixels actual=gl.render(*constants,source.get(),target.get(),w,h,{{1,1,1,1}});bindings.verify();
        compare(actual,test==0?std::array<float,4>{{0.25f,0.5f,0.75f,0.75f}}:test==1?std::array<float,4>{{0,0.25f,0.125f,1}}:std::array<float,4>{{1,0,0,1}},1,compared,worst);
    }
    auto wave=gl.compile(read(wavelet));std::array<float,4> color={{0.6f,0.8f,0.7f,0.5f}};
    for(int frame:{0,100,600}){wave->clear();wave->push(bitfloat(frame));wave->push(0.15f);Pixels actual=gl.render(*wave,source.get(),target.get(),w,h,color);bindings.verify();
        for(int y=0;y<h;++y)for(int x=0;x<w;++x){float u=(x+0.5f)/w,v=(y+0.5f)/h,dx=u-0.9f,dy=v-0.9f,dist=std::sqrt(dx*dx+dy*dy);
            float power=(std::sin(dist*50+frame/10.0f)*0.5f+0.5f)*0.15f*(1-dist);
            auto expected=sample(input,w,h,(int)std::floor((u*(1-power)+0.9f*power)*w),(int)std::floor((v*(1-power)+0.9f*power)*h));
            for(int c=0;c<4;++c){int value=(int)std::lround(clamp(expected[c]*color[c])*255),delta=std::abs(value-actual[((size_t)y*w+x)*4+c]);++compared;worst=std::max(worst,delta);if(delta>2)throw std::runtime_error("wavelet CPU/GPU mismatch");}
        }
    }
    auto crt=gl.compile(read(retro));Pixels actual=gl.render(*crt,source.get(),target.get(),w,h,{{1,1,1,1}});bindings.verify();
    for(int y=0;y<h;++y)for(int x=0;x<w;++x){auto expected=sample(input,w,h,x,y);float py=std::nearbyint(((y+0.5f)/h)*1080+0.5f),px=std::nearbyint(((x+0.5f)/w)*1920+0.5f);
        for(int c=0;c<4;++c){if(c<3){expected[c]-=std::fmod(py,3)==0?0.14f:(c==(int)std::fmod(px,3)?0:0.09f);expected[c]+=0.025f;}
            int value=(int)std::lround(clamp(expected[c])*255),delta=std::abs(value-actual[((size_t)y*w+x)*4+c]);++compared;worst=std::max(worst,delta);if(delta>2)throw std::runtime_error("retro CRT CPU/GPU mismatch x="+std::to_string(x)+" y="+std::to_string(y));}
    }
    std::cout<<"SHADER_EXTENDED programs="<<linked<<" mixed_cases=3 wavelet_cases=3 CRT_cases=1 UBO_state=range/base/generic_verified\n";
}
int main(int argc,char **argv) {
    if(argc!=8){std::cerr<<"usage: test_shader_runtime input-guide.gl330.frag font-border.gl330.frag outdir wavelet.frag mixed.frag retro.frag cache.tsv\n";return 2;}
    try {
        ProbeSDL backend;backend.init(false);ProbeGL &gl=backend.gl();auto guideShader=gl.compile(read(argv[1])),borderShader=gl.compile(read(argv[2]));
        size_t compared=0;int worst=0;
        for(int test=0;test<4;++test){bool inputGuide=test<2;int w=inputGuide?640:64,h=inputGuide?360:32;Pixels input((size_t)w*h*4,0);
            for(int y=0;y<h;++y)for(int x=0;x<w;++x){size_t i=((size_t)y*w+x)*4;
                if(inputGuide){if((x>=100 && x<125 && y>=60 && y<92) || (x>=360 && x<385 && y>=190 && y<211)){input[i]=128;input[i+1]=64;input[i+2]=192;input[i+3]=255;}}
                else if(x>=18 && x<44 && y>=8 && y<23){input[i]=((x+y)%5==0)?150:255;input[i+1]=100;input[i+2]=200;input[i+3]=255;}
            }
            SDL_Surface *surface=SDL_CreateSurfaceFrom(w,h,SDL_PIXELFORMAT_RGBA32,input.data(),w*4);if(!surface)throw std::runtime_error(SDL_GetError());
            std::unique_ptr<SDL_Texture,void(*)(SDL_Texture*)> source(SDL_CreateTextureFromSurface(backend.renderer(),surface),SDL_DestroyTexture);SDL_DestroySurface(surface);
            std::unique_ptr<SDL_Texture,void(*)(SDL_Texture*)> target(SDL_CreateTexture(backend.renderer(),SDL_PIXELFORMAT_RGBA32,SDL_TEXTUREACCESS_TARGET,w,h),SDL_DestroyTexture);
            if(!source || !target)throw std::runtime_error(SDL_GetError());
            auto &shader=inputGuide?*guideShader:*borderShader;shader.clear();float parameter=inputGuide?(test==0?0.7f:0.35f):(test==2?2.25f:0.0f);
            if(!inputGuide){shader.push(1.0f/w);shader.push(1.0f/h);}shader.push(parameter);
            std::array<float,4> color={0.6f,0.8f,0.7f,0.5f};Pixels actual=gl.render(shader,source.get(),target.get(),w,h,color);
            for(int y=0;y<h;++y)for(int x=0;x<w;++x){auto expected=inputGuide?guide(input,w,h,x,y,color,parameter):border(input,w,h,x,y,color,parameter);
                for(int channel=0;channel<4;++channel){int value=(int)std::lround(clamp(expected[channel])*255),got=actual[((size_t)y*w+x)*4+channel],delta=std::abs(value-got);worst=std::max(worst,delta);++compared;
                    if(delta>2)throw std::runtime_error("shader pixel mismatch test="+std::to_string(test)+" x="+std::to_string(x)+" y="+std::to_string(y)+" c="+std::to_string(channel)+" expected="+std::to_string(value)+" actual="+std::to_string(got));}
            }
            save(std::string(argv[3])+"/shader-"+std::to_string(test)+".png",actual,w,h);
        }
        additional(backend,gl,argv[4],argv[5],argv[6],argv[7],compared,worst);
        // Verify SDL still draws correctly after the direct GL passes.
        backend.clear(20,30,40,255);SDL_Texture *dot=backend.dot();SDL_SetTextureColorMod(dot,210,60,40);backend.draw(dot,20,30,80,50);SDL_DestroyTexture(dot);backend.verify_test_pixels();backend.capture(std::string(argv[3])+"/sdl-after-shaders.png");backend.present();
        std::cout<<"SHADER_CHECK cases=11 channels="<<compared<<" max_byte_error="<<worst<<" SDL_state=verified\n";return 0;
    }catch(const std::exception &e){std::cerr<<e.what()<<"\n";return 1;}
}
