// Browser audio output: decoded PCM is scheduled by Web Audio's own clock.
#ifndef TH175_PROBE_AUDIO_WEB_HPP
#define TH175_PROBE_AUDIO_WEB_HPP
#ifdef __EMSCRIPTEN__
#include <emscripten.h>
EM_JS(int,th175_web_audio_upload,(const float *pcm,int frames),{
    try {
        let audio=Module['th175Audio'];
        if(!audio){const context=Module['SDL3']?.audioContext;if(!context)return 0;
            const master=context.createGain();master.gain.value=Module['th175MasterVolume']??1;master.connect(context.destination);
            audio=Module['th175Audio']={context,master,sounds:new Map(),next:1,bgm:null};
        }
        const buffer=audio.context.createBuffer(2,frames,48000),start=pcm>>>2;
        for(let channel=0;channel<2;channel++){const samples=buffer.getChannelData(channel);for(let i=0;i<frames;i++)samples[i]=HEAPF32[start+i*2+channel];}
        const gain=audio.context.createGain();gain.connect(audio.master);const id=audio.next++;
        audio.sounds.set(id,{buffer,gain,voices:new Set()});return id;
    }catch(error){console.error('WEB_AUDIO_UPLOAD',error);return 0;}
});
EM_JS(void,th175_web_audio_master,(float value),{
    Module['th175MasterVolume']=value;if(Module['th175Audio'])Module['th175Audio'].master.gain.value=value;
});
EM_JS(void,th175_web_audio_gain,(int id,float value),{
    const sound=Module['th175Audio']?.sounds.get(id);if(sound)sound.gain.gain.value=value;
});
EM_JS(void,th175_web_audio_stop,(int id),{
    const audio=Module['th175Audio'],sound=audio?.sounds.get(id);if(!sound)return;
    for(const voice of sound.voices){voice.stoppedAt=audio.context.currentTime;voice.source.stop();}sound.voices.clear();
});
EM_JS(void,th175_web_audio_release,(int id),{
    const audio=Module['th175Audio'],sound=audio?.sounds.get(id);if(!sound)return;
    for(const voice of sound.voices){voice.stoppedAt=audio.context.currentTime;voice.source.stop();}sound.voices.clear();sound.gain.disconnect();audio.sounds.delete(id);
});
EM_JS(void,th175_web_audio_play,(int id,int repeats,int bgm,float volume,int begin,int end),{
    const audio=Module['th175Audio'],sound=audio.sounds.get(id),source=audio.context.createBufferSource();
    sound.gain.gain.value=volume;source.buffer=sound.buffer;source.connect(sound.gain);
    const loopBegin=begin/48000,loopEnd=end/48000,cycle=loopEnd-loopBegin;
    source.loop=repeats!==1 && cycle>0;source.loopStart=loopBegin;source.loopEnd=loopEnd;
    const start=audio.context.currentTime,duration=repeats===0?Infinity:loopEnd+Math.max(0,repeats-1)*cycle;
    const voice={source,start,loopBegin,loopEnd,cycle,repeats,stopAt:start+duration,stoppedAt:null};sound.voices.add(voice);
    source.onended=()=>{sound.voices.delete(voice);if(voice.stoppedAt===null)voice.stoppedAt=Math.min(voice.stopAt,audio.context.currentTime);source.disconnect();};
    if(bgm)audio.bgm=voice;source.start(start);if(Number.isFinite(duration))source.stop(voice.stopAt);
});
EM_JS(int,th175_web_audio_playing,(int id),{
    return Module['th175Audio']?.sounds.get(id)?.voices.size?1:0;
});
EM_JS(double,th175_web_audio_clock,(),{
    return Module['SDL3']?.audioContext?.currentTime||0;
});
EM_JS(double,th175_web_audio_position,(),{
    const audio=Module['th175Audio'],v=audio?.bgm;if(!v)return 0;
    const elapsed=Math.max(0,Math.min(v.stoppedAt??audio.context.currentTime,v.stopAt)-v.start);
    if(elapsed<=v.loopEnd || v.repeats===1)return Math.min(elapsed,v.loopEnd);
    if(Number.isFinite(v.stopAt) && elapsed>=v.stopAt-v.start)return v.loopEnd;
    return v.loopBegin+(elapsed-v.loopEnd)%v.cycle;
});
EM_JS(int,th175_web_audio_loops,(),{
    const audio=Module['th175Audio'],v=audio?.bgm;if(!v || v.cycle<=0)return 0;
    const elapsed=Math.max(0,Math.min(v.stoppedAt??audio.context.currentTime,v.stopAt)-v.start);
    return Math.min(v.repeats>0?v.repeats-1:2147483647,elapsed<v.loopEnd?0:1+Math.floor((elapsed-v.loopEnd)/v.cycle));
});
#endif
#endif
