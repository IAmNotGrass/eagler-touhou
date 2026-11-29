// Portable CPU mixer. WAV decoding uses SDL. Wasm decodes OGG with libvorbis;
// the Linux reference uses a local ffmpeg process without a shell.
#ifndef TH175_PROBE_AUDIO_HPP
#define TH175_PROBE_AUDIO_HPP
#include <SDL3/SDL.h>
#ifdef __EMSCRIPTEN__
#include <vorbis/vorbisfile.h>
#include "probe_audio_web.hpp"
#else
#include <sys/wait.h>
#endif
#include <unistd.h>
#include <fcntl.h>
#include <cerrno>
#include <cstring>
#include <set>
#include <vector>
#include <memory>
#include <algorithm>
#include <cmath>
#include <stdexcept>
#include <string>
#include <fstream>
#include <sstream>
namespace probe_audio {
struct Sound {
    // Live sounds, for the host's TH175_MEMSTAT report.
    static std::set<const Sound*> &live(){static std::set<const Sound*> sounds;return sounds;}
    struct Registration{const Sound *owner;explicit Registration(const Sound *o):owner(o){live().insert(o);}
        ~Registration(){live().erase(owner);}Registration(const Registration&)=delete;Registration &operator=(const Registration&)=delete;};
    Registration registration{this};
    std::string path;int type=1,polyphony_type=0,polyphony_max=0,interval=0;
    int source_rate=48000;
    float volume=1;size_t loop_begin=0,loop_end=SIZE_MAX;uint64_t last_play=0;
#ifdef __EMSCRIPTEN__
    int web_id=0;~Sound(){if(web_id)th175_web_audio_release(web_id);}
#endif
    std::vector<float> pcm; // F32 stereo at 48000 Hz, loaded on demand for BGM.
    // Length of the decoded sound in 48 kHz frames; kept when the PCM is released.
    size_t frame_count=0;
    // Decoded and ready to play: the PCM here, or the Web Audio buffer in a browser.
    bool ready()const{
#ifdef __EMSCRIPTEN__
        return web_id!=0 || !pcm.empty();
#else
        return !pcm.empty();
#endif
    }
    void release_pcm(){std::vector<float>().swap(pcm);}
    // Drop everything decoded; the next play decodes again.
    void unload(){
        release_pcm();
#ifdef __EMSCRIPTEN__
        if(web_id){th175_web_audio_release(web_id);web_id=0;}
#endif
    }
    void configure(const std::string &text){
        if(type==4){std::ifstream f(path,std::ios::binary);char header[128]={};f.read(header,sizeof(header));
            for(int i=0;i+16<128;i++)if(std::memcmp(header+i,"\x01vorbis",7)==0){uint32_t rate;std::memcpy(&rate,header+i+12,4);if(rate>0 && rate<=192000)source_rate=rate;break;}}
        std::istringstream input(text);std::string row;
        while(std::getline(input,row)){size_t at=row.find('=');if(at==std::string::npos)continue;std::string key=row.substr(0,at),value=row.substr(at+1);if(!value.empty() && value.back()=='\r')value.pop_back();
            if(key=="volume")volume=std::stof(value);
            else if(key=="interval")interval=std::stoi(value);
            else if(key=="maxpolyphony")polyphony_max=0; // Original atoi starts at "polyphony=", so it yields zero.
            else if(key=="polyphony"){if(value=="POLYPHONY_COUNTLIMIT")polyphony_type=1;else if(value=="POLYPHONY_INTERRUPT")polyphony_type=2;else if(value=="POLYPHONY_INTERVAL")polyphony_type=3;else if(value=="POLYPHONY_INTERVAL_INTERRUPT")polyphony_type=4;else polyphony_type=0;}
            else if(key=="repeatstart")loop_begin=(size_t)(std::stoll(value)*48000LL/source_rate);
            else if(key=="repeatend"){long long end=std::stoll(value);loop_end=end>0?(size_t)(end*48000LL/source_rate):SIZE_MAX;}
        }
        if(!std::isfinite(volume) || volume<0 || interval<0)throw std::runtime_error("invalid audio configuration");
    }
    void load(){
        if(ready())return;
        if(type==1){
            SDL_AudioSpec src;Uint8 *raw=nullptr;Uint32 size=0;
            if(!SDL_LoadWAV(path.c_str(),&src,&raw,&size))throw std::runtime_error(std::string("WAV decode: ")+SDL_GetError());
            source_rate=src.freq;
            SDL_AudioSpec dst={SDL_AUDIO_F32,2,48000};Uint8 *data=nullptr;int length=0;
            bool ok=SDL_ConvertAudioSamples(&src,raw,size,&dst,&data,&length);SDL_free(raw);
            if(!ok)throw std::runtime_error(std::string("WAV conversion: ")+SDL_GetError());
            pcm.resize(length/4);std::memcpy(pcm.data(),data,length);SDL_free(data);
        }else{
#ifdef __EMSCRIPTEN__
            // Decode the user's original OGG in Wasm; browsers cannot fork ffmpeg.
            OggVorbis_File file;
            if(ov_fopen(path.c_str(),&file))throw std::runtime_error("OGG open failed");
            struct Close{OggVorbis_File *file;~Close(){ov_clear(file);}} close{&file};
            vorbis_info *info=ov_info(&file,-1);
            if(!info || info->channels<1 || info->channels>8 || info->rate<=0)throw std::runtime_error("invalid OGG format");
            source_rate=info->rate;int channels=info->channels,section=0;
            // Resample while decoding (one SDL stream), so only the 48 kHz result is
            // held: decoding a whole track, converting it and copying it kept three
            // copies of a BGM in the wasm heap at once (notes/29).
            SDL_AudioSpec src={SDL_AUDIO_F32,channels,source_rate},dst={SDL_AUDIO_F32,2,48000};
            SDL_AudioStream *stream=SDL_CreateAudioStream(&src,&dst);if(!stream)throw std::runtime_error(SDL_GetError());
            struct Destroy{SDL_AudioStream *s;~Destroy(){SDL_DestroyAudioStream(s);}} destroy{stream};
            ogg_int64_t total=ov_pcm_total(&file,-1);
            if(total>0)pcm.reserve((size_t)(total*48000/source_rate+4096)*2);
            auto drain=[&]{int available=SDL_GetAudioStreamAvailable(stream);if(available<=0)return;
                if(pcm.size()+(size_t)available/sizeof(float)>64*1024*1024)throw std::runtime_error("OGG memory limit");
                size_t at=pcm.size();pcm.resize(at+available/sizeof(float));
                int got=SDL_GetAudioStreamData(stream,pcm.data()+at,available);if(got<0)throw std::runtime_error(SDL_GetError());
                pcm.resize(at+got/sizeof(float));};
            std::vector<float> chunk;
            for(;;){float **planes=nullptr;long count=ov_read_float(&file,&planes,4096,&section);
                if(count==0)break;if(count<0)throw std::runtime_error("OGG decode failed");
                auto *part=ov_info(&file,section);if(!part || part->channels!=channels || part->rate!=source_rate)throw std::runtime_error("changing OGG format is unsupported");
                chunk.resize((size_t)count*channels);for(long i=0;i<count;i++)for(int c=0;c<channels;c++)chunk[i*channels+c]=planes[c][i];
                if(!SDL_PutAudioStreamData(stream,chunk.data(),(int)(chunk.size()*sizeof(float))))throw std::runtime_error(SDL_GetError());
                drain();
            }
            if(!SDL_FlushAudioStream(stream))throw std::runtime_error(SDL_GetError());
            drain();
#else
            int descriptors[2];if(pipe(descriptors))throw std::runtime_error("OGG decoder pipe");
            pid_t pid=fork();if(pid<0){close(descriptors[0]);close(descriptors[1]);throw std::runtime_error("OGG decoder fork");}
            if(pid==0){dup2(descriptors[1],1);close(descriptors[0]);close(descriptors[1]);int nullfd=open("/dev/null",O_RDONLY);if(nullfd>=0){dup2(nullfd,0);close(nullfd);}execl("/usr/bin/ffmpeg","ffmpeg","-v","error","-nostdin","-i",path.c_str(),"-f","f32le","-ar","48000","-ac","2","pipe:1",(char*)nullptr);_exit(127);}
            close(descriptors[1]);std::vector<unsigned char> bytes;unsigned char block[65536];bool failed=false;
            for(;;){ssize_t n=read(descriptors[0],block,sizeof(block));if(n<0 && errno==EINTR)continue;if(n<=0){failed=n<0;break;}if(bytes.size()+(size_t)n>256*1024*1024){failed=true;break;}bytes.insert(bytes.end(),block,block+n);}
            close(descriptors[0]);int result=0;while(waitpid(pid,&result,0)<0 && errno==EINTR){}
            if(failed || !WIFEXITED(result) || WEXITSTATUS(result) || bytes.empty() || bytes.size()%8)throw std::runtime_error("OGG decoder failed or exceeded prototype memory limit");
            pcm.resize(bytes.size()/4);std::memcpy(pcm.data(),bytes.data(),bytes.size());
#endif
        }
        if(pcm.empty() || pcm.size()%2)throw std::runtime_error("empty/invalid decoded audio");
        for(float x:pcm)if(!std::isfinite(x))throw std::runtime_error("non-finite audio sample");
        frame_count=pcm.size()/2;
    }
};
struct Voice {std::shared_ptr<Sound> sound;size_t position=0;int repeats=1;};
class Mixer {
    std::vector<Voice> voices_;
    // The original streams BGM (audio_xa2); decoding whole tracks and keeping
    // them for every BGM object the scripts hold grew without bound (notes/22
    // round 11). The two most recently played BGMs stay decoded; older ones are
    // released when they are not playing and decoded again on their next play.
    std::vector<std::weak_ptr<Sound>> recent_bgm_;
    bool has_voice(const Sound *s)const{for(auto &v:voices_)if(v.sound.get()==s)return true;return false;}
    void remember_bgm(const std::shared_ptr<Sound> &s){
        std::vector<std::weak_ptr<Sound>> kept{s};
        for(auto &w:recent_bgm_){auto old=w.lock();if(!old || old==s)continue;
            if(kept.size()<2 || has_voice(old.get()))kept.push_back(old);else old->unload();}
        recent_bgm_.swap(kept);
    }
public:
    uint64_t frames=0;float bgm_position=0;int bgm_loops=0;
    // _audio_enable_analyze / _audio_get_freqamount (audio_xa2 08d97a50/08d97880,
    // analysis in the streaming callback 08d92e60): while enabled, each decoded
    // BGM chunk of N frames gives 56 values, octave o (f0 = 55 * 2^o, o = 0..7)
    // and band b (f = f0 + b * (f0 / 7), integer division), of
    //   0.9 * (f ? 2 : 1) / N * sum_i x[i] * cos((f / (N / rate)) * (2 pi / N) * i)
    // with x the first channel's 16-bit samples (the f / (N / rate) is the
    // original's, not a DFT bin). Disabled, or without a 16-bit stereo BGM, the
    // table is all zero. The host uses the 8,192 frames before the BGM's play
    // position of its own 48 kHz decode; the web build keeps no PCM and reports
    // zeros. Oracle replays pin the value, so none of this is in a trace.
    bool analyze=false;
    double freq_amount(unsigned index)const{
        if(!analyze || index>=56)return 0.0;
        const Voice *bgm=nullptr;for(auto &v:voices_)if(v.sound->type==4 && !v.sound->pcm.empty())bgm=&v;
        if(!bgm)return 0.0;
        const auto &pcm=bgm->sound->pcm;const size_t total=pcm.size()/2,N=8192;
        if(bgm->position<N || bgm->position>total)return 0.0;
        const unsigned octave=index/7,band=index%7,f0=55u<<octave,f=f0+band*(f0/7);
        const double rate=48000.0,step=6.283185307/(double)N,k=(double)f/((double)N/rate);
        double sum=0;size_t first=bgm->position-N;
        for(size_t i=0;i<N;++i){double x=(double)(int)(pcm[(first+i)*2]*32767.0f);sum+=x*std::cos(k*(step*(double)i));}
        return sum*(f?2.0:1.0)/(double)N*0.9;
    }
    void stop(const std::shared_ptr<Sound> &s){
#ifdef __EMSCRIPTEN__
        if(s->web_id)th175_web_audio_stop(s->web_id);
#endif
        voices_.erase(std::remove_if(voices_.begin(),voices_.end(),[&](const Voice &v){return v.sound==s;}),voices_.end());}
    bool playing(const std::shared_ptr<Sound> &s)const{
#ifdef __EMSCRIPTEN__
        return s->web_id && th175_web_audio_playing(s->web_id);
#endif
        for(auto &v:voices_)if(v.sound==s)return true;return false;}
    void play(const std::shared_ptr<Sound> &s,int repeats){
        s->load();
#ifdef __EMSCRIPTEN__
        frames=(uint64_t)(th175_web_audio_clock()*48000);
        if(!s->web_id){s->web_id=th175_web_audio_upload(s->pcm.data(),s->pcm.size()/2);if(!s->web_id)throw std::runtime_error("Web Audio PCM upload failed");}
        s->release_pcm();   // Web Audio keeps its own copy; the wasm heap does not need it.
#endif
        if(repeats<0)throw std::runtime_error("negative audio loop count");
        if(s->type==4 || s->polyphony_type==2 || s->polyphony_type==4)stop(s);
        if((s->polyphony_type==3 || s->polyphony_type==4) && frames-s->last_play<(uint64_t)s->interval*48)return;
        size_t count=0;for(auto &v:voices_)count+=v.sound==s;if(s->polyphony_type==1 && count>=(size_t)s->polyphony_max)return;
        // The original has no voice limit a script can hit. Web Audio finishes
        // voices in real time, so a run faster than real time (autoplay --speed)
        // piles them up: at the cap the oldest sound effect is stopped instead.
        if(voices_.size()>=256){
            auto oldest=std::find_if(voices_.begin(),voices_.end(),[](const Voice &v){return v.sound->type!=4;});
            if(oldest==voices_.end())throw std::runtime_error("audio voice limit reached");
            auto victim=oldest->sound;stop(victim);
        }
#ifdef __EMSCRIPTEN__
        th175_web_audio_play(s->web_id,repeats,s->type==4,s->volume,std::min(s->loop_begin,s->frame_count),std::min(s->loop_end,s->frame_count));
#endif
        Voice voice;voice.sound=s;voice.repeats=repeats;voices_.push_back(voice);s->last_play=frames;
        if(s->type==4){bgm_position=0;bgm_loops=0;remember_bgm(s);}
    }
    std::vector<float> mix(size_t count){
#ifdef __EMSCRIPTEN__
        // AudioBufferSourceNode plays independently of expensive render frames.
        for(auto &v:voices_)th175_web_audio_gain(v.sound->web_id,v.sound->volume);
        voices_.erase(std::remove_if(voices_.begin(),voices_.end(),[](const Voice &v){return !th175_web_audio_playing(v.sound->web_id);}),voices_.end());
        frames=(uint64_t)(th175_web_audio_clock()*48000);bgm_position=th175_web_audio_position();bgm_loops=th175_web_audio_loops();return {};
#endif
        std::vector<float> out(count*2,0);
        for(auto &v:voices_){auto &s=*v.sound;size_t total=s.pcm.size()/2,end=std::min(total,s.loop_end);
            for(size_t i=0;i<count;i++){
                if(v.position>=end){if(v.repeats==1 || s.loop_begin>=end){v.position=total;break;}if(v.repeats>1)--v.repeats;v.position=s.loop_begin;if(s.type==4)++bgm_loops;}
                for(int c=0;c<2;c++)out[i*2+c]+=s.pcm[v.position*2+c]*s.volume;
                ++v.position;
            }
            if(s.type==4)bgm_position=(float)v.position/48000;
        }
        voices_.erase(std::remove_if(voices_.begin(),voices_.end(),[](const Voice &v){return v.position>=v.sound->pcm.size()/2;}),voices_.end());
        for(float &x:out)x=std::max(-1.0f,std::min(1.0f,x));frames+=count;return out;
    }
};
}
#endif
