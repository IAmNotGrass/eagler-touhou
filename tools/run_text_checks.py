#!/usr/bin/env python3
"""Build and verify real text pixels, native snapshot evidence and script APIs."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys


def main():
    project=Path(__file__).resolve().parent.parent;tools=Path(__file__).resolve().parent
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--work',type=Path,default=project/'work/text-tests')
    parser.add_argument('--host-work',type=Path,default=project/'work/entry-probe')
    parser.add_argument('--extract',type=Path,default=project/'work/extract')
    parser.add_argument('--dump',type=Path,default=project/'work/dump-title-67449')
    args=parser.parse_args();work=args.work.resolve();work.mkdir(parents=True,exist_ok=True);args.host_work.mkdir(parents=True,exist_ok=True)
    sys.path.insert(0,str(tools));from run_entry_probe import build
    from text_snapshot import extract
    from probe_shaders import prepare
    sdl=project/'work/vendor/sdl3-32';gif=project/'work/vendor/giflib-6.1.3';library=sdl/'usr/lib32'
    from prepare_freetype import prepare as prepare_freetype
    freetype=prepare_freetype(project/'work/vendor')
    host=build(project/'work/vendor/squirrel-3.1',args.host_work.resolve(),tools/'entry_probe.cpp',sdl,gif,freetype)
    from prepare_freetype import objects as freetype_objects
    ft_objects=freetype_objects(freetype,args.host_work.resolve()/'freetype-sdl',['gcc','-m32','-O2'])
    extract(args.dump,work/'snapshot')
    cache,reports=prepare(args.extract,work/'shaders',project/'work/vendor/spirv-cross/usr/bin/spirv-cross')
    if any(not r['success'] for r in reports):raise ValueError('font shader preparation failed')
    manifest=json.loads((args.extract/'manifest.json').read_text())
    aliases=['KH-Dot-Dougenzaka-12','KH-Dot-Dougenzaka-16','misaki_gothic','NotoSansCJKjp-Regular','_default','ipa_mincho','genn_no_mincho-heavy','genn_no_mincho-bold','genkai-mincho']
    names=['KH-Dot-Dougenzaka-12.ttf','KH-Dot-Dougenzaka-16.ttf','misaki_gothic.ttf','NotoSansCJKjp-Regular.otf','default.fnt','ipam.ttf','SourceHanSerif-Heavy.otf','SourceHanSerif-Bold.otf','genkai-mincho.ttf']
    named={r.get('name'):r for r in manifest['effective'].values()};rows=[]
    for alias,name in zip(aliases,names):
        row=named['data/font/'+name];rows.append(f"{alias}\t{(args.extract/row['package']/row['file']).resolve()}\n")
    (work/'fonts.tsv').write_text(''.join(rows))
    objects=[args.host_work.resolve()/(name+'.o') for name in ('dgif_lib','gifalloc','gif_err','openbsd-reallocarray')]
    binary=work/'test_text_runtime'
    command=['g++','-std=c++17','-m32','-O2','-I',str(freetype/'include'),'-I',str(gif),str(tools/'test_text_runtime.cpp'),*map(str,objects),*map(str,ft_objects),'-L',str(library),'-Wl,-rpath,'+str(library),'-lSDL3','-o',str(binary)]
    subprocess.run(command,check=True)
    module=project/'work/modules-complete/0f370000_composition.avs'
    if hashlib.sha256(module.read_bytes()).hexdigest()!='d6ec66d09d0cd77e7971ae8c7876c3b3095937152f4cba6adb5e5327bfd20490':raise ValueError('unexpected native composition module SHA-256')
    native=work/'test_text_offsets_native'
    native_command=['g++','-std=c++17','-m32','-O2','-fno-strict-aliasing','-I',str(freetype/'include'),str(tools/'test_text_offsets_native.cpp'),'-o',str(native)]
    subprocess.run(native_command,check=True)
    env=os.environ.copy();env.update(SDL_RENDER_DRIVER='opengles2',SDL_AUDIO_DRIVER='dummy');env['LD_LIBRARY_PATH']=str(library)+(':'+env['LD_LIBRARY_PATH'] if env.get('LD_LIBRARY_PATH') else '')
    results=[]
    for name,argv in [('offset_native',[str(native),str(module)]),('pixels',[str(binary),str(work/'fonts.tsv'),str(work/'snapshot'),str(work),str(work/'shaders/data/shader/font_border.gl330.frag')]),('api',[sys.executable,'-I',str(tools/'test_text_api.py'),str(host),'--extract',str(args.extract.resolve())])]:
        result=subprocess.run(argv,env=env,capture_output=True,text=True,timeout=90)
        (work/(name+'.log')).write_text(result.stdout+result.stderr);print(result.stdout+result.stderr,end='')
        results.append(dict(check=name,exit=result.returncode,argv=argv))
    (work/'results.json').write_text(json.dumps({'build':command,'native_build':native_command,'checks':results},indent=2)+'\n')
    return int(any(r['exit'] for r in results))


if __name__=='__main__':raise SystemExit(main())
