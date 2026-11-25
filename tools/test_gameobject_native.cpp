// Isolated original x86 object tree and update instructions, with script and
// counter interfaces adapted. No module entrypoint or original game is run.
#include "probe_gameobject.hpp"
#include <cstring>
#include <fstream>
#include <iostream>
#include <iterator>
#include <sys/mman.h>
using Bytes=std::vector<unsigned char>;
static uint32_t read32(const Bytes &b,size_t n){uint32_t v;memcpy(&v,b.data()+n,4);return v;}
static void write32(Bytes &b,size_t n,uint32_t v){memcpy(b.data()+n,&v,4);}
static std::vector<int> trace;
struct Object {void **vtable;int label;uint32_t group;};
struct Link {Object *object=nullptr;Link *prev=nullptr,*next=nullptr,*parent=nullptr,*child=nullptr,*last=nullptr;};
static int __attribute__((thiscall,force_align_arg_pointer)) interactive(Object *o,int){trace.push_back(o->label*10+1);return 0;}
static int __attribute__((thiscall,force_align_arg_pointer)) determination(Object *o,int){trace.push_back(o->label*10+2);return 0;}
static int __attribute__((thiscall,force_align_arg_pointer)) plot(Object *o,int){trace.push_back(o->label*10+3);return 0;}
static uint32_t __attribute__((thiscall)) group(Object *o){return o->group;}
static int __attribute__((thiscall)) counter(void*,int){return 0;}
static void require(bool good,const char *what){if(!good)throw std::runtime_error(what);}
int main(int argc,char **argv){if(argc!=2)return 2;HSQUIRRELVM v=nullptr;try{
    std::ifstream file(argv[1],std::ios::binary);Bytes bytes((std::istreambuf_iterator<char>(file)),{});require(bytes.size()>0x1e350,"native module truncated");
    unsigned char *module=(unsigned char*)mmap((void*)0x0f3c0000,bytes.size(),PROT_READ|PROT_WRITE,MAP_PRIVATE|MAP_ANONYMOUS|MAP_FIXED_NOREPLACE,-1,0);require(module!=MAP_FAILED,"native mapping");memcpy(module,bytes.data(),bytes.size());
    uint32_t pe=read32(bytes,0x3c);unsigned count=bytes[pe+6]|bytes[pe+7]<<8,opt=bytes[pe+20]|bytes[pe+21]<<8;
    for(unsigned i=0;i<count;++i){size_t s=pe+24+opt+i*40;if(read32(bytes,s+36)&0x20000000)require(mprotect(module+read32(bytes,s+12),(read32(bytes,s+8)+4095)&~4095u,PROT_READ|PROT_EXEC)==0,"native RX");}
    void *counter_table[4]={nullptr,nullptr,nullptr,(void*)counter};void **count_object=counter_table;uint32_t p=(uint32_t)&count_object;memcpy(module+0x1e308,&p,4);memcpy(module+0x1e328,&p,4);p=0;memcpy(module+0x1e31c,&p,4);
    void *object_table[14]={};object_table[5]=(void*)interactive;object_table[6]=(void*)determination;object_table[7]=(void*)plot;object_table[11]=(void*)group;
    using Tick=int(__attribute__((thiscall))*)(void*);using Attach=int(__attribute__((thiscall))*)(void*,Link*,Link*);using Detach=int(__attribute__((thiscall))*)(void*,Link*);
    using Relation=Link*(__attribute__((stdcall))*)(Link*);
    auto tick=(Tick)(module+0x2140),draw=(Tick)(module+0x2230);auto attach=(Attach)(module+0x1fc0);auto detach=(Detach)(module+0x1be0);
    const int offsets[]={0x2070,0x2090,0x20b0,0x2120,0x20d0};
    v=sq_open(1024);const char *setup="calls<-[];make<-function(name,id){return {label=id,interactive=function(){::calls.append(label*10+1);},determination=function(){::calls.append(label*10+2);},plot=function(){::calls.append(label*10+3);}};}";
    require(SQ_SUCCEEDED(sq_compilebuffer(v,setup,strlen(setup),"test",SQTrue)),"compile");sq_pushroottable(v);require(SQ_SUCCEEDED(sq_call(v,1,SQFalse,SQTrue)),"setup");sq_settop(v,0);
    size_t relations=0,events=0;
    for(int test=0;test<256;++test){
        ProbeGameObjects world;world.initialize(v);sq_pushroottable(v);sq_pushstring(v,"make",-1);sq_get(v,-2);world.register_factory(v,"test",-1,-2);sq_settop(v,0);
        Link sentinel;Link links[6];Object objects[6];Bytes manager(0x40,0);write32(manager,0,(uint32_t)(module+0x1b0a4));write32(manager,0x10,(uint32_t)&sentinel);write32(manager,0x14,(uint32_t)&sentinel);write32(manager,0x38,0xefffffff);
        for(int i=0;i<6;++i){objects[i]={object_table,i+1,(uint32_t)(1u<<((i+test)%8))};links[i].object=&objects[i];attach(manager.data(),nullptr,&links[i]);sq_pushinteger(v,i+1);require(world.spawn(v,"test",-1)==1,"spawn");sq_settop(v,0);world.set_group(i+1,objects[i].group);}
        for(int i=1;i<6;++i)if(test&(1<<(i-1))){int parent=(i-1)/2;attach(manager.data(),&links[parent],&links[i]);world.add_child(parent+1,i+1);}
        if(test&32){detach(manager.data(),&links[5]);world.detach(6);}
        for(int i=0;i<6;++i)for(int kind=0;kind<5;++kind){auto original=((Relation)(module+offsets[kind]))(&links[i]);uint32_t expected=original&&original!=&sentinel?(uint32_t)(original-links+1):0;if(world.relation(i+1,kind)!=expected)throw std::runtime_error("native tree relation mismatch case="+std::to_string(test)+" node="+std::to_string(i)+" kind="+std::to_string(kind)+" native="+std::to_string(expected)+" own="+std::to_string(world.relation(i+1,kind)));++relations;}
        int limit=test%4-1,stop=test%3;uint32_t mask=(test&1)?0x55:0xaa;world.limit(limit,mask);world.stop(stop);write32(manager,0x34,limit);write32(manager,0x38,mask);write32(manager,0x3c,stop);
        for(int frame=0;frame<4;++frame){
            sq_pushroottable(v);sq_pushstring(v,"calls",-1);sq_get(v,-2);sq_clear(v,-1);sq_settop(v,0);trace.clear();tick(manager.data());draw(manager.data());world.interactive(v);world.plot(v);
            sq_pushroottable(v);sq_pushstring(v,"calls",-1);sq_get(v,-2);require(sq_getsize(v,-1)==(SQInteger)trace.size(),"native phase length");
            for(size_t i=0;i<trace.size();++i){sq_pushinteger(v,i);sq_get(v,-2);SQInteger actual;sq_getinteger(v,-1,&actual);sq_pop(v,1);require(actual==trace[i],"native callback phase order");++events;}sq_settop(v,0);
            uint32_t active=read32(manager,0x3c)>0?0:read32(manager,0x38);require(world.active_group()==active,"native active group");
        }
        world.close();
    }
    sq_close(v);v=nullptr;munmap(module,bytes.size());std::cout<<"GAMEOBJECT_NATIVE cases=256 frames=1024 relations="<<relations<<" callback_events="<<events<<" tree=exact phases=exact group_stop=exact original_instructions=true\n";return 0;
}catch(const std::exception &e){std::cerr<<e.what()<<"\n";if(v)sq_close(v);return 1;}}
