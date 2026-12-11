#!/usr/bin/env python3
"""Behavioral checks for the diagnostic host using original synthetic scripts."""
import argparse
from pathlib import Path
import subprocess
import tempfile
import struct
import os
import io
import wave
import math


def fnv(path):
    h=0x811c9dc5
    for c in path.encode():h=((h^c)*0x1000193)&0xffffffff
    return h


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('binary',type=Path)
    parser.add_argument('--sdl',action='store_true',help='also exercise SDL-backed native functions with dummy devices')
    args=parser.parse_args()
    binary=args.binary.resolve()
    count=0
    with tempfile.TemporaryDirectory(prefix='th175-probe-test-') as directory:
        root=Path(directory);user=root/'userdata';user.mkdir()
        def run(scripts,entry='data/test.nut',flags=(),expected=0):
            nonlocal count
            rows=[]
            for i,(name,text) in enumerate(scripts.items()):
                path=root/f'script-{i}.nut'
                if isinstance(text,bytes):path.write_bytes(text)
                else:path.write_text(text,encoding='utf-8')
                rows.append(f'{fnv(name):08x}\t{path}\n')
            table=root/'mount.tsv';table.write_text(''.join(rows))
            env=os.environ.copy()
            if args.sdl:env.update(SDL_VIDEO_DRIVER='dummy',SDL_AUDIO_DRIVER='dummy',SDL_RENDER_DRIVER='software')
            result=subprocess.run([str(binary),str(table),entry,'--user-data',str(user),*flags],capture_output=True,text=True,timeout=5,env=env)
            assert result.returncode==expected,(result.returncode,result.stdout,result.stderr)
            count+=1
            return result.stdout
        log=run({'data/test.nut':'local env={}; _exec("./child.pnut",env); if(env.value!=42) throw "environment lost"; print("PASS_ENV");',
                 'data/child.pnut':'\ufeffvalue <- 42;'})
        assert 'PASS_ENV' in log and 'completed=2' in log
        log=run({'data/test.nut':'_exec("./child.nut");', 'data/child.nut':'throw "CHILD_ERROR";'},expected=1)
        assert 'STOP CHILD_ERROR' in log and 'completed=0' in log
        log=run({'data/test.nut':'_exec("./missing.nut");'},expected=1)
        assert 'STOP resource missing: data/missing.nut' in log
        log=run({'data/test.nut':'_composition_create_canvas(8);'},expected=1)
        assert "'_composition_create_canvas' does not exist" in log
        log=run({'data/test.nut':'local c=_composition_create_canvas(8); c.filter(1); c.blit(null);'},flags=('--metadata',),expected=1)
        assert 'METADATA canvas.filter=1,1,1' in log and "'blit' does not exist" in log
        log=run({'data/test.nut':'_system_touch("system.dat");'})
        assert (user/'system.dat').read_bytes()==b''
        (user/'system.dat').write_bytes(b'KEEP_EXISTING_DATA')
        log=run({'data/test.nut':'_system_touch("system.dat");'})
        assert (user/'system.dat').read_bytes()==b'KEEP_EXISTING_DATA'
        log=run({'data/test.nut':'_system_touch("../outside.dat");'},expected=1)
        assert not (root/'outside.dat').exists()
        log=run({'data/test.nut':'::main <- function(){throw "MAIN_ERROR";};'},flags=('--invoke-main',),expected=1)
        assert 'STOP MAIN_ERROR' in log
        log=run({'data/test.nut':'::main <- function(){suspend();};'},flags=('--invoke-main',),expected=3)
        assert 'result=suspended' in log
        log=run({'data/test.nut':'local c=_composition_create_canvas(8);c.set_clear_method(-1);c.set_clear_method(123);'},flags=('--metadata',))
        assert 'clear_method=123 native_stub=true' in log
        run({'data/test.nut':'_composition_create_canvas(8).set_clear_method();'},flags=('--metadata',),expected=1)
        run({'data/test.nut':'_composition_create_canvas(8).set_clear_method("bad");'},flags=('--metadata',),expected=1)
        log=run({'data/test.nut':'local f=file("system.dat","wb"); f.writen(-123,105); f.writen(0.25,102); f.close(); local r=file("system.dat","rb"); if(r.len()!=8 || r.readn(105)!=-123 || r.readn(102)!=0.25) throw "numeric IO mismatch"; r.close();'})
        assert (user/'system.dat').read_bytes()==struct.pack('<if',-123,0.25)
        log=run({'data/test.nut':'local f=file("data/number.bin","rb"); if(f.readn(105)!=42) throw "mounted read failed"; f.close();',
                 'data/number.bin':struct.pack('<i',42)})
        log=run({'data/test.nut':'file("data/number.bin","wb");'},expected=1)
        assert 'outside mounted resources/isolated userdata' in log
        log=run({'data/test.nut':'local f=file("system.dat","rb"); for(local i=0;i<20;i++) f.readn(105);'},expected=1)
        assert 'STOP short read' in log
        outside=root/'outside.dat';outside.write_bytes(b'UNCHANGED')
        (user/'system.dat').unlink();(user/'system.dat').symlink_to(outside)
        log=run({'data/test.nut':'file("system.dat","wb");'},expected=1)
        assert outside.read_bytes()==b'UNCHANGED'
        log=run({'data/test.nut':'local files=[]; foreach(k,name in _system_find_file("data/init/","*.nut")) files.append(name); if(files.len()!=3 || files[0]!="000_first.nut" || files[1]!="000_first.nut" || files[2]!="a,b.nut") throw "directory enumeration mismatch";',
                 'data/init/.index':'000_first.nut,32\r\nnote.txt,32\r\n"a,b.nut",32\r\n'})
        run({'data/test.nut':'local f=_system_find_file("data/init/","*.nut");if(_system_get_filename(f)!="a.nut" || f[99]!="a.nut")throw "first name";if(!_system_find_next(f) || _system_get_filename(f)!="a.nut")throw "native first repeat";if(!_system_find_next(f) || f[null]!="b.nut")throw "next name";if(_system_find_next(f) || _system_get_filename(f)!="b.nut" || _system_find_next(f))throw "exhaustion";_system_find_close(f);_system_find_close(f);if(_system_get_filename(f)!=null || _system_find_next(f))throw "closed";',
             'data/init/.index':'a.nut,32\nb.nut,32\n'})
        run({'data/test.nut':'local f=_system_find_file("data/init/","*.nut");if(_system_get_filename(f)!=null || _system_find_next(f))throw "empty handle";_system_find_close(f);if(_system_get_filename(null)!=null || _system_find_next(null))throw "null handle";_system_find_close(null);'})
        run({'data/test.nut':'local f=_system_find_file("data/init/","*.nut");_system_find_next(f);_system_find_next(f);local n=0;foreach(k,v in f){if(v!="b.nut")throw "shared cursor";n++;}if(n!=1)throw "foreach restarted cursor";',
             'data/init/.index':'a.nut,32\nb.nut,32\n'})
        run({'data/test.nut':'_system_get_filename();'},expected=1)
        run({'data/test.nut':'_system_find_next();'},expected=1)
        run({'data/test.nut':'_system_find_close();'},expected=1)
        log=run({'data/test.nut':'local n=0; foreach(k,name in _system_find_file("data/absent/","*.nut")) n++; if(n!=0) throw "unexpected files";'})
        log=run({'data/test.nut':'foreach(k,name in _system_find_file("data/init/","*.nut")) {}',
                 'data/init/.index':'"unfinished.nut,32\r\n'},expected=1)
        assert 'unterminated' in log
        log=run({'data/test.nut':'local p=_cgs_compile("extern float a; extern float b; a = (a + b) * b;"); local t={a=2,b=3}; local r=_cgs_create_resolver(t); _cgs_wakeup_vm(p,r); if(t.a!=15.0 || typeof t.b!="float") throw "CGS table update"; _cgs_wakeup_vm(p,r); if(t.a!=54.0) throw "CGS restart"; _cgs_destroy_resolver(r);'})
        log=run({'data/test.nut':'local p=_cgs_compile_file("data/move.cgs"); class Obj {a=16777217;b=-16777216;} local t=Obj(); local r=_cgs_create_resolver(t); _cgs_wakeup_vm(p,r); if(t.a!=1.0) throw "integer read lost precision";',
                 'data/move.cgs':b'// Shift-JIS comment: \x8f\x64\x97\xcd\r\nextern float a; extern float b; a = a + b;\r\n'})
        log=run({'data/test.nut':'local p=_cgs_compile("extern float a; extern float b; extern float c; b=b+c; a=a+b;"); local t={a=-16777216.0,b=16777216.0,c=1.0}; local r=_cgs_create_resolver(t); _cgs_wakeup_vm(p,r); if(t.a!=1.0 || t.b!=16777216.0) throw "CGS rounded before commit";'})
        log=run({'data/test.nut':'local p=_cgs_compile("extern float a; extern float missing; a=a+missing;"); local t={a="text"}; local r=_cgs_create_resolver(t); _cgs_wakeup_vm(p,r); if(t.a!=0.0 || ("missing" in t)) throw "CGS missing/nonnumeric slot";'})
        log=run({'data/test.nut':'local t={a=2.0,b=1.0}; t.setdelegate({_get=function(k){throw "metamethod called";},_set=function(k,v){throw "metamethod called";}}); local p=_cgs_compile("extern float a; extern float b; a=a+b;"); local r=_cgs_create_resolver(t); _cgs_wakeup_vm(p,r); if(t.a!=3.0) throw "CGS raw slot"; if(_cgs_create_resolver(null)!=null) throw "null resolver"; _cgs_destroy_resolver(null); _cgs_wakeup_vm(null);'})
        log=run({'data/test.nut':'_cgs_compile("extern float a; if (a) a=a;");'},expected=1)
        assert 'CGS subset compile error' in log
        log=run({'data/test.nut':'_cgs_compile("extern float a; a=2;");'},expected=1)
        assert 'integer literals' in log
        log=run({'data/test.nut':'_cgs_compile_file("data/missing.cgs");'},expected=1)
        assert 'CGS source resource not mounted' in log
        log=run({'data/test.nut':'local p=_cgs_compile("extern float a; a=a;"); local r=_cgs_create_resolver({a=1}); _cgs_destroy_resolver(r); _cgs_wakeup_vm(p,r);'},expected=1)
        assert 'released CGS resolver' in log
        log=run({'data/test.nut':'local r=_cgs_create_resolver({a=1}); _cgs_wakeup_vm(r,r);'},expected=1)
        assert 'invalid CGS program handle' in log
        log=run({'data/test.nut':'_cgs_compile("extern float a; a=' + '('*100 + 'a' + ')'*100 + ';");'},expected=1)
        assert 'nesting limit' in log
        log=run({'data/test.nut':'local p=_cgs_compile("extern float a; a=a+a;"); local r=null; local weak=(function(){local t={a=3.0}; r=_cgs_create_resolver(t); return t.weakref();})(); local verify=function(w){local t=w.ref(); return t!=null && t.a==6.0;}; collectgarbage(); _cgs_wakeup_vm(p,r); if(!verify(weak)) throw "resolver lost target"; _cgs_destroy_resolver(r); collectgarbage(); if(weak.ref()!=null) throw "resolver target reference leaked";'})
        run({'data/test.nut':'local env={}; local weak=env.weakref();_gameobject_regist_classfactory("test",function(){},env);env=null;collectgarbage();if(weak.ref()==null)throw "factory lost environment";_gameobject_regist_classfactory("test",function(){},null);collectgarbage();if(weak.ref()!=null)throw "factory leaked replaced environment";'})
        if args.sdl:
            log=run({'data/test.nut':'local t=newthread(function(){if(_system_get_time()<0)throw "clock";_input_clear();_input_assign(16,90);_input_set_hold_maxframe(30);_input_set_hold_groupmask(1);_input_enable_hold(16,true);if(_input_getstate(16)!=0 || _input_get_activedevice()!=0 || _input_get_devicename()!=null)throw "input";});t.call();print("PASS_SHARED_HOST");'},flags=('--sdl',))
            assert 'PASS_SHARED_HOST' in log
            # Actions are pad << 5 | field (pads 2-4 too); up to 15 keys per action, the rest refused silently.
            run({'data/test.nut':'_input_clear();for(local i=0;i<20;i++)_input_assign(32,90);_input_assign(0x160,0x1ff);if(_input_getstate(32)!=0 || _input_getstate(0x60)!=0)throw "nothing held";'},flags=('--sdl',))
            run({'data/test.nut':'_input_assign(32);'},flags=('--sdl',),expected=1)
            log=run({'data/test.nut':'::main<-function(){for(local i=0;i<3;i++){if(_vpad1.down!=0 || "bottom" in _vpad1 || _vpad1.button1!=0 || _vpad1.button16!=0)throw "pad";print("TICK "+i+"\\n");suspend();}throw "resumed past requested limit";};'},flags=('--sdl','--invoke-main','--frames','3'))
            assert log.count('TICK ')==3 and 'FRAME_PUMP frames=3' in log
            out=io.BytesIO()
            with wave.open(out,'wb') as wav:
                wav.setnchannels(1);wav.setsampwidth(2);wav.setframerate(48000);wav.writeframes(struct.pack('<960h',*([8192]*960)))
            log=run({'data/test.nut':'local s=_audio_create(1,"data/tone.wav");if(s.volume!=0.5 || s.is_playing())throw "audio init";_audio_play(s);if(!_audio_is_playing(s))throw "audio start";_audio_set_volume(s,0.25);if(s.volume!=0.25)throw "audio volume";::main<-function(){suspend();if(!s.is_playing())throw "audio ended early";suspend();if(s.is_playing())throw "audio failed to end";_audio_play(s,2);_audio_stop(s);if(s.is_playing())throw "audio stop";print("PASS_AUDIO_LIFECYCLE");suspend();};','data/tone.wav':out.getvalue(),'data/tone.wav.ini':'volume=0.5\npolyphony=POLYPHONY_NOLIMIT\n'},flags=('--sdl','--invoke-main','--frames','3'))
            assert 'PASS_AUDIO_LIFECYCLE' in log
            run({'data/test.nut':'_audio_create(7,"data/tone.wav");'},flags=('--sdl',),expected=1)
            run({'data/test.nut':'if(_composition_create_resource("data/missing.png")!=null)throw "missing resource must be null";'},flags=('--sdl',))
            run({'data/test.nut':'_composition_clear_delayloadstatus();local c=_composition_create_resource("data/t.def");local s=_composition_get_delayloadstatus();if(s.total!=1 || s.finished!=1 || s.active!=0)throw "sync load status";_gameobject_clear();_gameobject_interactive();_gameobject_plot();if(_gameobject_get_root()!=null)throw "empty root";','data/t.def':'RenderTarget\nwidth=8\nheight=8\n'},flags=('--sdl',))
            log=run({'data/test.nut':'_audio_set_mastervolume(0.5); _system_set_fullscreen(false); if(_system_is_fullscreen()) throw "fullscreen mismatch"; if(_system_get_systemmetrics(0)<=0 || _system_get_systemmetrics(1)<=0) throw "display size"; _system_set_clientrect(640,360);'},flags=('--sdl',))
            assert 'verified=0.5' in log and 'SDL client_size=640x360' in log
            # Music room, key config and restart natives (AUTOPLAY.md interface requests): the
            # analyzer table is zero while disabled or with no BGM; device names as input.avs; no key
            # held reads 0; hold/unhold take anything and return nothing.
            run({'data/test.nut':'if(_audio_get_freqamount(0)!=0.0 || _audio_get_freqamount(56)!=0.0)throw "freq off";_audio_enable_analyze(true);if(_audio_get_freqamount(3)!=0.0)throw "freq without bgm";_audio_enable_analyze(false);'
                 'if(_composition_hold_resourcecache()!=null || _composition_unhold_resourcecache(1,2)!=null)throw "hold";'
                 'if(_input_get_devicename(0)!="Keyboard" || _input_get_devicename(4)!="XInput Device #4")throw "names";'
                 'if(_input_get_char()!=0 || _input_get_char(0)!=0 || _input_get_char(3)!=0)throw "no key held";'},flags=('--sdl',))
            run({'data/test.nut':'_audio_enable_analyze();'},flags=('--sdl',),expected=1)
            # With a BGM playing, the table holds the block after the playing one: non-zero for a tone.
            tone=io.BytesIO()
            with wave.open(tone,'wb') as wav:
                wav.setnchannels(2);wav.setsampwidth(2);wav.setframerate(44100)
                wav.writeframes(b''.join(struct.pack('<hh',v,v) for v in (int(12000*math.sin(i*0.05)) for i in range(44100))))
            log=run({'data/test.nut':'local s=_audio_create(4,"data/bgm.wav");_audio_play(s);_audio_enable_analyze(true);'
                     '::main<-function(){suspend();suspend();local any=false;for(local i=0;i<56;i++)if(_audio_get_freqamount(i)!=0.0)any=true;'
                     'if(!any)throw "freq with bgm";_audio_enable_analyze(false);if(_audio_get_freqamount(7)!=0.0)throw "freq disabled";print("PASS_FREQ_BGM");suspend();};',
                     'data/bgm.wav':tone.getvalue()},flags=('--sdl','--invoke-main','--frames','3'))
            assert 'PASS_FREQ_BGM' in log
            run({'data/test.nut':'_input_get_char(1,2);'},flags=('--sdl',),expected=1)
            run({'data/test.nut':'if(_input_get_devicename(5)!=null || _input_get_devicename(-1)!=null)throw "no device, no name";'},flags=('--sdl',))
            log=run({'data/test.nut':'_audio_set_mastervolume(-1);'},flags=('--sdl',),expected=1)
            assert 'finite nonnegative' in log
            log=run({'data/test.nut':'_composition_create_resource("data/target.def");',
                     'data/target.def':'RenderTarget\nwidth=640\nheight=360\n'},flags=('--sdl',))
            assert 'size=640x360 frames=1' in log
            log=run({'data/test.nut':'_composition_create_resource("data/target.def");',
                     'data/target.def':'RenderTarget\nwidth=-1\nheight=360\n'},flags=('--sdl',),expected=1)
            assert 'invalid RenderTarget size' in log
            tiny_gif=b'GIF89a'+struct.pack('<HHBBB',1,1,0x80,0,0)+b'\x00\x00\x00\xff\xff\xff'+b','+struct.pack('<HHHHB',0,0,1,1,0)+b'\x02\x02\x4c\x01\x00;'
            log=run({'data/test.nut':'_composition_create_resource("data/tiny.gif");','data/tiny.gif':tiny_gif},flags=('--sdl',))
            assert 'size=1x1 frames=1' in log
    print(f'{count} diagnostic-host behavior checks passed')


if __name__=='__main__':main()
