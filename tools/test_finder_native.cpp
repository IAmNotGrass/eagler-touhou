// Execute native .index cursor advancement with synthetic MSVC string storage.
// Initial cursor/name state follows the original finder constructor; no Win32
// directory calls, module initialization, or original game process are used.
#include <asm/ldt.h>
#include <sys/syscall.h>
#include <sys/mman.h>
#include <unistd.h>
#include <cstdint>
#include <cstring>
#include <fstream>
#include <iostream>
#include <vector>
#include <stdexcept>
using Bytes=std::vector<unsigned char>;
static void require(bool ok,const char *s){if(!ok)throw std::runtime_error(s);}
static uint32_t get(const Bytes &b,size_t n){uint32_t x;std::memcpy(&x,b.data()+n,4);return x;}
static void put(Bytes &b,size_t n,uint32_t x){std::memcpy(b.data()+n,&x,4);}
int main(int argc,char **argv){try{
    require(argc==2,"usage: test_finder_native system.avs");std::ifstream f(argv[1],std::ios::binary);Bytes b((std::istreambuf_iterator<char>(f)),{});require(b.size()>0x34c00,"module missing");
    auto module=(unsigned char*)mmap((void*)0xf830000,b.size(),PROT_READ|PROT_WRITE,MAP_PRIVATE|MAP_ANONYMOUS|MAP_FIXED_NOREPLACE,-1,0);require(module!=MAP_FAILED,"native map");std::memcpy(module,b.data(),b.size());
    uint32_t pe=get(b,0x3c);unsigned sections=b[pe+6]|b[pe+7]<<8,opt=b[pe+20]|b[pe+21]<<8;
    for(unsigned i=0;i<sections;i++){size_t s=pe+24+opt+i*40;if(get(b,s+36)&0x20000000)require(mprotect(module+get(b,s+12),(get(b,s+8)+4095)&~4095u,PROT_READ|PROT_EXEC)==0,"executable section");}
    uint32_t seh[16]={};user_desc tls={};tls.entry_number=-1;tls.base_addr=(uint32_t)seh;tls.limit=sizeof(seh)-1;tls.seg_32bit=1;tls.useable=1;require(syscall(SYS_set_thread_area,&tls)==0,"native SEH segment");
    unsigned short saved,selector=(tls.entry_number<<3)|3;asm volatile("mov %%fs,%0":"=r"(saved));asm volatile("mov %0,%%fs"::"r"(selector));
    // This method ignores ECX and pops its one stack argument; bool is in AL.
    auto advance=(unsigned char(__attribute__((stdcall))*)(void*))(module+0x2c80);size_t checks=0;
    for(unsigned count:{0u,1u,2u,7u,158u}){
        Bytes handle(0x370,0),strings(count*24,0);std::vector<std::string> names;
        for(unsigned i=0;i<count;i++)names.push_back(i%2?"long_filename_"+std::to_string(i)+".wav":"s"+std::to_string(i)+".wav");
        for(unsigned i=0;i<count;i++){size_t n=i*24;if(names[i].size()<=15){std::memcpy(strings.data()+n,names[i].c_str(),names[i].size()+1);put(strings,n+20,15);}else{put(strings,n,(uint32_t)names[i].c_str());put(strings,n+20,names[i].size());}put(strings,n+16,names[i].size());}
        put(handle,0x360,(uint32_t)strings.data());put(handle,0x364,(uint32_t)strings.data()+strings.size());put(handle,0x368,(uint32_t)strings.data()+strings.size());
        if(count)std::strcpy((char*)handle.data(),names[0].c_str());
        for(unsigned i=0;i<count+3;i++){
            bool ok=advance(handle.data());require(ok==(i<count),"native advancement boolean");
            require(get(handle,0x36c)==(i<count?i+1:count),"native cursor");
            std::string current=(char*)handle.data();require(current==(count?names[i<count?i:count-1]:""),"native name buffer/exhaustion");++checks;
        }
    }
    require(!advance(nullptr),"native null finder");asm volatile("mov %0,%%fs"::"r"(saved));munmap(module,b.size());
    std::cout<<"FINDER_NATIVE checks="<<checks+1<<" capacities=5 first_name_repeated=true exhausted_name_retained=true null=false strings=SSO_and_heap\n";return 0;
}catch(const std::exception &e){std::cerr<<e.what()<<"\n";return 1;}}
