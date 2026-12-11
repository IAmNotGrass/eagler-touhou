// Run original clear/publish/pre_render/consume instructions in an isolated x86
// mapping. Windows thread ID and graphics/COM boundaries are test adapters.
// No module entry point, original game process, or original save file is used.
#include "probe_canvas.hpp"
#include <cstring>
#include <fstream>
#include <iostream>
#include <iterator>
#include <sys/mman.h>
using Bytes=std::vector<unsigned char>;
static uint32_t get(const Bytes &b,size_t n){uint32_t value;std::memcpy(&value,b.data()+n,4);return value;}
static void put(Bytes &b,size_t n,uint32_t value){std::memcpy(b.data()+n,&value,4);}
static uint32_t __attribute__((stdcall)) thread_id(){return 1;}
static int __attribute__((stdcall)) query(void *self,const void*,void **out){*out=self;return 0;}
static int __attribute__((stdcall)) ref(void*){return 1;}
static int __attribute__((thiscall)) release(void*,void*){return 0;}
static int __attribute__((thiscall)) set_target(void*,void*,int){return 0;}
static int __attribute__((thiscall)) set_state(void*,int,int,void*){return 0;}
static size_t clears=0;
static int __attribute__((thiscall)) clear_target(void*,uint32_t a,uint32_t b,uint32_t c,uint32_t d,uint32_t e,uint32_t f){
    if(a || b || c || d || e || f)throw std::runtime_error("native clear is not zero");++clears;return 0;
}
struct Original {
    Bytes bytes,composition;unsigned char *module;void *composition_table[26]={},*canvas_table[3]={},*graphics_table[21]={};void **graphics;
    using Member=int(__attribute__((thiscall))*)(void*);using Function=int(*)();
    using Publish=int(__attribute__((thiscall))*)(void*,int);
    Member clear,consume;Publish publish;Function pre_render;
    explicit Original(const char *path):composition(0x4400,0){
        std::ifstream input(path,std::ios::binary);if(!input)throw std::runtime_error("native composition module missing");
        bytes=Bytes((std::istreambuf_iterator<char>(input)),{});
        if(bytes.size()<0x40 || bytes[0]!='M' || bytes[1]!='Z')throw std::runtime_error("wrong original module");
        module=(unsigned char*)mmap((void*)0x0f370000,bytes.size(),PROT_READ|PROT_WRITE,MAP_PRIVATE|MAP_ANONYMOUS|MAP_FIXED_NOREPLACE,-1,0);
        if(module==MAP_FAILED)throw std::runtime_error("cannot reserve original composition address");std::memcpy(module,bytes.data(),bytes.size());
        uint32_t id=(uint32_t)thread_id;std::memcpy(module+0x31030,&id,4);
        uint32_t pe=get(bytes,0x3c);unsigned sections=bytes[pe+6]|bytes[pe+7]<<8,opt=bytes[pe+20]|bytes[pe+21]<<8;
        for(unsigned i=0;i<sections;++i){size_t s=pe+24+opt+i*40;if(get(bytes,s+36)&0x20000000){uint32_t offset=get(bytes,s+12),length=(get(bytes,s+8)+4095)&~4095u;if(mprotect(module+offset,length,PROT_READ|PROT_EXEC))throw std::runtime_error("cannot enable native queue code");}}
        clear=(Member)(module+0x8110);publish=(Publish)(module+0x7f00);pre_render=(Function)(module+0x8880);consume=(Member)(module+0x6ff0);
        canvas_table[0]=(void*)query;canvas_table[1]=(void*)ref;canvas_table[2]=(void*)ref;
        composition_table[24]=(void*)release;composition_table[25]=(void*)(module+0x9200);put(composition,0,(uint32_t)composition_table);
        graphics_table[0x38/4]=(void*)clear_target;graphics_table[0x44/4]=(void*)set_target;graphics_table[0x48/4]=(void*)set_state;graphics=graphics_table;
        uint32_t p=(uint32_t)composition.data();std::memcpy(module+0x40cd8,&p,4);p=(uint32_t)&graphics;std::memcpy(module+0x40c98,&p,4);
    }
    ~Original(){munmap(module,bytes.size());}
    void reset_publications(){std::fill(composition.begin()+8,composition.begin()+0x4018,0);}
};
struct NativeCanvas {
    Bytes object,commands;
    explicit NativeCanvas(Original &native,size_t count):object(0x4398,0),commands(count*0xbc,0){
        put(object,0,(uint32_t)native.canvas_table);put(object,0x1c,(uint32_t)commands.data());put(object,0x58,count);
    }
    void compare(const probe_canvas::Canvas &own){
        const size_t offsets[]={0x40,0x44,0x48,0x4c,0x50,0x54};const size_t indices[]={own.begin,own.write,own.read,own.end,own.published_begin,own.published_end};
        for(int i=0;i<6;++i)if(get(object,offsets[i])!=indices[i])throw std::runtime_error("native queue cursor mismatch at "+std::to_string(offsets[i]));
        for(size_t i=own.read;i!=own.write;i=(i+1)%own.capacity)if(get(commands,i*0xbc+4)!=6)throw std::runtime_error("native command type mismatch");
    }
};
static probe_canvas::Quad vertices;
static std::array<float,4> native_color;
static size_t vertex_count=0;static float current_u,current_v;
static int __attribute__((thiscall,force_align_arg_pointer)) begin_quad(void*,int type){if(type!=7)throw std::runtime_error("native primitive");vertex_count=0;return 0;}
static int __attribute__((thiscall)) end_quad(void*){return 0;}
static int __attribute__((thiscall,force_align_arg_pointer)) uv(void*,float u,float v){current_u=u;current_v=v;return 0;}
static int __attribute__((thiscall,force_align_arg_pointer)) point(void*,float x,float y){if(vertex_count>=4)throw std::runtime_error("native vertex count");vertices[vertex_count++]={{x,y,current_u,current_v}};return 0;}
static int __attribute__((thiscall,force_align_arg_pointer)) color(void*,float r,float g,float b,float a){native_color={{r,g,b,a}};return 0;}
static int __attribute__((thiscall)) texture_slot(void*,int,void*){return 0;}
static int __attribute__((thiscall)) shader_slot(void*,void*){return 0;}
struct NativeImage {
    Bytes object,state;
    NativeImage(Original &native,int width,int height):object(0x18,0),state(0x2e8,0){
        put(object,0,(uint32_t)(native.module+0x3aad8));put(object,4,1);put(object,0x14,(uint32_t)state.data());
        put(state,0xc,width);put(state,0x10,height);put(state,0x14,width);put(state,0x18,height);put(state,0x1c,1);state[0x2e0]=1;
        float initial[16]={0,0,0,0,(float)width,0,1,0,(float)width,-(float)height,1,1,0,-(float)height,0,1};std::memcpy(state.data()+0x60,initial,sizeof(initial));
    }
};
static void geometry_checks(Original &native){
    native.graphics_table[0xc/4]=(void*)begin_quad;native.graphics_table[0x10/4]=(void*)end_quad;
    native.graphics_table[0x28/4]=(void*)color;native.graphics_table[0x2c/4]=(void*)point;native.graphics_table[0x34/4]=(void*)uv;
    native.graphics_table[0x4c/4]=(void*)shader_slot;native.graphics_table[0x50/4]=(void*)shader_slot;
    void *factory_table[10]={};factory_table[0x24/4]=(void*)texture_slot;void **factory=factory_table;
    uint32_t factory_pointer=(uint32_t)&factory;std::memcpy(native.module+0x40c90,&factory_pointer,4);
    using Plot=int(__attribute__((thiscall))*)(void*,void*);
    using Three=int(__attribute__((thiscall))*)(void*,float,float,float);
    using Clip=int(__attribute__((thiscall))*)(void*,float,float,float,float,float,float);
    auto plot=(Plot)(native.module+0x77b0);auto center=(Three)(native.module+0x7c80),scale=(Three)(native.module+0x7d40),rotate=(Three)(native.module+0x7ce0),translate=(Three)(native.module+0x7dc0),set_color=(Three)(native.module+0x7bd0);
    auto clip=(Clip)(native.module+0x7b50);
    using Origin=int(__attribute__((thiscall))*)(void*,int,int);auto origin=(Origin)(native.module+0x8160);
    float max_error=0;size_t checked=0;
    for(int i=0;i<512;++i){
        int sw=(i&1)?1280:640,sh=(i&1)?720:360;std::memcpy(native.module+0x3f898,&sw,4);std::memcpy(native.module+0x3f89c,&sh,4);
        NativeCanvas canvas(native,8);NativeImage image(native,73,29);probe_canvas::Transform own;
        int origin_x=(i&1)?17:0,origin_y=(i&1)?-11:0;if(i&1)origin(canvas.object.data(),origin_x,origin_y);
        if(plot(canvas.object.data(),image.object.data())!=0)throw std::runtime_error("original plot failed");
        if(i&2){clip(canvas.object.data(),5,3,9,(i&4)?-1:31,(i&8)?-1:17,4);own.clipped=true;own.clip={{5,3,(i&4)?-1.0f:31.0f,(i&8)?-1.0f:17.0f}};}
        if(i&16){center(canvas.object.data(),12.5f,8.25f,123);own.centered=true;own.center={{12.5f,8.25f}};}
        if(i&32){scale(canvas.object.data(),-2.0f,0.75f,123);own.scale(-2.0f,0.75f);}
        float angle=(i%9-4)*0.3926990817f;
        if(i&64){rotate(canvas.object.data(),22,33,angle);own.rotate(angle);}
        if(i&128){scale(canvas.object.data(),1.25f,-0.5f,123);own.scale(1.25f,-0.5f);}
        if(i&256){rotate(canvas.object.data(),0,0,0.7853981634f);own.rotate(0.7853981634f);}
        translate(canvas.object.data(),131.25f,91.5f,123);own.translate={{131.25f-origin_x,91.5f-origin_y}};
        set_color(canvas.object.data(),0.25f,0.5f,0.75f);
        native.publish(canvas.object.data(),0);native.pre_render();native.consume(canvas.object.data());
        auto expected=probe_canvas::geometry(73,29,own,sw,sh);
        if(vertex_count!=4 || native_color!=std::array<float,4>{{0.25f,0.5f,0.75f,1}})throw std::runtime_error("native vertex/color mismatch");
        for(int j=0;j<4;++j)for(int k=0;k<4;++k){float error=std::fabs(vertices[j][k]-expected[j][k]);max_error=std::max(max_error,error);if(error>2e-7f)throw std::runtime_error("native geometry mismatch case="+std::to_string(i)+" vertex="+std::to_string(j)+" component="+std::to_string(k));++checked;}
        if(get(canvas.commands,0)!=0)throw std::runtime_error("native did not consume image reference");native.reset_publications();
    }
    std::cout<<"CANVAS_GEOMETRY cases=512 components="<<checked<<" max_error="<<max_error<<" source=original_plot_and_consume\n";
    // Run the real Sprite pre-render/modifiers/draw against controlled texture
    // and graphics adapters. All Sprite arithmetic remains original instructions.
    using Member=int(__attribute__((thiscall))*)(void*);
    auto prepare=(Member)(native.module+0x10df0),render=(Member)(native.module+0x11690);
    auto sprite_center=(Three)(native.module+0x113a0),sprite_scale=(Three)(native.module+0x115a0),sprite_rotate=(Three)(native.module+0x114e0),sprite_translate=(Three)(native.module+0x11640);
    auto sprite_clip=(Clip)(native.module+0x11100);
    void *texture_table[3]={nullptr,(void*)ref,(void*)ref};void **texture=texture_table;
    size_t sprite_checked=0;float sprite_error=0;
    for(int i=0;i<1024;++i){
        Bytes object(0x80,0),state(0x2e8,0);object[0x11]=1;put(object,0x44,(uint32_t)state.data());
        put(state,0x20,73);put(state,0x24,29);put(state,0x28,73);put(state,0x2c,29);put(state,0x30,(uint32_t)&texture);
        const int sw=(i&1)?1280:640,sh=(i&1)?720:360;std::memcpy(native.module+0x3f898,&sw,4);std::memcpy(native.module+0x3f89c,&sh,4);
        uint32_t zero=0;std::memcpy(native.module+0x40c78,&zero,4);std::memcpy(native.module+0x40cbc,&zero,4);
        std::array<float,6> rect={{(i&1)?5.5f:-3.25f,(i&2)?2.25f:-4.5f,(i&4)?-1.0f:31.5f,(i&8)?-1.0f:17.25f,(i&16)?8.25f:0,(i&32)?6.5f:0}};
        std::memcpy(object.data()+0x4c,rect.data(),sizeof(rect));
        if(prepare(object.data()) || prepare(object.data()))throw std::runtime_error("native sprite prepare failed");
        float color_values[4]={1,1,1,1};std::memcpy(state.data()+0xb8,color_values,sizeof(color_values));
        probe_canvas::Transform own;
        if(i&64){sprite_clip(object.data(),-7.25f,-3.5f,0,(i&128)?-1.0f:19.25f,(i&256)?-1.0f:11.5f,0);own.clipped=true;own.clip={{-7.25f,-3.5f,(i&128)?-1.0f:19.25f,(i&256)?-1.0f:11.5f}};}
        if(i&128){sprite_center(object.data(),12.5f,8.25f,0);own.centered=true;own.center={{12.5f,8.25f}};}
        if(i&256){sprite_scale(object.data(),-2,0.75f,0);own.scale(-2,0.75f);}
        float angle=(i%9-4)*0.3926990817f;
        if(i&512){sprite_rotate(object.data(),0,0,angle);own.rotate(angle);sprite_scale(object.data(),1.25f,-0.5f,0);own.scale(1.25f,-0.5f);}
        sprite_translate(object.data(),131.25f,91.5f,0);own.translate={{131.25f,91.5f}};
        if(render(object.data()))throw std::runtime_error("native sprite render failed");
        auto expected=probe_canvas::sprite_geometry(73,29,rect,own,sw,sh);
        if(vertex_count!=4)throw std::runtime_error("native sprite vertex count");
        for(int j=0;j<4;++j)for(int k=0;k<4;++k){float error=std::fabs(vertices[j][k]-expected[j][k]);sprite_error=std::max(sprite_error,error);if(error>2e-7f)throw std::runtime_error("sprite geometry mismatch case="+std::to_string(i)+" vertex="+std::to_string(j)+" component="+std::to_string(k)+" actual="+std::to_string(vertices[j][k])+" expected="+std::to_string(expected[j][k]));++sprite_checked;}
    }
    std::cout<<"SPRITE_GEOMETRY cases=1024 components="<<sprite_checked<<" max_error="<<sprite_error<<" source=original_sprite_instructions\n";

}

int main(int argc,char **argv){if(argc!=2)return 2;try{
    Original native(argv[1]);size_t operations=0,frames=0,events=0;
    for(size_t capacity:{2u,3u,5u,16u,64u,4095u}){
        auto a=std::make_shared<probe_canvas::Canvas>(capacity),b=std::make_shared<probe_canvas::Canvas>(capacity);NativeCanvas na(native,capacity),nb(native,capacity);probe_canvas::Engine own;std::vector<NativeCanvas*> pending;
        auto flush=[&](){size_t expected=0;clears=0;native.pre_render();for(auto *c:pending)native.consume(c->object.data());
            own.flush([&](probe_canvas::Canvas&,const probe_canvas::Canvas::Command&){++expected;});
            if(clears!=expected)throw std::runtime_error("native consumed clear count mismatch");events+=clears;na.compare(*a);nb.compare(*b);native.reset_publications();pending.clear();++frames;
        };
        uint32_t random=0x12345678;
        for(int step=0;step<6000;++step){random=random*1664525u+1013904223u;bool pick=(random&0x100)!=0;auto &c=pick?a:b;auto &nc=pick?na:nb;
            if((random&7)<5){int result=native.clear(nc.object.data());bool ok=true;try{c->clear();}catch(const std::runtime_error&){ok=false;}if(ok!=(result==0))throw std::runtime_error("native full queue mismatch");}
            else if((random&7)<7){native.publish(nc.object.data(),0);own.publish(c);pending.push_back(&nc);}
            else flush();
            na.compare(*a);nb.compare(*b);++operations;
        }
        flush();
    }
    geometry_checks(native);
    std::cout<<"CANVAS_NATIVE operations="<<operations<<" frames="<<frames<<" clears="<<events<<" cursors=exact consumption=exact capacities=6 original_instructions=true graphics=adapter\n";return 0;
}catch(const std::exception &e){std::cerr<<e.what()<<"\n";return 1;}}
