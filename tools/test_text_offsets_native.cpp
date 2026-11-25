// Isolated native character map/parser/layout/floor checks; OS/font allocation
// boundaries are adapters. No original module initializer or game process runs.
#include "probe_text.hpp"
#include <asm/ldt.h>
#include <sys/syscall.h>
#include <unistd.h>
#include <sys/mman.h>
#include <cstring>
#include <fstream>
#include <iostream>
#include <cstdlib>
using Bytes=std::vector<unsigned char>;
static void require(bool ok,const char *what){if(!ok)throw std::runtime_error(what);}
static uint32_t get(const void *p,size_t n){uint32_t x;std::memcpy(&x,(const char*)p+n,4);return x;}
static void put(void *p,size_t n,uint32_t x){std::memcpy((char*)p+n,&x,4);}
static float number(const void *p,size_t n){float x;std::memcpy(&x,(const char*)p+n,4);return x;}
static void number(void *p,size_t n,float x){std::memcpy((char*)p+n,&x,4);}
static std::vector<void*> allocations;
static void *__attribute__((thiscall,force_align_arg_pointer)) allocate(void*,size_t n){void *p=std::calloc(1,n);if(!p)std::abort();allocations.push_back(p);return p;}
static char *__attribute__((thiscall)) next_character(void*,const char *p,int codepage){if(codepage!=65001)std::abort();unsigned char c=*p;return (char*)p+(!c?0:c<128?1:c<224?2:c<240?3:4);}
static void *__attribute__((thiscall)) no_font(void*,const char*,int,void*,void*){return nullptr;}
struct TLS {
    uint32_t data[16]={};unsigned short old_fs;user_desc descriptor={};
    TLS(){asm volatile("mov %%fs,%0":"=r"(old_fs));descriptor.entry_number=-1;descriptor.base_addr=(uint32_t)data;descriptor.limit=sizeof(data)-1;descriptor.seg_32bit=1;descriptor.useable=1;
        require(syscall(SYS_set_thread_area,&descriptor)==0,"native SEH segment");unsigned short selector=(descriptor.entry_number<<3)|3;asm volatile("mov %0,%%fs"::"r"(selector));}
    ~TLS(){asm volatile("mov %0,%%fs"::"r"(old_fs));}
};
struct Text {
    Bytes object=Bytes(0x20,0),state=Bytes(0x4b8,0),head=Bytes(0x24,0);
    Text(){put(object.data(),0x14,(uint32_t)state.data());for(int i=0;i<3;i++)put(head.data(),i*4,(uint32_t)head.data());head[12]=head[13]=1;put(state.data(),0x4ac,(uint32_t)head.data());put(state.data(),0x450,65001);put(state.data(),8,16);number(state.data(),0x464,-1);number(state.data(),0x468,-1);}
};
int main(int argc,char **argv){try{
    require(argc==2,"usage: test_text_offsets_native composition.avs");std::ifstream f(argv[1],std::ios::binary);Bytes b((std::istreambuf_iterator<char>(f)),{});require(b.size()>0x41000,"module missing");
    unsigned char *module=(unsigned char*)mmap((void*)0xf370000,b.size(),PROT_READ|PROT_WRITE,MAP_PRIVATE|MAP_ANONYMOUS|MAP_FIXED_NOREPLACE,-1,0);require(module!=MAP_FAILED,"native map");std::memcpy(module,b.data(),b.size());
    uint32_t pe=get(b.data(),0x3c);unsigned sections=b[pe+6]|b[pe+7]<<8,opt=b[pe+20]|b[pe+21]<<8;
    for(unsigned i=0;i<sections;i++){size_t s=pe+24+opt+i*40;if(get(b.data(),s+36)&0x20000000)require(mprotect(module+get(b.data(),s+12),(get(b.data(),s+8)+4095)&~4095u,PROT_READ|PROT_EXEC)==0,"native executable section");}
    void *allocator_table[4]={},*character_table[7]={},*font_table[16]={};void **allocator=allocator_table,**characters=character_table,**font=font_table;
    allocator_table[3]=(void*)allocate;character_table[6]=(void*)next_character;font_table[15]=(void*)no_font;
    put(module,0x40cac,(uint32_t)&allocator);put(module,0x40c8c,(uint32_t)&characters);put(module,0x40cd8,(uint32_t)&font);
    using Set=int(__attribute__((thiscall))*)(void*,const char*,float,float);auto set=(Set)(module+0x5230);
    using Parse=void*(__attribute__((thiscall))*)(void*,char*,void*);auto parse=(Parse)(module+0x5460);
    using Layout=int(__attribute__((thiscall))*)(void*,void*);auto layout=(Layout)(module+0x5b10);
    using Floor=double(*)(double);auto native_floor=(Floor)(module+0x2f6c0);
    TLS tls;Text a,c;probe_text::Options own;size_t checks=0;
    const char *keys[]={"Aextra","噴興","émore","😀tail","\\n",""};const char *single[]={"A","噴","é","😀","\\",""};
    for(int round=0;round<24;round++)for(int i=0;i<6;i++){
        float x=(round-12)*0.25f+i,y=(12-round)*0.5f-i;require(set(a.object.data(),keys[i],x,y)==0,"native setter");own.set_character_offset(keys[i],x,y);
        uint32_t style[9]={};std::string input=single[i];void *run=parse(a.object.data(),&input[0],style);if(i==5){require(!run,"empty parse");continue;}
        auto delta=own.character_offsets.at(probe_text::character_key(single[i]));require(number(run,0x6c)==delta.x && number(run,0x70)==delta.y,"native offset map/first-character mismatch");
        require(set(a.object.data(),keys[i],x+1,y-1)==0,"native overwrite");require(number(run,0x6c)==x && number(run,0x70)==y,"native changes existing run");
        void *independent=parse(c.object.data(),&input[0],style);require(number(independent,0x6c)==0 && number(independent,0x70)==0,"native instance separation");
        // Fake only font metrics; execute the original alignment and dimensions.
        number(run,0x1c,11);number(run,0x20,16);require(layout(a.object.data(),run)==0,"native layout");require(number(a.state.data(),0x498)==11 && number(a.state.data(),0x49c)==16 && number(run,0x3c)==0 && number(run,0x40)==0,"offset affects logical metrics");++checks;
    }
    for(int i=-128;i<=128;i++){float logical=i*0.125f,offset=(i%13)*0.2f;volatile float sum=logical+offset;require(probe_text::ink_position(logical,offset,-3)==native_floor(sum)-3,"native pixel floor mismatch");++checks;}
    for(void *p:allocations)std::free(p);munmap(module,b.size());std::cout<<"TEXT_OFFSETS_NATIVE checks="<<checks<<" map_updates=144 utf8_lengths=4 first_character=true run_copy=true instance_local=true layout_unchanged=true floor=exact\n";return 0;
}catch(const std::exception &e){std::cerr<<e.what()<<"\n";return 1;}}
