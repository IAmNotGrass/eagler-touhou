// Script-owned VSpace entities reconstructed from the local native module.
// Narrow-phase queries and animation-derived shapes remain explicit missing APIs.
#ifndef TH175_PROBE_VSPACE_HPP
#define TH175_PROBE_VSPACE_HPP
#include <squirrel.h>
#include <array>
#include <cstdint>
#include <map>
#include <stdexcept>
#include <string>
#include <utility>

namespace probe_vspace {
struct Entity {
    int32_t x=0,y=0,left=0,top=0,width=0,height=0,shape=0;
    int32_t dx=0,dy=0;uint32_t flags=0,mask=0xffffffffu,barrier=15;
    float angle=0,scale_x=1,scale_y=1;
    void position(int32_t xx,int32_t yy){dx=(int32_t)((uint32_t)xx-(uint32_t)x);dy=(int32_t)((uint32_t)yy-(uint32_t)y);x=xx;y=yy;}
};
class Space {
    struct Ref {
        HSQUIRRELVM vm=nullptr;HSQOBJECT object;
        Ref(){sq_resetobject(&object);}
        Ref(HSQUIRRELVM v,HSQOBJECT o):vm(v),object(o){sq_addref(vm,&object);}
        Ref(const Ref &r):vm(r.vm),object(r.object){if(vm)sq_addref(vm,&object);}
        Ref(Ref &&r):vm(r.vm),object(r.object){r.vm=nullptr;sq_resetobject(&r.object);}
        Ref& operator=(Ref r){std::swap(vm,r.vm);std::swap(object,r.object);return *this;}
        ~Ref(){if(vm)sq_release(vm,&object);}
    };
    struct Node {Entity entity;Ref instance;};
    struct Stack {HSQUIRRELVM v;SQInteger top;Stack(HSQUIRRELVM vm):v(vm),top(sq_gettop(vm)){}~Stack(){sq_settop(v,top);}};
    HSQUIRRELVM owner_=nullptr;std::map<uint32_t,Node> nodes_;uint32_t serial_=0xffff;unsigned commits_=0;
    static void property(HSQUIRRELVM v,const Ref &object,const char *key){
        sq_pushobject(v,object.object);sq_pushstring(v,key,-1);
        if(SQ_FAILED(sq_get(v,-2)))throw std::runtime_error(std::string("\"")+key+"\" is not found.");
    }
    static int32_t integer(HSQUIRRELVM v,const Ref &object,const char *key){
        Stack stack(v);property(v,object,key);SQInteger value;
        if(SQ_FAILED(sq_getinteger(v,-1,&value)))throw std::runtime_error(std::string("VSpace integer property required: ")+key);return value;
    }
    static float number(HSQUIRRELVM v,const Ref &object,const char *key){
        Stack stack(v);property(v,object,key);SQFloat value;
        if(SQ_FAILED(sq_getfloat(v,-1,&value)))throw std::runtime_error(std::string("VSpace numeric property required: ")+key);return value;
    }
    static void set(HSQUIRRELVM v,const Ref &object,const char *key,int32_t value){
        Stack stack(v);sq_pushobject(v,object.object);sq_pushstring(v,key,-1);sq_pushinteger(v,value);
        if(SQ_FAILED(sq_newslot(v,-3,SQFalse)))throw std::runtime_error("VSpace restore requires writable object fields");
    }
    static void set(HSQUIRRELVM v,const Ref &object,const char *key,float value){
        Stack stack(v);sq_pushobject(v,object.object);sq_pushstring(v,key,-1);sq_pushfloat(v,value);
        if(SQ_FAILED(sq_newslot(v,-3,SQFalse)))throw std::runtime_error("VSpace restore requires writable object fields");
    }
public:
    void initialize(HSQUIRRELVM v){owner_=v;}
    void close(){nodes_.clear();}
    size_t size()const{return nodes_.size();}
    unsigned commits()const{return commits_;}
    const Entity* get(uint32_t id)const{auto i=nodes_.find(id);return i==nodes_.end()?nullptr:&i->second.entity;}
    uint32_t add(HSQUIRRELVM v,SQInteger index,uint32_t flags,int32_t /*space_id*/){
        // Native 01324650 accepts but never reads its third stack argument.
        if(serial_==0x7fffffffu)throw std::runtime_error("VSpace handle space exhausted");
        HSQOBJECT object;sq_getstackobj(v,index,&object);Node n;n.entity.flags=flags;n.instance=Ref(owner_,object);uint32_t id=++serial_;nodes_.emplace(id,std::move(n));return id;
    }
    void remove(uint32_t id){nodes_.erase(id);}
    void commit(HSQUIRRELVM v,uint32_t id){
        auto i=nodes_.find(id);if(i==nodes_.end())return;Node n=i->second;Entity next=n.entity;uint32_t f=next.flags;
        // Read everything before changing the entity, as the native wrapper does.
        if(f&1){int32_t x=integer(v,n.instance,"x"),y=integer(v,n.instance,"y");next.position(x,y);}
        if(f&0x100){next.scale_x=number(v,n.instance,"scale_x");next.scale_y=number(v,n.instance,"scale_y");}
        if(f&2){next.left=integer(v,n.instance,"left");next.top=integer(v,n.instance,"top");next.width=integer(v,n.instance,"width");next.height=integer(v,n.instance,"height");}
        if(f&8)next.shape=integer(v,n.instance,"shape");
        if(f&0x80)next.mask=integer(v,n.instance,"maskbits");
        if(f&0x200)next.barrier=integer(v,n.instance,"barrier");
        if(f&0x10)next.angle=number(v,n.instance,"angle");
        if(f&0x40)throw std::runtime_error("VSpace frameset collision shapes are not implemented");
        // A property getter may unregister this entity while sq_get runs.
        // Keep its script object alive locally, but never resurrect its handle.
        i=nodes_.find(id);if(i!=nodes_.end()){i->second.entity=next;++commits_;}
    }
    void restore(HSQUIRRELVM v,uint32_t id){
        auto i=nodes_.find(id);if(i==nodes_.end())return;const Node n=i->second;const Entity &e=n.entity;
        if(e.flags&1){set(v,n.instance,"x",e.x);set(v,n.instance,"y",e.y);}
        if(e.flags&2){set(v,n.instance,"left",e.left);set(v,n.instance,"top",e.top);set(v,n.instance,"width",e.width);set(v,n.instance,"height",e.height);}
        if(e.flags&8)set(v,n.instance,"shape",e.shape);
        if(e.flags&0x10)set(v,n.instance,"angle",e.angle);
        // Native restore intentionally excludes mask, barrier and scale.
    }
};
}
#endif
