#ifndef TH175_PROBE_WEB_AUDIO_HPP
#define TH175_PROBE_WEB_AUDIO_HPP
// The browser's sound output through an AudioWorklet (web/audio-output.mjs, web/audio-worklet.mjs).
// SDL's Web Audio output is a ScriptProcessor on the page's thread: a long frame there (a scene
// change on a slow phone) left the music silent for as long as the frame. With the worklet, each
// tick's mix (Mixer::mix, split) carries only the sound effects, and the audio thread plays BGM
// itself from decoded chunks sent ahead of its own position. The mixer still steps every voice
// exactly as before; this only decodes BGM further ahead and tells the page what plays.
#ifdef __EMSCRIPTEN__
#include <emscripten.h>
#include <algorithm>
#include "probe_audio.hpp"
namespace probe_web_audio {
// Kept decoded ahead of the audio thread: two seconds, gained at most 1,600 frames per tick past
// what the tick plays (about a millisecond of Vorbis work on a slow phone), but never under
// 200 ms. The rest of a BGM keeps decoding as before (Mixer::mix, Mixer::read_ahead).
constexpr size_t ahead=96000,urgent=9600,extra=1600;
inline bool available(){return EM_ASM_INT({return Module['th175Audio']?1:0;})!=0;}
inline void tick(probe_audio::Mixer &mixer){
    mixer.track_stops=true;
    const auto effects=mixer.mix(800,true);
    EM_ASM({Module['th175Audio'].begin($0);},mixer.bgm_muted?1:0);
    // Most ticks have no sound effect playing: those send only their length.
    const bool silent=std::all_of(effects.begin(),effects.end(),[](float x){return x==0.0f;});
    EM_ASM({Module['th175Audio'].effects(HEAPF32,$0,$1,$2);},effects.data(),(int)(effects.size()/2),silent?1:0);
    for(uint32_t serial:mixer.stopped)EM_ASM({Module['th175Audio'].stop($0);},serial);
    mixer.stopped.clear();
    for(const auto &voice:mixer.voices()){
        auto &sound=*voice.sound;
        if(sound.type!=4 || sound.pcm.empty())continue;
        if(!sound.complete){
            const double at=EM_ASM_DOUBLE({return Module['th175Audio'].position($0);},voice.serial);
            const size_t from=at>=0?(size_t)at:voice.position,decoded=sound.pcm.size()/2;
            const size_t target=std::min(std::max(decoded+extra,from+urgent),from+ahead);
            if(target>decoded)probe_audio::Mixer::stream_until(sound,target);
        }
        EM_ASM({Module['th175Audio'].track(HEAPF32,$0,$1,$2,$3,$4,$5,$6,$7,$8);},
            voice.serial,sound.pcm.data(),(double)(sound.pcm.size()/2),sound.complete?1:0,sound.volume,
            (double)sound.loop_begin,sound.loop_end==SIZE_MAX?-1.0:(double)sound.loop_end,voice.repeats,(double)voice.position);
    }
    EM_ASM({Module['th175Audio'].end();});
}
inline void gain(float value){EM_ASM({Module['th175Audio'].gain($0);},value);}
inline void hold(bool on){EM_ASM({if(Module['th175Audio'])Module['th175Audio'].hold($0);},on?1:0);}
}
#endif
#endif
