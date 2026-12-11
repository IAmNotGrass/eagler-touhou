// Differential test against the user's original x86 ripple step and rand code.
// Never calls the game/module entry point. TLS and texture locking are isolated
// adapters; all simulation and random-number instructions remain original.
#include "probe_ripple.hpp"
#include <array>
#include <cstring>
#include <fstream>
#include <iostream>
#include <iterator>
#include <memory>
#include <stdexcept>
#include <string>
#include <sys/mman.h>
using Bytes=std::vector<unsigned char>;
static Bytes read(const std::string &p){std::ifstream f(p,std::ios::binary);if(!f)throw std::runtime_error(p);return Bytes((std::istreambuf_iterator<char>(f)),{});}
static uint32_t get(const Bytes &b,size_t offset){uint32_t v;std::memcpy(&v,b.data()+offset,4);return v;}
static void put(Bytes &b,size_t offset,uint32_t value){std::memcpy(b.data()+offset,&value,4);}
struct FakeTexture {void **table;Bytes pixels;FakeTexture():pixels(65536,0){}};
static int __attribute__((thiscall)) lock_texture(FakeTexture *self,void **bits,int,int,int,void *metadata){*bits=self->pixels.data();uint32_t pitch=256;std::memcpy(metadata,&pitch,4);return 0;}
static int __attribute__((thiscall)) unlock_texture(FakeTexture *){return 0;}
struct Original {
    unsigned char *module;
    uint32_t tls[32]={};void *table[8]={};
    using Step=int(__attribute__((thiscall))*)(void*);
    Step step;
    explicit Original(const char *path){
        Bytes bytes=read(path);if(bytes.size()!=0x1c000 || bytes[0]!='M' || bytes[1]!='Z')throw std::runtime_error("wrong original module");
        module=(unsigned char*)mmap((void*)0x013a0000,bytes.size(),PROT_READ|PROT_WRITE,MAP_PRIVATE|MAP_ANONYMOUS|MAP_FIXED_NOREPLACE,-1,0);
        if(module==MAP_FAILED)throw std::runtime_error("cannot reserve original module address");
        std::memcpy(module,bytes.data(),bytes.size());
        // Replace only Windows CRT's TLS accessor with `mov eax, tls; ret`.
        // Original rand code at +0x6010 still updates tls+0x18 itself.
        module[0x75a8]=0xb8;uint32_t pointer=(uint32_t)tls;std::memcpy(module+0x75a9,&pointer,4);module[0x75ad]=0xc3;
        if(mprotect(module+0x1000,0xe000,PROT_READ|PROT_EXEC))throw std::runtime_error("cannot enable original simulation code");
        step=reinterpret_cast<Step>(module+0x1b80);table[6]=(void*)lock_texture;table[7]=(void*)unlock_texture;
    }
    void controls(const probe_ripple::Shared &shared){tls[6]=shared.seed;std::memcpy(module+0x183b0,&shared.x,4);std::memcpy(module+0x183c4,&shared.y,4);}
    void verify(const probe_ripple::Shared &shared){if(tls[6]!=shared.seed || std::memcmp(module+0x183b0,&shared.x,4) || std::memcmp(module+0x183c4,&shared.y,4))throw std::runtime_error("native RNG/global coordinate mismatch");}
    ~Original(){munmap(module,0x1c000);}
};
struct Instance {
    Bytes state;std::array<uint32_t,6> object={{}};FakeTexture texture;
    Instance(Original &original,const probe_ripple::State &own):state(0x802e8,0){
        texture.table=original.table;put(state,0x1c,(uint32_t)&texture);object[5]=(uint32_t)state.data();
        for(int j=0;j<2;++j)std::memcpy(state.data()+0x2d4+j*0x40000,own.buffers[j].data(),0x40000);
        put(state,0x802d4,own.phase);put(state,0x802d8,(uint32_t)own.countdown);put(state,0x802dc,own.ticks);
        put(state,0x802e0,(uint32_t)(state.data()+0x2d4+(1-own.output)*0x40000));
        put(state,0x802e4,(uint32_t)(state.data()+0x2d4+own.output*0x40000));
    }
    void compare(const probe_ripple::State &own){
        for(int j=0;j<2;++j)if(std::memcmp(state.data()+0x2d4+j*0x40000,own.buffers[j].data(),0x40000)){
            for(int i=0;i<65536;++i)if(std::memcmp(state.data()+0x2d4+j*0x40000+i*4,&own.buffers[j][i],4))throw std::runtime_error("float state mismatch tick="+std::to_string(own.ticks)+" buffer="+std::to_string(j)+" index="+std::to_string(i));
        }
        if(texture.pixels!=own.pixels || get(state,0x802d4)!=own.phase || get(state,0x802dc)!=own.ticks || get(state,0x802d8)!=(uint32_t)own.countdown)throw std::runtime_error("native ripple pixel/control mismatch");
    }
};
static void snapshot(probe_ripple::State &state,probe_ripple::Shared &shared,const char *dir){
    Bytes bytes=read(std::string(dir)+"/state.bin"),controls=read(std::string(dir)+"/control.bin");
    if(bytes.size()!=0x802e8 || controls.size()!=12)throw std::runtime_error("snapshot size");
    for(int j=0;j<2;++j)std::memcpy(state.buffers[j].data(),bytes.data()+0x2d4+j*0x40000,0x40000);
    state.phase=get(bytes,0x802d4);state.countdown=(int)get(bytes,0x802d8);state.ticks=get(bytes,0x802dc);state.output=(int)get(controls,0);
    shared.x=(int)get(controls,4);shared.y=(int)get(controls,8);
}
int main(int argc,char **argv){
    if(argc!=4)return 2;
    try{
        Original original(argv[1]);size_t frames=0;
        for(int test=0;test<7;++test){
            probe_ripple::State own;probe_ripple::Shared shared;
            if(test>=1 && test<=4)snapshot(own,shared,argv[2]);
            const uint32_t seeds[7]={1,0,1,0x80000000u,0xffffffffu,12345,17};shared.seed=seeds[test];
            if(test==5){uint32_t generator=42;for(auto &buffer:own.buffers)for(float &value:buffer){generator=generator*1664525u+1013904223u;value=((int)(generator%100001)-50000)/128.0f;}}
            if(test==6)own.ticks=0xfffffffeu;
            original.controls(shared);Instance native(original,own);
            for(int i=0;i<(test==0?128:64);++i){if(original.step(native.object.data())!=0)throw std::runtime_error("original step failed");own.step(shared);native.compare(own);original.verify(shared);if(test==0 && i==127){std::ofstream output(argv[3],std::ios::binary);output.write((const char*)native.texture.pixels.data(),native.texture.pixels.size());if(!output)throw std::runtime_error("native texture output failed");}++frames;}
        }
        // Shared native coordinates and RNG must also match across interleaved resources.
        probe_ripple::Shared shared;original.controls(shared);probe_ripple::State a,b;Instance na(original,a),nb(original,b);
        for(int i=0;i<96;++i){bool pick=(i%7)<3;auto &own=pick?a:b;auto &native=pick?na:nb;original.step(native.object.data());own.step(shared);native.compare(own);original.verify(shared);++frames;}
        std::cout<<"RIPPLE_NATIVE frames="<<frames<<" float_values="<<frames*131072<<" byte_values="<<frames*65536<<" exact=true cases=8 RNG=original TLS=adapter lock=adapter\n";
        return 0;
    }catch(const std::exception &e){std::cerr<<e.what()<<"\n";return 1;}
}
