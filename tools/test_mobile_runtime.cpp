// Run with Emscripten and Node, no mounted packages. See notes/32.
#include "probe_audio.hpp"
#include "probe_liquid.hpp"
#include "probe_canvas.hpp"
#include <cassert>

static void test_ring(){
    probe_canvas::Canvas c(131);
    for(int round=0;round<4;++round){
        for(int i=0;i<130;++i){
            auto &cmd=c.append(probe_canvas::Canvas::Draw);
            assert(c.last_draw()==&cmd);
            assert(cmd.blend==1);
            cmd.blend=4;
        }
        c.read=c.write;
    }
}

static void test_grid(){
    auto engine=std::make_unique<probe_liquid::Engine>();
    auto &grid=engine->grid;
    grid.build(13,9);
    probe_liquid::Particle p[65];
    p[64].type=2;grid.insert(&p[64]);
    std::vector<int16_t> expected(grid.count);
    expected[0]=1;
    for(int frame=0;frame<256;++frame){
        grid.reset_dynamics();
        for(auto ptr:grid.dynamics)assert(ptr==nullptr);
        assert(grid.statics[0]==&p[64]);
        for(int i=0;i<frame%65;++i){
            p[i].type=1;p[i].x=(i%19)*5;p[i].y=(frame%9)*5;
            int32_t index;
            assert(grid.cell(p[i].x,p[i].y,index));
            grid.insert(&p[i]);
            ++expected[index];
            if(i%7==2)grid.accum[index]=expected[index]=0;
        }
        engine->publish();
        assert(grid.published==expected);
        std::fill(expected.begin(),expected.end(),0);
        assert(grid.accum==expected);
    }
    grid.build(1,1);grid.reset_dynamics();engine->publish();
    assert(grid.published==std::vector<int16_t>(9,0));
}

static void test_audio(){
    for(int repeats:{0,1,2,9}){
        probe_audio::Mixer mixer;
        auto sound=std::make_shared<probe_audio::Sound>();
        sound->type=4;sound->volume=0.75f;sound->loop_begin=3;sound->loop_end=12;
        for(int i=0;i<30;++i)sound->pcm.push_back((i-15)*0.0625f);
        mixer.play(sound,repeats);
        size_t pos=0;
        int loops=0;
        for(size_t count:{1,11,5,8,73,800}){
            mixer.bgm_muted=count==5;
            auto actual=mixer.mix(count);
            for(size_t i=0;i<count;++i){
                if(pos==12 && (!repeats || loops+1<repeats)){++loops;pos=3;}
                for(int c=0;c<2;++c){
                    const float expected=pos<12 && !mixer.bgm_muted?sound->pcm[2*pos+c]*sound->volume:0;
                    assert(actual[2*i+c]==expected);
                }
                if(pos<12)++pos;
            }
            assert(mixer.bgm_loops==loops);
        }
    }
}

int main(){
    test_ring();test_grid();test_audio();
    puts("MOBILE_RUNTIME_OK");
}
