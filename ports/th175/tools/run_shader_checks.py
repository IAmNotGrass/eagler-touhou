#!/usr/bin/env python3
"""Build and run real OpenGL pixel comparisons and Squirrel pixelshader API checks."""
import argparse
import json
import os
from pathlib import Path
import subprocess
import sys


def main():
    project=Path(__file__).resolve().parent.parent
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--work',type=Path,default=project/'work/shader-tests')
    parser.add_argument('--host-work',type=Path,default=project/'work/entry-probe')
    parser.add_argument('--extract',type=Path,default=project/'work/extract')
    parser.add_argument('--vendor',type=Path,default=project/'work/vendor/squirrel-3.1')
    parser.add_argument('--sdl-root',type=Path,default=project/'work/vendor/sdl3-32')
    parser.add_argument('--giflib',type=Path,default=project/'work/vendor/giflib-6.1.3')
    parser.add_argument('--cross',type=Path,default=project/'work/vendor/spirv-cross/usr/bin/spirv-cross')
    args=parser.parse_args();work=args.work.resolve();host_work=args.host_work.resolve();work.mkdir(parents=True,exist_ok=True);host_work.mkdir(parents=True,exist_ok=True)
    sys.path.insert(0,str(Path(__file__).resolve().parent))
    from run_entry_probe import build
    from probe_shaders import prepare
    host=build(args.vendor.resolve(),host_work,Path(__file__).with_name('entry_probe.cpp'),args.sdl_root.resolve(),args.giflib.resolve())
    cache,reports=prepare(args.extract,work/'shaders',args.cross)
    fixture=work/'fixture-extract';(fixture/'own').mkdir(parents=True,exist_ok=True)
    (fixture/'own/mixed.fx').write_text('cbuffer C{int i;uint u;bool b;float f;float2 v;float2 pad;float a[2];row_major float4x4 m;};float4 main():SV_Target{return float4((i==1065353216 && u==1073741824 && b)?v.x:0,a[1],m[2][1],f);}')
    from probe_shaders import fnv
    (fixture/'manifest.json').write_text(json.dumps({'effective':{fnv('mixed.fx'):{'package':'own','file':'mixed.fx'}}}))
    _,fixtures=prepare(fixture,work/'fixture-shaders',args.cross,['mixed.fx'])
    if not all(r['success'] for r in fixtures):raise ValueError('mixed constant fixture conversion failed')
    if any(not r['success'] for r in reports):raise ValueError('shader conversion failed; inspect the pipeline report')
    library=args.sdl_root.resolve()/'usr/lib32';binary=work/'test_shader_runtime'
    objects=[host_work/(name+'.o') for name in ('dgif_lib','gifalloc','gif_err','openbsd-reallocarray')]
    command=['g++','-std=c++11','-m32','-O2','-I',str(args.giflib.resolve()),str(Path(__file__).with_name('test_shader_runtime.cpp')),*map(str,objects),'-L',str(library),'-Wl,-rpath,'+str(library),'-lSDL3','-o',str(binary)]
    subprocess.run(command,check=True)
    env=os.environ.copy();env.update(SDL_RENDER_DRIVER='opengles2',SDL_AUDIO_DRIVER='dummy');env['LD_LIBRARY_PATH']=str(library)+(':'+env['LD_LIBRARY_PATH'] if env.get('LD_LIBRARY_PATH') else '')
    pixels=work/'pixels';pixels.mkdir(exist_ok=True)
    commands=[('pixels',[str(binary),str(work/'shaders/data/shader/input_guide_text.gl330.frag'),str(work/'shaders/data/shader/font_border.gl330.frag'),str(pixels),str(work/'shaders/data/shader/wavelet.gl330.frag'),str(work/'fixture-shaders/mixed.gl330.frag'),str(work/'shaders/data/shader/retro_crt.gl330.frag'),str(cache)]),
              ('api',[sys.executable,'-I',str(Path(__file__).with_name('test_shader_api.py')),str(host),'--cache',str(cache),'--sdl-root',str(args.sdl_root.resolve())])]
    results=[]
    for label,argv in commands:
        result=subprocess.run(argv,env=env,capture_output=True,text=True,timeout=60)
        (work/(label+'.log')).write_text(result.stdout+result.stderr)
        print(result.stdout+result.stderr,end='')
        results.append({'check':label,'exit':result.returncode,'argv':argv})
    (work/'results.json').write_text(json.dumps({'build':command,'checks':results},indent=2)+'\n')
    return int(any(r['exit'] for r in results))


if __name__=='__main__':raise SystemExit(main())
