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
    std::string path;int type=1,polyphony_type=0,polyphony_max=0,interval=0;
    int source_rate=48000;
    float volume=1;size_t loop_begin=0,loop_end=SIZE_MAX;uint64_t last_play=0;
#ifdef __EMSCRIPTEN__
    int web_id=0;~Sound(){if(web_id)th175_web_audio_release(web_id);}
#endif
    std::vector<float> pcm; // F32 stereo at 48000 Hz, loaded on demand for BGM.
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
        if(!pcm.empty())return;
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
            source_rate=info->rate;int channels=info->channels,section=0;std::vector<float> samples;
            for(;;){float **planes=nullptr;long count=ov_read_float(&file,&planes,4096,&section);
                if(count==0)break;if(count<0)throw std::runtime_error("OGG decode failed");
                auto *part=ov_info(&file,section);if(!part || part->channels!=channels || part->rate!=source_rate)throw std::runtime_error("changing OGG format is unsupported");
                if(samples.size()+(size_t)count*channels>64*1024*1024)throw std::runtime_error("OGG memory limit");
                size_t at=samples.size();samples.resize(at+count*channels);for(long i=0;i<count;i++)for(int c=0;c<channels;c++)samples[at+i*channels+c]=planes[c][i];
            }
            SDL_AudioSpec src={SDL_AUDIO_F32,channels,source_rate},dst={SDL_AUDIO_F32,2,48000};Uint8 *data=nullptr;int length=0;
            if(!SDL_ConvertAudioSamples(&src,(const Uint8*)samples.data(),samples.size()*sizeof(float),&dst,&data,&length))throw std::runtime_error(SDL_GetError());
            pcm.resize(length/sizeof(float));std::memcpy(pcm.data(),data,length);SDL_free(data);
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
    }
};
struct Voice {std::shared_ptr<Sound> sound;size_t position=0;int repeats=1;};
class Mixer {
    std::vector<Voice> voices_;
public:
    uint64_t frames=0;float bgm_position=0;int bgm_loops=0;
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
#endif
        if(repeats<0)throw std::runtime_error("negative audio loop count");
        if(s->type==4 || s->polyphony_type==2 || s->polyphony_type==4)stop(s);
        if((s->polyphony_type==3 || s->polyphony_type==4) && frames-s->last_play<(uint64_t)s->interval*48)return;
        size_t count=0;for(auto &v:voices_)count+=v.sound==s;if(s->polyphony_type==1 && count>=(size_t)s->polyphony_max)return;
        if(voices_.size()>=256)throw std::runtime_error("audio voice limit reached");
#ifdef __EMSCRIPTEN__
        th175_web_audio_play(s->web_id,repeats,s->type==4,s->volume,std::min(s->loop_begin,s->pcm.size()/2),std::min(s->loop_end,s->pcm.size()/2));
#endif
        Voice voice;voice.sound=s;voice.repeats=repeats;voices_.push_back(voice);s->last_play=frames;
        if(s->type==4){bgm_position=0;bgm_loops=0;}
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
