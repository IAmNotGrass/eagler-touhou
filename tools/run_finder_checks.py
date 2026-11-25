#!/usr/bin/env python3
"""Verify original .index cursor behavior and both diagnostic host variants."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys


def main():
    project=Path(__file__).resolve().parent.parent;tools=project/'tools'
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--work',type=Path,default=project/'work/finder-tests')
    args=parser.parse_args();work=args.work.resolve();work.mkdir(parents=True,exist_ok=True)
    module=project/'work/modules-complete/0f830000_system.avs'
    if hashlib.sha256(module.read_bytes()).hexdigest()!='df99b63bfd0f3c6112c6e5e5dc21738c041b4246cc0ae06a40e65aeb29adc3dc':raise ValueError('unexpected native system module SHA-256')
    binary=work/'test_finder_native'
    command=['g++','-std=c++11','-m32','-O2','-fno-strict-aliasing',str(tools/'test_finder_native.cpp'),'-o',str(binary)]
    subprocess.run(command,check=True)
    checks=[]
    def run(name,argv,env=None):
        result=subprocess.run(argv,env=env,capture_output=True,text=True,timeout=60)
        (work/(name+'.log')).write_text(result.stdout+result.stderr)
        print(result.stdout+result.stderr,end='',flush=True);checks.append(dict(name=name,exit=result.returncode,argv=argv))
        return result.returncode
    if run('native',[str(binary),str(module)]):return 1
    sys.path.insert(0,str(tools));from run_entry_probe import build
    host_work=project/'work/entry-probe';sdl=project/'work/vendor/sdl3-32';gif=project/'work/vendor/giflib-6.1.3'
    for use_sdl in (False,True):
        host=build(project/'work/vendor/squirrel-3.1',host_work,tools/'entry_probe.cpp',sdl if use_sdl else None,gif if use_sdl else None)
        argv=[sys.executable,'-I',str(tools/'test_entry_probe.py'),str(host)]
        if use_sdl:argv.append('--sdl')
        env=os.environ.copy();env['LD_LIBRARY_PATH']=str(sdl/'usr/lib32')+(':'+env['LD_LIBRARY_PATH'] if env.get('LD_LIBRARY_PATH') else '')
        if run('sdl' if use_sdl else 'non-sdl',argv,env):break
    (work/'results.json').write_text(json.dumps(dict(native_build=command,checks=checks),indent=2)+'\n')
    return int(any(row['exit'] for row in checks))


if __name__=='__main__':raise SystemExit(main())
