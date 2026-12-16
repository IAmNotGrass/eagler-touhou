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
    // Split mixing (the browser's AudioWorklet output plays BGM itself): the BGM is left out of
    // the sum, nothing is clamped, and every voice steps as in a full mix.
    for(int repeats:{1,0}){
        probe_audio::Mixer full,split,effects_only;split.track_stops=true;
        auto bgm=std::make_shared<probe_audio::Sound>(),se=std::make_shared<probe_audio::Sound>();
        bgm->type=4;bgm->loop_begin=7;bgm->loop_end=20;se->type=1;se->volume=0.5f;
        for(int i=0;i<50;++i)bgm->pcm.push_back(0.9f-(i%11)*0.01f);
        for(int i=0;i<34;++i)se->pcm.push_back(0.8f-(i%5)*0.125f);
        full.play(bgm,repeats);split.play(bgm,repeats);
        full.play(se,1);split.play(se,1);effects_only.play(se,1);
        for(size_t count:{3,9,17,40,800}){
            const auto a=full.mix(count),b=split.mix(count,true),c=effects_only.mix(count);
            assert(b==c && full.bgm_position==split.bgm_position && full.bgm_loops==split.bgm_loops);
            assert(full.playing(bgm)==split.playing(bgm) && full.playing(se)==split.playing(se));
            if(count==3)assert(a[0]==1.0f && b[0]==0.4f);
        }
        assert(split.stopped.empty());
        split.play(bgm,repeats);
        assert(split.stopped.size()==(repeats==1?0u:1u));
        const uint32_t serial=split.voices().back().serial;
        split.stop(bgm);assert(split.stopped.back()==serial && split.voices().empty());
    }
}

#ifdef __EMSCRIPTEN__
// Optional mounted Vorbis fixture. Compare streamed playback and analysis
// against the former 200 ms preload, both with and without idle callbacks.
static void test_stream(const char *path){
    using namespace probe_audio;
    Mixer before,after,split;
    auto ref=std::make_shared<Sound>(),now=std::make_shared<Sound>(),far=std::make_shared<Sound>();
    for(auto sound:{ref,now,far}){
        sound->path=path;sound->type=4;
    }
    ref->open_ogg();ref->decode_until(9600);
    before.play(ref,2);after.play(now,2);split.play(far,2);
    before.analyze=after.analyze=split.analyze=true;
    assert(now->source_rate>=24000);
    bool ahead=false;
    for(int frame=0;frame<900 && before.playing(ref);++frame){
        if(frame%13==0)for(unsigned k=0;k<56;++k)
            assert(before.freq_amount(k)==after.freq_amount(k) && before.freq_amount(k)==split.freq_amount(k));
        assert(before.mix(800)==after.mix(800));
        split.mix(800,true);
        assert(before.bgm_loops==after.bgm_loops && before.bgm_position==after.bgm_position);
        assert(before.bgm_loops==split.bgm_loops && before.bgm_position==split.bgm_position);
        assert(before.playing(ref)==after.playing(now) && before.playing(ref)==split.playing(far));
        // What tools/probe_web_audio.hpp decodes for the audio thread: up to 1,600 frames more a
        // tick, two seconds past the play position.
        if(!far->complete && !split.voices().empty())
            Mixer::stream_until(*far,std::min(far->pcm.size()/2+1600,split.voices()[0].position+96000));
        if(frame%90<60)after.read_ahead();
        if(now->pcm.size()>ref->pcm.size())ahead=true;
    }
    assert(ahead);
}
#endif

int main(int argc,char **argv){
    test_ring();test_grid();test_audio();
#ifdef __EMSCRIPTEN__
    for(int i=1;i<argc;++i)test_stream(argv[i]);
#endif
    puts("MOBILE_RUNTIME_OK");
}
