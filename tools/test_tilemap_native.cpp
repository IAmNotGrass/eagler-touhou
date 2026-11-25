// Actual x86 tile grid/property/visible-region instructions. Only mutex and
// renderer methods are adapters; no original initializer or game process runs.
#include "probe_tilemap.hpp"
#include <asm/ldt.h>
#include <sys/syscall.h>
#include <sys/mman.h>
#include <unistd.h>
#include <fstream>
#include <iostream>
using Bytes=std::vector<char>;
static void put(void *p,size_t off,uint32_t n){memcpy((char*)p+off,&n,4);}
static void number(void *p,size_t off,float n){memcpy((char*)p+off,&n,4);}
static int mutex(void*){return 0;}
static std::vector<probe_tilemap::Draw> trace;
struct FakeSprite {void **vtable;uint16_t id;float x,y,sx,sy;};
static int __attribute__((thiscall)) reset(FakeSprite *s){s->sx=s->sy=1;return 0;}
static int __attribute__((thiscall,force_align_arg_pointer)) translate(FakeSprite *s,float x,float y,float){s->x=x;s->y=y;return 0;}
static int __attribute__((thiscall,force_align_arg_pointer)) color(FakeSprite*,float,float,float){return 0;}
static int __attribute__((thiscall,force_align_arg_pointer)) blend(FakeSprite*,int mode,float alpha){probe_tilemap::require(mode==1&&alpha==1,"native layer blend");return 0;}
static int __attribute__((thiscall,force_align_arg_pointer)) scale(FakeSprite *s,float x,float y,float){s->sx=x;s->sy=y;return 0;}
static int __attribute__((thiscall,force_align_arg_pointer)) draw(FakeSprite *s){trace.push_back({s->id,s->x,s->y});return 0;}
int main(int argc,char **argv){try{
    using namespace probe_tilemap;require(argc==2,"usage: test_tilemap_native tilemap.avs");std::ifstream input(argv[1],std::ios::binary);Bytes bytes((std::istreambuf_iterator<char>(input)),{});require(bytes.size()>0x22690,"native module missing");
    auto module=(char*)mmap((void*)0xf3f0000,bytes.size(),PROT_READ|PROT_WRITE,MAP_PRIVATE|MAP_ANONYMOUS|MAP_FIXED_NOREPLACE,-1,0);require(module!=MAP_FAILED,"native mapping");memcpy(module,bytes.data(),bytes.size());
    for(size_t off:{0x8436u,0x8447u}){module[off]=(char)0xb8;put(module,off+1,(uint32_t)mutex);module[off+5]=(char)0xff;module[off+6]=(char)0xe0;}
    uint32_t pe=u32(bytes,0x3c);unsigned sections=u16(bytes,pe+6),optional=u16(bytes,pe+20);for(unsigned i=0;i<sections;++i){size_t h=pe+24+optional+i*40;if(u32(bytes,h+36)&0x20000000)require(mprotect(module+u32(bytes,h+12),(u32(bytes,h+8)+4095)&~4095u,PROT_READ|PROT_EXEC)==0,"native RX");}
    uint32_t seh[16]={};user_desc tls={};tls.entry_number=-1;tls.base_addr=(uint32_t)seh;tls.limit=sizeof(seh)-1;tls.seg_32bit=1;tls.useable=1;require(syscall(SYS_set_thread_area,&tls)==0,"SEH descriptor");unsigned short saved,selector=(tls.entry_number<<3)|3;asm volatile("mov %%fs,%0":"=r"(saved));asm volatile("mov %0,%%fs"::"r"(selector));
    State s;s.cols=9;s.rows=7;s.grid=32;s.layers.resize(1);s.layers[0].resize(63,65535);for(int i=0;i<4;++i)s.chips.emplace(i,Chip());
    Bytes context(0x20060,0),layer(0x90,0),cells(63*24,0),records(4*0x78,0),chip(24,0);put(context.data(),0x48,(uint32_t)records.data());for(int i=0;i<65536;++i){uint16_t value=i<4?i:65535;memcpy(context.data()+0x54+i*2,&value,2);}
    put(context.data(),0x10,s.cols);put(context.data(),0x14,s.rows);put(context.data(),0x18,s.grid);put(layer.data(),0x44,(uint32_t)context.data());put(layer.data(),0x48,(uint32_t)cells.data());put(chip.data(),0x10,(uint32_t)context.data());
    using Member=int(__attribute__((thiscall))*)(void*);using Set=int(__attribute__((thiscall))*)(void*,int,int,uint16_t);using Get=uint16_t(__attribute__((thiscall))*)(void*,int,int);using At=int(__attribute__((thiscall))*)(void*,int);using Rect=int(__attribute__((thiscall))*)(void*,int*,int*,int*,int*);
    auto native_put=(Set)(module+0x4050);auto native_get=(Get)(module+0x40e0);auto native_draw=(Member)(module+0x4430),native_clear=(Member)(module+0x3fd0);size_t grid_checks=0,properties=0,draws_checked=0;
    uint32_t seed=0x1751234;auto random=[&](){seed=seed*1664525u+1013904223u;return seed;};
    for(int i=0;i<2400;++i){int x=(int)(random()%13)-2,y=(int)(random()%11)-2;uint16_t id=random()%7==0?65535:random()%4;native_put(layer.data(),x,y,id);s.put(0,x,y,id);require(native_get(layer.data(),x,y)==s.get(0,x,y),"native grid put/get");++grid_checks;}
    for(int round=0;round<64;++round)for(int id=0;id<4;++id){put(chip.data(),0x14,id);for(int k=0;k<27;++k){s.chips[id].fields[k]=(int32_t)random();put(records.data(),id*0x78+8+k*4,(uint32_t)s.chips[id].fields[k]);}
        auto &f=s.chips[id].fields;require(((Member)(module+0x16c0))(chip.data())==f[0],"native shape");require(((Member)(module+0x18e0))(chip.data())==f[5],"native mask");require(((Member)(module+0x1970))(chip.data())==f[6],"native barrier");properties+=3;
        int x,y,w,h;((Rect)(module+0x1820))(chip.data(),&x,&y,&w,&h);require(x==f[1]&&y==f[2]&&w==f[3]&&h==f[4],"native chip rect");properties+=4;
        for(int k=0;k<10;++k){require(((At)(module+0x1ac0))(chip.data(),k)==f[7+k],"native chip flag");require(((At)(module+0x1c90))(chip.data(),k)==f[17+k],"native chip value");properties+=2;}
    }
    void *table[13]={};table[4]=(void*)reset;table[6]=(void*)color;table[7]=(void*)blend;table[10]=(void*)scale;table[11]=(void*)translate;table[12]=(void*)draw;FakeSprite sprites[4];for(int i=0;i<4;++i){sprites[i]={table,(uint16_t)i,0,0,1,1};records[i*0x78]=1;put(records.data(),i*0x78+4,(uint32_t)&sprites[i]);}
    for(int round=0;round<512;++round){std::array<float,4> clip={{(int)(random()%300)-60.25f,(int)(random()%200)-40.5f,(float)(random()%260+1),(float)(random()%200+1)}};std::array<float,2> movement={{(int)(random()%96)-48.125f,(int)(random()%96)-48.25f}},scaling={{round&1?-1.25f:0.75f,round&2?1.5f:0.5f}};
        for(int i=0;i<4;++i)number(layer.data(),0x4c+i*4,clip[i]);number(layer.data(),0x5c,movement[0]);number(layer.data(),0x60,movement[1]);number(layer.data(),0x70,scaling[0]);number(layer.data(),0x74,scaling[1]);layer[0x78]=(round&4)?1:0;
        trace.clear();native_draw(layer.data());auto expected=draws(s,0,clip,movement,scaling,(round&4)!=0);if(trace.size()!=expected.size())throw std::runtime_error("native tile visible count round="+std::to_string(round)+" native="+std::to_string(trace.size())+" own="+std::to_string(expected.size()));for(size_t i=0;i<trace.size();++i){if(!(trace[i].id==expected[i].id&&trace[i].x==expected[i].x&&trace[i].y==expected[i].y))throw std::runtime_error("native tile draw position/order round="+std::to_string(round)+" index="+std::to_string(i)+" id="+std::to_string(trace[i].id)+" expectedid="+std::to_string(expected[i].id)+" x="+std::to_string(trace[i].x)+" expectedx="+std::to_string(expected[i].x)+" y="+std::to_string(trace[i].y)+" expectedy="+std::to_string(expected[i].y));++draws_checked;}
    }
    native_clear(layer.data());for(int y=0;y<s.rows;++y)for(int x=0;x<s.cols;++x){require(native_get(layer.data(),x,y)==65535,"native layer clear");++grid_checks;}
    asm volatile("mov %0,%%fs"::"r"(saved));munmap(module,bytes.size());std::cout<<"TILEMAP_NATIVE grid="<<grid_checks<<" properties="<<properties<<" draw_cases=512 drawn_tiles="<<draws_checked<<" positions=exact order=exact original_instructions=true\n";return 0;
}catch(const std::exception &e){std::cerr<<e.what()<<"\n";return 1;}}
