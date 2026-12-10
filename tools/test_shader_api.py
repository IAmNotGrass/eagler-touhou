#!/usr/bin/env python3
"""Exercise pixelshader Squirrel bindings with a prepared cache and real OpenGL."""
import argparse
import os
from pathlib import Path
import subprocess
import tempfile


def fnv(name):
    value=0x811c9dc5
    for byte in name.encode():value=((value^byte)*0x1000193)&0xffffffff
    return f'{value:08x}'


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('binary',type=Path)
    parser.add_argument('--cache',type=Path,required=True)
    parser.add_argument('--sdl-root',type=Path,default=Path(__file__).resolve().parent.parent/'work/vendor/sdl3-32')
    args=parser.parse_args();count=0
    make='_composition_create_pixelshader("data/shader/input_guide_text.fx","main","ps_4_0")'
    env=os.environ.copy();env.update(SDL_RENDER_DRIVER='opengles2',SDL_AUDIO_DRIVER='dummy')
    env['LD_LIBRARY_PATH']=str(args.sdl_root.resolve()/'usr/lib32')+(':'+env['LD_LIBRARY_PATH'] if env.get('LD_LIBRARY_PATH') else '')
    with tempfile.TemporaryDirectory(prefix='th175-shader-api-') as directory:
        root=Path(directory);script=root/'test.nut';mounts=root/'mount.tsv';mounts.write_text(f'{fnv("test.nut")}\t{script}\n')
        def run(source,expected=0,message=None,cache=None,dummy=False):
            nonlocal count
            script.write_text(source)
            child_env=env.copy()
            if dummy:child_env.update(SDL_VIDEO_DRIVER='dummy',SDL_RENDER_DRIVER='software')
            result=subprocess.run([str(args.binary.resolve()),str(mounts),'test.nut','--sdl','--shader-map',str((cache or args.cache).resolve())],env=child_env,capture_output=True,text=True,timeout=10)
            assert result.returncode==expected,(result.returncode,result.stdout,result.stderr)
            if message:assert message in result.stdout,(message,result.stdout,result.stderr)
            count+=1
            return result.stdout
        log=run('local p='+make+'; if(typeof p!="instance") throw "shader type"; p.clear_const(); p.push_const(1); p.pushconst(0.5); p.clearconst(); p.pushconst(0.25); p=null; collectgarbage();')
        assert log.count('SHADER constants=1')==2 and 'SHADER constants=2' in log
        run('_composition_create_pixelshader("x");',1,'create_pixelshader(path, entry, profile)')
        run(make.replace('"main"','"absent"')+';',1,'not in the prepared cache')
        run('local p='+make+';p.pushconst("bad");',1,'pushconst detect invalid parameter type')
        run('local p='+make+';p.clearconst(1);',1,'pixelshader.clearconst()')
        run('local p='+make+';p.push_const(1,2);',1,'USAGE: pixelshader.pushconst(_val);')
        run(make+';',1,'pixel shaders require the GLES renderer',dummy=True)
        run('local p='+make+';for(local stage=0;stage<3;stage++)_composition_set_shader(stage,p);p.pushconst(0.5);p=null;collectgarbage();_composition_set_shader(0,null);',message='default bound stage=2')
        run('_composition_set_shader(0);',1,'_composition_set_shader(stage, shader)')
        run('_composition_set_shader(0,{});',1,'requires a pixelshader instance')
        run('local p=_composition_create_pixelshader("data/shader/clear.frag.fx","main","ps_4_0");_composition_set_shader(0,p);',message='clear.frag.fx')
        run('local p='+make+';local ok=_plang_set_pixelshader(0,p);if(typeof ok!="bool" || !ok || _plang_set_pixelshader(1,p) || _plang_set_pixelshader(0,null))throw "balloon binding result";p=null;collectgarbage();',message='balloon bound stage=0')
        run('_plang_set_pixelshader(0);',1,'_plang_set_pixelshader(stage, shader)')
        run('_plang_set_pixelshader(0,{});',1,'balloon shader requires a pixelshader instance')
        run('local p='+make+';_composition_set_font_shader(p);p=null;collectgarbage();_composition_set_font_shader(null);',message='font_alias=true')
        run('_composition_set_font_shader();',1,'_composition_set_font_shader(shader)')
        run('_composition_set_font_shader({});',1,'font shader requires a pixelshader instance')
        for fragment,message in [('#version 330\nvoid main(){broken syntax}', 'GL shader compile:'),
                                 ('#version 330\nin vec3 input_color;out vec4 result;void main(){result=vec4(input_color,1);}', 'GL shader link:')]:
            bad=root/'bad.frag';bad.write_text(fragment);cache=root/'bad.tsv';cache.write_text(f'{fnv("data/shader/input_guide_text.fx")}\tmain\tps_4_0\t{bad}\n')
            run(make+';',1,message,cache)
    print(f'{count} OpenGL pixelshader API checks passed')


if __name__=='__main__':main()
