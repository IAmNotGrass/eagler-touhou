// Run original commit/restore wrappers and entity setters against the pinned VM.
// The table-slot cache and quadtree unlink are adapters; no game process runs.
// Standard headers first: sqpcheader.h defines a `type` macro.
#include <functional>
#include <list>
#include <map>
#include <memory>
#include "sqpcheader.h"
#include "sqvm.h"
#include "probe_vspace.hpp"
#include <cstring>
#include <deque>
#include <vector>
#include <fstream>
#include <iostream>
#include <sys/mman.h>
using Bytes=std::vector<unsigned char>;
static void require(bool good,const char *msg){if(!good)throw std::runtime_error(msg);}
static uint32_t u32(const Bytes &b,size_t p){uint32_t n;memcpy(&n,b.data()+p,4);return n;}
static void put(void *p,size_t n,uint32_t x){memcpy((char*)p+n,&x,4);}
static std::deque<HSQOBJECT> slots;static unsigned revision=0;
static int __attribute__((thiscall)) version(void*,HSQUIRRELVM,int){return ++revision;}
static int __attribute__((thiscall)) slot(void*,HSQUIRRELVM v,SQInteger index,HSQOBJECT **result){
    SQInteger top=sq_gettop(v);HSQOBJECT key;sq_getstackobj(v,-1,&key);sq_push(v,index);sq_pushobject(v,key);
    int rc=sq_get(v,-2);*result=nullptr;if(SQ_SUCCEEDED(rc)){HSQOBJECT value;sq_getstackobj(v,-1,&value);slots.push_back(value);*result=&slots.back();}sq_settop(v,top);return rc;
}
static SQInteger __attribute__((thiscall)) integer(void*,HSQOBJECT *p){return sq_objtointeger(p);}
static SQFloat __attribute__((thiscall)) number(void*,HSQOBJECT *p){return sq_objtofloat(p);}
static int __attribute__((thiscall)) unlink_tree(void*,void*){return 0;}
static void execute(HSQUIRRELVM v,const char *source){require(SQ_SUCCEEDED(sq_compilebuffer(v,source,strlen(source),"fixture",SQTrue)),"compile");sq_pushroottable(v);require(SQ_SUCCEEDED(sq_call(v,1,SQFalse,SQTrue)),"fixture");sq_settop(v,0);}
static void table(HSQUIRRELVM v){sq_pushroottable(v);sq_pushstring(v,"object",-1);require(SQ_SUCCEEDED(sq_get(v,-2)),"fixture object");}
int main(int argc,char **argv){try{
 require(argc==2,"usage: test_vspace_native module.avs");std::ifstream f(argv[1],std::ios::binary);Bytes b((std::istreambuf_iterator<char>(f)),{});require(b.size()>0x64340,"module length");auto module=(unsigned char*)mmap((void*)0x1320000,b.size(),PROT_READ|PROT_WRITE,MAP_PRIVATE|MAP_ANONYMOUS|MAP_FIXED_NOREPLACE,-1,0);require(module!=MAP_FAILED,"mapping");memcpy(module,b.data(),b.size());
 // Keep every original entity setter, replacing only the quadtree-index removal.
 module[0x3aa0]=0xb8;put(module,0x3aa1,(uint32_t)unlink_tree);module[0x3aa5]=0xff;module[0x3aa6]=0xe0;
 uint32_t pe=u32(b,60);unsigned sections=b[pe+6]|b[pe+7]<<8,opt=b[pe+20]|b[pe+21]<<8;for(unsigned i=0;i<sections;++i){size_t p=pe+24+opt+40*i;if(u32(b,p+36)&0x20000000)require(mprotect(module+u32(b,p+12),(u32(b,p+8)+4095)&~4095u,PROT_READ|PROT_EXEC)==0,"RX");}
 void *api[0x220/4]={};api[0x74/4]=(void*)sq_gettop;api[0x1dc/4]=(void*)sq_throwerror;api[0xec/4]=(void*)sq_getinteger;api[0x1f0/4]=(void*)sq_pushobject;api[0xac/4]=(void*)sq_pushstring;api[0x68/4]=(void*)sq_pop;api[0x78/4]=(void*)sq_settop;api[0xb4/4]=(void*)sq_pushinteger;api[0xb0/4]=(void*)sq_pushfloat;api[0x170/4]=(void*)sq_newslot;put(module,0x242b8,(uint32_t)api);
 void *utility_table[16]={};utility_table[0x20/4]=(void*)integer;utility_table[0x24/4]=(void*)number;utility_table[0x38/4]=(void*)slot;utility_table[0x3c/4]=(void*)version;void **utility=utility_table;put(module,0x242fc,(uint32_t)&utility);
 Bytes manager(0x400,0),sentinel(0x210,0);put(manager.data(),0,(uint32_t)(module+0x200a0));put(manager.data(),0x328,(uint32_t)sentinel.data());put(manager.data(),0x32c,(uint32_t)sentinel.data());put(module,0x242bc,(uint32_t)manager.data());
 using Wrapper=SQInteger(*)(HSQUIRRELVM);auto commit=(Wrapper)(module+0x74e0),restore=(Wrapper)(module+0x7f30);
 HSQUIRRELVM v=sq_open(2048);probe_vspace::Space own;own.initialize(v);size_t checks=0,wrappers=0;uint32_t seed=0x175987;auto random=[&](){seed=seed*1664525+1013904223;return seed;};
 for(unsigned test=0;test<512;++test){
  uint32_t flags=((test*73)&0x39b)|((test&1)?0x80:0); // all supported field masks, no frameset bit
  execute(v,"object<-{x=0,y=0,left=0,top=0,width=0,height=0,shape=0,maskbits=0,barrier=0,scale_x=1.0,scale_y=1.0,angle=0.0};");table(v);HSQOBJECT object;sq_getstackobj(v,-1,&object);uint32_t id=own.add(v,-1,flags,test);sq_settop(v,0);
  Bytes native(0x210,0),context(0x44,0);put(context.data(),0,object._type);put(context.data(),4,(uint32_t)object._unVal.pRefCounted);put(context.data(),0x40,0xffffffff);put(native.data(),0x174,(uint32_t)context.data());put(native.data(),0x164,flags);put(native.data(),0x168,0xffffffff);put(native.data(),0x16c,15);put(native.data(),0x20,0x3f800000);put(native.data(),0x24,0x3f800000);put(native.data(),0x194,(uint32_t)sentinel.data());put(manager.data(),0x32c,(uint32_t)sentinel.data());
  for(int frame=0;frame<4;++frame){
   table(v);const char *keys[]={"x","y","left","top","width","height","shape","maskbits","barrier","scale_x","scale_y","angle"};for(int k=0;k<12;++k){sq_pushstring(v,keys[k],-1);if(k<9)sq_pushinteger(v,(int)(random()%1024)-512);else sq_pushfloat(v,((int)(random()%33)-16)*0.125f);require(SQ_SUCCEEDED(sq_newslot(v,-3,SQFalse)),"set fixture");}sq_settop(v,0);
   own.commit(v,id);slots.clear();sq_pushroottable(v);sq_pushinteger(v,(SQInteger)(uintptr_t)native.data());require(commit(v)==0,"native commit");sq_settop(v,0);++wrappers;
   auto e=own.get(id);int expected[]={e->x,e->y,e->left,e->top,e->width,e->height,e->shape};for(int k=0;k<7;++k){require((int32_t)u32(native,k*4)==expected[k],"native integer state");++checks;}for(auto pair:{std::pair<size_t,float>{0x1c,e->angle},{0x20,e->scale_x},{0x24,e->scale_y}}){float value;memcpy(&value,native.data()+pair.first,4);require(value==pair.second,"native float state");++checks;}require(u32(native,0x168)==e->mask&&u32(native,0x16c)==e->barrier,"native masks");require((int32_t)u32(native,0x5c)==e->dx&&(int32_t)u32(native,0x60)==e->dy,"native movement delta");checks+=4;
   // Native restore mutates the same table: compare every returned field against own.
   execute(v,"object.x=999;object.y=999;object.left=999;object.top=999;object.width=999;object.height=999;object.shape=999;object.maskbits=999;object.barrier=999;object.scale_x=9.0;object.scale_y=9.0;object.angle=9.0;");sq_pushroottable(v);sq_pushinteger(v,(SQInteger)(uintptr_t)native.data());require(restore(v)==0,"native restore");sq_settop(v,0);table(v);HSQOBJECT before[12];for(int k=0;k<12;++k){sq_pushstring(v,keys[k],-1);sq_get(v,-2);sq_getstackobj(v,-1,&before[k]);sq_pop(v,1);}sq_settop(v,0);execute(v,"object.x=999;object.y=999;object.left=999;object.top=999;object.width=999;object.height=999;object.shape=999;object.maskbits=999;object.barrier=999;object.scale_x=9.0;object.scale_y=9.0;object.angle=9.0;");own.restore(v,id);table(v);for(int k=0;k<12;++k){sq_pushstring(v,keys[k],-1);sq_get(v,-2);HSQOBJECT after;sq_getstackobj(v,-1,&after);require(after._type==before[k]._type&&memcmp(&after._unVal,&before[k]._unVal,4)==0,"native restore fields");sq_pop(v,1);++checks;}sq_settop(v,0);++wrappers;
  }own.remove(id);
 }
 own.close();sq_close(v);munmap(module,b.size());std::cout<<"VSPACE_NATIVE cases=512 commits=2048 restores=2048 fields="<<checks<<" wrappers="<<wrappers<<" state=exact original_instructions=true slot_cache=adapter quadtree_unlink=adapter\n";return 0;
 }catch(const std::exception &e){std::cerr<<e.what()<<"\n";return 1;}}
