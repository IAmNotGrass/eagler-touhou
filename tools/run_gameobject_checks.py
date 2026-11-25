#!/usr/bin/env python3
"""Run original object-manager differentials and script lifecycle/ownership tests."""
import argparse,hashlib,json,subprocess,sys
from pathlib import Path

def main():
 project=Path(__file__).resolve().parent.parent;p=argparse.ArgumentParser(description=__doc__);p.add_argument('--work',type=Path,default=project/'work/gameobject-tests');a=p.parse_args();work=a.work.resolve();work.mkdir(parents=True,exist_ok=True)
 original=project/'work/modules-complete/0f3c0000_gameobject.avs'
 if hashlib.sha256(original.read_bytes()).hexdigest()!='8cf614e41c9b32881e9dfc1bf1cfc7e3bdb8bf60e260d5ea1690eed16d409b94':raise ValueError('unexpected original gameobject module SHA-256')
 sys.path.insert(0,str(project/'tools'));from run_entry_probe import build
 vendor=project/'work/vendor/squirrel-3.1';host=build(vendor,project/'work/entry-probe',project/'tools/entry_probe.cpp',project/'work/vendor/sdl3-32',project/'work/vendor/giflib-6.1.3')
 native=work/'test_gameobject_native';command=['g++','-m32','-std=c++11','-O2','-fno-strict-aliasing','-I',str(vendor/'include'),str(project/'tools/test_gameobject_native.cpp'),*map(str,sorted((vendor/'squirrel').glob('*.cpp'))),'-o',str(native)]
 subprocess.run(command,check=True);results=[]
 for name,argv in [('native',[str(native),str(original)]),('api',[sys.executable,'-I',str(project/'tools/test_gameobject_api.py'),str(host),'--work',str(work)])]:
  r=subprocess.run(argv,capture_output=True,text=True,timeout=60);(work/(name+'.log')).write_text(r.stdout+r.stderr);print('\n'.join(r.stdout.splitlines()[-1:])+r.stderr);results.append(dict(name=name,exit=r.returncode))
  if r.returncode:break
 (work/'results.json').write_text(json.dumps(dict(success=all(r['exit']==0 for r in results),build=command,checks=results),indent=2)+'\n')
 return int(any(r['exit'] for r in results))
if __name__=='__main__':raise SystemExit(main())
