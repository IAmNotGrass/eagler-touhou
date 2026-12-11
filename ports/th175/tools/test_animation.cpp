// Timeline/FramePointer rules of probe_animation.hpp against hand-built cases
// (no game data). Build: g++ -std=c++17 -m32 -O2 tools/test_animation.cpp
#include "probe_animation.hpp"
#include <iostream>
using namespace probe_animation;
static void expect(bool ok,const char *what){if(!ok)throw std::runtime_error(what);}
int main(){
    try{
        // 1/100 s to 60 Hz ticks: 0->0, 3->2, 5->3, 7->5 (4.2 rounds up), 10->6.
        expect(gif_ticks(0)==0 && gif_ticks(3)==2 && gif_ticks(5)==3 && gif_ticks(7)==5 && gif_ticks(10)==6,"gif_ticks");
        // Zero-delay frame 1 shares a start with frame 2, whose image replaces it.
        TimeLine t=build_gif({10,0,5,10},nullptr);
        expect(t.entries.size()==3 && t.length==15,"merged keyframes");
        expect(t.entries[0].frame==0 && t.entries[1].frame==2 && t.entries[2].frame==3,"merged images");
        expect(t.entries[0].duration==6 && t.entries[1].duration==3 && t.entries[2].duration==6,"durations");
        expect(t.frame_at(0)==0 && t.frame_at(5)==0 && t.frame_at(6)==1 && t.frame_at(8)==1 && t.frame_at(9)==2 && t.frame_at(14)==2,"frame_at");
        expect(t.frame_at(40)==2,"frame_at past the end without loop");
        Pointer p;for(int i=0;i<15;++i)p.step(t);expect(p.tick==0,"step wraps at length");
        p.seek(t,-1);expect(p.tick==14,"seek wraps negative");
        // All-zero delays: one keyframe showing the last frame, length 0.
        TimeLine z=build_gif({0,0,0},nullptr);
        expect(z.entries.size()==1 && z.entries[0].frame==2 && z.length==0,"all zero delays");
        Pointer q;q.step(z);expect(q.tick==0 && z.frame_at(q.tick)==0,"zero-length step");
        // Parameters: [N] sections; an unset section copies section 0 when read;
        // a first key in a section inherits section 0's offset; the final line
        // without a newline is dropped.
        TimeLine i=build_gif({10,10,10,10},new std::string("[0]\r\noffset.x = -32\r\noffset.y=-16\r\n[2]\r\noffset.y = 4\r\ncollision.1.shape = ENTITY_SHAPE_CIRCLE\r\ncollision.1.width = 6\r\ncollision.1.height = -8\r\n[3]\r\noffset.x = 9"));
        expect(i.params_at(0)->offset_x==-32 && i.params_at(0)->offset_y==-16,"section 0");
        expect(i.params_at(1)->offset_x==-32 && i.params_at(1)->offset_y==-16,"unset section copies 0");
        expect(i.params_at(2)->offset_x==-32 && i.params_at(2)->offset_y==4,"partial section inherits offset");
        const Collision &c=i.params_at(2)->collisions[1];
        expect(i.params_at(2)->count==2 && c.shape==2 && c.width==8 && c.height==8 && c.top==-8,"circle normalized");
        expect(i.params_at(3)->offset_x==-32,"last line without newline dropped");
        std::cout<<"ANIMATION_CHECK ok\n";return 0;
    }catch(const std::exception &e){std::cerr<<"ANIMATION_CHECK failed: "<<e.what()<<"\n";return 1;}
}
