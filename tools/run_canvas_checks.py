#!/usr/bin/env python3
"""Validate native Canvas queue semantics, real transparent clearing, and SQ APIs."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys


def main():
    project=Path(__file__).resolve().parent.parent;source=project/'tools'
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--work',type=Path,default=project/'work/canvas-tests')
    parser.add_argument('--module',type=Path,default=project/'work/modules-complete/0f370000_composition.avs');args=parser.parse_args()
    # This test uses known native offsets and must never execute another build.
    if hashlib.sha256(args.module.read_bytes()).hexdigest()!='d6ec66d09d0cd77e7971ae8c7876c3b3095937152f4cba6adb5e5327bfd20490':raise ValueError('unexpected original composition module SHA-256')
    work=args.work.resolve();work.mkdir(parents=True,exist_ok=True)
    sys.path.insert(0,str(source));from run_entry_probe import build
    sdl=project/'work/vendor/sdl3-32';gif=project/'work/vendor/giflib-6.1.3';library=sdl/'usr/lib32';host_work=project/'work/entry-probe'
    host=build(project/'work/vendor/squirrel-3.1',host_work,source/'entry_probe.cpp',sdl,gif)
    commands=[];binaries={}
    objects=[host_work/(name+'.o') for name in ('dgif_lib','gifalloc','gif_err','openbsd-reallocarray')]
    for kind in ('native','runtime'):
        binary=work/('test_canvas_'+kind);binaries[kind]=binary
        command=['g++','-std=c++11','-m32','-O2','-fno-strict-aliasing','-I',str(gif),str(source/('test_canvas_'+kind+'.cpp')),*map(str,objects),'-L',str(library),'-Wl,-rpath,'+str(library),'-lSDL3','-o',str(binary)]
        commands.append(command);subprocess.run(command,check=True)
    env=os.environ.copy();env.update(SDL_RENDER_DRIVER='opengles2',SDL_AUDIO_DRIVER='dummy');env['LD_LIBRARY_PATH']=str(library)+(':'+env['LD_LIBRARY_PATH'] if env.get('LD_LIBRARY_PATH') else '')
    checks=[]
    for name,argv in [('native',[str(binaries['native']),str(args.module.resolve())]),('gpu',[str(binaries['runtime'])]),('api',[sys.executable,'-I',str(source/'test_canvas_api.py'),str(host)])]:
        result=subprocess.run(argv,env=env,capture_output=True,text=True,timeout=60);(work/(name+'.log')).write_text(result.stdout+result.stderr);print(result.stdout+result.stderr,end='');checks.append(dict(name=name,exit=result.returncode,argv=argv))
        if result.returncode:break
    (work/'results.json').write_text(json.dumps(dict(build=commands,checks=checks),indent=2)+'\n');return int(any(row['exit'] for row in checks))


if __name__=='__main__':raise SystemExit(main())
