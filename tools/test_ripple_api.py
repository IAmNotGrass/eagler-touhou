#!/usr/bin/env python3
"""Squirrel ripple API checks against the actual SDL host (dummy devices suffice here)."""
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
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('binary',type=Path)
    args=parser.parse_args();count=0
    env=os.environ.copy();env.update(SDL_VIDEO_DRIVER='dummy',SDL_AUDIO_DRIVER='dummy',SDL_RENDER_DRIVER='software')
    with tempfile.TemporaryDirectory(prefix='th175-ripple-api-') as directory:
        root=Path(directory);script=root/'test.nut';mounts=root/'mount.tsv';mounts.write_text(f'{fnv("test.nut")}\t{script}\n')
        def run(source,expected=0,message=None):
            nonlocal count
            script.write_text(source)
            result=subprocess.run([str(args.binary.resolve()),str(mounts),'test.nut','--sdl'],env=env,capture_output=True,text=True,timeout=15)
            assert result.returncode==expected,(result.returncode,result.stdout,result.stderr)
            if message:assert message in result.stdout,(message,result.stdout,result.stderr)
            count+=1;return result.stdout
        make='_dynamictexture_create_ripple(256,256)'
        run('local r='+make+';if(typeof r!="instance" || typeof r.width!="integer" || r.width!=0 || r.height!=0 || r.tall!=0)throw "ripple properties";for(local i=0;i<128;i++)r.step();',message='RIPPLE step=128')
        run('local r=_dynamictexture_create_ripple(1,-8);r.step();',message='requested=1x-8 physical=256x256')
        run('local a='+make+';local b='+make+';for(local i=0;i<24;i++){a.step();b.step();}a=null;collectgarbage();b.step();b=null;collectgarbage();')
        run('_dynamictexture_create_ripple();',1,'_dynamictexture_create_ripple(width, height)')
        run('_dynamictexture_create_ripple(256);',1,'_dynamictexture_create_ripple(width, height)')
        run('_dynamictexture_create_ripple(256,256,256);',1,'_dynamictexture_create_ripple(width, height)')
        run('_dynamictexture_create_ripple("bad",256);',1,'_dynamictexture_create_ripple(width, height)')
        run('local r='+make+';r.step(1);',1,'ripple.step()')
        run('local r='+make+';print(r.missing);',1,'unknown ripple property: missing')
        run('local r='+make+';r.width=42;',1)
    print(f'{count} ripple API checks passed')


if __name__=='__main__':main()
