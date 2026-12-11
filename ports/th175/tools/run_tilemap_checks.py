#!/usr/bin/env python3
"""Run isolated original tilemap instruction differentials and script bindings."""
import argparse,hashlib,json,subprocess,sys
from pathlib import Path

def main():
 project=Path(__file__).resolve().parent.parent
 p=argparse.ArgumentParser(description=__doc__);p.add_argument('--work',type=Path,default=project/'work/tilemap-tests');a=p.parse_args();work=a.work.resolve();work.mkdir(parents=True,exist_ok=True)
 original=project/'work/modules-complete/0f3f0000_tilemap.avs'
 if hashlib.sha256(original.read_bytes()).hexdigest()!='14a28392f45123939cfcf66274c2d4ed80f24d7f6521becc88af344fe0fe903d':raise ValueError('unexpected original tilemap module SHA-256')
 sys.path.insert(0,str(project/'tools'));from run_entry_probe import build
 host=build(project/'work/vendor/squirrel-3.1',project/'work/entry-probe',project/'tools/entry_probe.cpp',project/'work/vendor/sdl3-32',project/'work/vendor/giflib-6.1.3')
 native=work/'test_tilemap_native';command=['g++','-m32','-std=c++11','-O2','-fno-strict-aliasing',str(project/'tools/test_tilemap_native.cpp'),'-o',str(native)]
 subprocess.run(command,check=True);results=[]
 for name,argv in [('native',[str(native),str(original)]),('api',[sys.executable,'-I',str(project/'tools/test_tilemap_api.py'),str(host),'--extract',str(project/'work/extract'),'--work',str(work)])]:
  r=subprocess.run(argv,capture_output=True,text=True,timeout=120);(work/(name+'.log')).write_text(r.stdout+r.stderr);print('\n'.join(r.stdout.splitlines()[-1:])+r.stderr);results.append(dict(name=name,exit=r.returncode))
  if r.returncode:break
 (work/'results.json').write_text(json.dumps(dict(success=all(r['exit']==0 for r in results),build=command,checks=results),indent=2)+'\n')
 return int(any(r['exit'] for r in results))
if __name__=='__main__':raise SystemExit(main())
