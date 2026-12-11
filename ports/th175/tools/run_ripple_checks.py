#!/usr/bin/env python3
"""Build/run original x86 ripple differentials, real GPU sampling and Squirrel APIs."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys


def main():
    project=Path(__file__).resolve().parent.parent;source=Path(__file__).resolve().parent
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--work',type=Path,default=project/'work/ripple-tests')
    parser.add_argument('--module',type=Path,default=project/'work/modules-complete/013a0000_dynamictexture.avs')
    parser.add_argument('--dump',type=Path,default=project/'work/dump-title-67449')
    args=parser.parse_args();work=args.work.resolve();work.mkdir(parents=True,exist_ok=True)
    # Refuse to execute a different module/build through the isolated native test.
    if hashlib.sha256(args.module.read_bytes()).hexdigest()!='211d9684f07f02bd8cf8b1ccc8266bc3439e940a387d07d13fbfe126ab454169':raise ValueError('unexpected original dynamictexture module SHA-256')
    sys.path.insert(0,str(source));from ripple_snapshot import extract
    from run_entry_probe import build
    extract(args.dump,work/'snapshot')
    sdl=project/'work/vendor/sdl3-32';gif=project/'work/vendor/giflib-6.1.3';library=sdl/'usr/lib32';host_work=project/'work/entry-probe'
    host=build(project/'work/vendor/squirrel-3.1',host_work,source/'entry_probe.cpp',sdl,gif)
    native,gpu=work/'test_ripple_native',work/'test_ripple_runtime'
    commands=[['g++','-std=c++11','-m32','-O2','-fno-strict-aliasing',str(source/'test_ripple_native.cpp'),'-o',str(native)]]
    objects=[host_work/(name+'.o') for name in ('dgif_lib','gifalloc','gif_err','openbsd-reallocarray')]
    commands.append(['g++','-std=c++11','-m32','-O2','-I',str(gif),str(source/'test_ripple_runtime.cpp'),*map(str,objects),'-L',str(library),'-Wl,-rpath,'+str(library),'-lSDL3','-o',str(gpu)])
    for command in commands:subprocess.run(command,check=True)
    env=os.environ.copy();env.update(SDL_RENDER_DRIVER='opengles2',SDL_AUDIO_DRIVER='dummy');env['LD_LIBRARY_PATH']=str(library)+(':'+env['LD_LIBRARY_PATH'] if env.get('LD_LIBRARY_PATH') else '')
    reference=work/'native-warm128.r8';checks=[]
    for name,argv in [('native',[str(native),str(args.module.resolve()),str(work/'snapshot'),str(reference)]),
                      ('gpu',[str(gpu),str(reference),str(work/'ripple-warm128.png')]),
                      ('api',[sys.executable,'-I',str(source/'test_ripple_api.py'),str(host)])]:
        result=subprocess.run(argv,env=env,capture_output=True,text=True,timeout=60)
        (work/(name+'.log')).write_text(result.stdout+result.stderr);print(result.stdout+result.stderr,end='');checks.append(dict(name=name,exit=result.returncode,argv=argv))
        if result.returncode:break
    (work/'results.json').write_text(json.dumps(dict(build=commands,checks=checks),indent=2)+'\n')
    return int(any(row['exit'] for row in checks))


if __name__=='__main__':raise SystemExit(main())
