#!/usr/bin/env python3
"""Check VSpace script ownership, flags, commits and partial restore semantics."""
import argparse,json,os,subprocess,tempfile
from pathlib import Path

def main():
 p=argparse.ArgumentParser(description=__doc__);p.add_argument('binary',type=Path);p.add_argument('--work',type=Path,default=Path('work/vspace-tests'));a=p.parse_args();a.work.mkdir(parents=True,exist_ok=True);cases=[]
 def case(name,script,error='',flags=()):cases.append((name,script,error,flags))
 fixture='local o={x=800,y=160,left=0,top=0,width=128,height=32,shape=3,maskbits=16,barrier=15,scale_x=0.5,scale_y=-2.0,angle=0.25};'
 case('bare_excludes_native_api','foreach(k in ["_vspace_regist","_vspace_commit","_vspace_restore","_vspace_unregist"])if(k in getroottable())throw "bare exported native API";',flags=('--bare',))
 case('integer_handle',fixture+'local h=_vspace_regist(o,0x28b);if(typeof h!="integer"||h<=4095)throw "handle";_vspace_commit(h);_vspace_unregist(h);')
 case('flags_select_fields','local o={};local h=_vspace_regist(o,0);_vspace_commit(h);_vspace_restore(h);if(o.len()!=0)throw "unexpected fields";')
 case('defaults_before_commit',fixture+'local h=_vspace_regist(o,0x39b);_vspace_restore(h);if(o.x!=0||o.y!=0||o.width!=0||o.shape!=0||o.angle!=0.0||o.scale_x!=0.5||o.maskbits!=16||o.barrier!=15)throw "defaults";')
 case('restore_subset',fixture+'local h=_vspace_regist(o,0x39b);_vspace_commit(h);o.x=9;o.y=9;o.left=9;o.top=9;o.width=9;o.height=9;o.shape=9;o.angle=9.0;o.scale_x=9.0;o.scale_y=9.0;o.maskbits=9;o.barrier=9;_vspace_restore(h);if(o.x!=800||o.y!=160||o.width!=128||o.height!=32||o.shape!=3||o.angle!=0.25||o.scale_x!=9||o.scale_y!=9||o.maskbits!=9||o.barrier!=9)throw "restore subset";')
 case('missing_x','local h=_vspace_regist({},1);_vspace_commit(h);','"x" is not found.')
 case('missing_height','local h=_vspace_regist({left=0,top=0,width=5},2);_vspace_commit(h);','"height" is not found.')
 case('atomic_missing_property',fixture+'local h=_vspace_regist(o,0x28b);_vspace_commit(h);o.x=999;delete o.height;local failed=false;try{_vspace_commit(h);}catch(e){failed=true;}if(!failed)throw "did not fail";_vspace_restore(h);if(o.x!=800||o.height!=32)throw "partial mutation";')
 case('property_replacement',fixture+'local h=_vspace_regist(o,1);_vspace_commit(h);delete o.x;o.x<-123;_vspace_commit(h);o.x=0;_vspace_restore(h);if(o.x!=123)throw "stale property";')
 case('strong_ownership','local o={x=7,y=8},w=o.weakref(),h=_vspace_regist(o,1);o=null;collectgarbage();if(w.ref()==null)throw "lost object";_vspace_commit(h);_vspace_unregist(h);collectgarbage();if(w.ref()!=null)throw "leaked object";')
 case('null_object','local h=_vspace_regist(null,0);_vspace_commit(h);_vspace_restore(h);_vspace_unregist(h);')
 case('unregist_null_and_stale','_vspace_unregist(null);_vspace_unregist(123456);_vspace_commit(123456);_vspace_restore(123456);')
 case('stale_does_not_alias',fixture+'local old=_vspace_regist(o,1);_vspace_unregist(old);local h=_vspace_regist(o,1);if(h==old)throw "reused handle";_vspace_unregist(old);_vspace_commit(h);o.x=0;_vspace_restore(h);if(o.x!=800)throw "stale removed live object";')
 case('space_id_ignored',fixture+'local h=_vspace_regist(o,0x28b,12345);_vspace_commit(h);o.width=0;_vspace_restore(h);if(o.width!=128)throw "third arg";')
 case('thread_shared_host',fixture+'local h=newthread(function(){return _vspace_regist(o,1);}).call();_vspace_commit(h);o.x=0;_vspace_restore(h);if(o.x!=800)throw "thread";')
 case('unregist_during_property_get','local C=class{handle=0;function _get(k){if(k=="x"){::_vspace_unregist(handle);return 5;}if(k=="y")return 6;throw "unknown";}};local o=C();local h=_vspace_regist(o,1);o.handle=h;_vspace_commit(h);_vspace_restore(h);')
 case('frameset_missing_field','local h=_vspace_regist({},0x40);_vspace_commit(h);','"frameset" is not found.')
 # A frameset that is not a FramePointer clears the sub-shapes (commit 013274e0).
 case('frameset_null','local h=_vspace_regist({frameset=null},0x40);_vspace_commit(h);if(_vspace_lookup_collisions(h))throw "contacts";')
 case('bad_regist_args','_vspace_regist({});','_vspace_regist(object, flags')
 # The native reads the handle with a default of 0, finds no entity and returns.
 case('bad_handle_type','_vspace_commit("wrong");')
 case('bad_commit_args','_vspace_commit();','requires one handle')
 case('bad_numeric_property','_vspace_commit(_vspace_regist({x="bad",y=0},1));','integer property required: x')
 # A world change (01323350) moves linked entities into the root cell; unchanged ones stay there, reachable from every query.
 case('world_change_keeps_entities','_vspace_set_worldmetrics(1024,1024,4,0);local a={x=100,y=100,left=0,top=0,width=32,height=32,shape=3,maskbits=1,barrier=15},b=clone a;b.x=110;local ha=_vspace_regist(a,0x28b),hb=_vspace_regist(b,0x28b);_vspace_commit(ha);_vspace_commit(hb);_vspace_lookup_collisions(ha,1);if(!_vspace_lookup_collisions(hb,1))throw "before";_vspace_set_worldmetrics(1024,1024,4,0);if(!_vspace_lookup_collisions(ha,1))throw "after";',flags=('--sdl',))
 case('many_entities',fixture+'local hs=[];for(local i=0;i<1024;++i){local h=_vspace_regist(clone o,0x28b);_vspace_commit(h);hs.append(h);}foreach(h in hs)_vspace_unregist(h);')
 results=[]
 with tempfile.TemporaryDirectory(prefix='th175-space-') as directory:
  root=Path(directory);script=root/'test.nut';mount=root/'mount.tsv';mount.write_text(f'540ad5f4\t{script}\n')
  # The world metrics are registered with --sdl only; run SDL on its dummy drivers.
  env=dict(os.environ,SDL_VIDEO_DRIVER='dummy',SDL_AUDIO_DRIVER='dummy',SDL_RENDER_DRIVER='software')
  for name,source,error,flags in cases:
   script.write_text(source);r=subprocess.run([str(a.binary.resolve()),str(mount),'test.nut',*flags],capture_output=True,text=True,timeout=10,env=env);(a.work/(name+'.log')).write_text(r.stdout+r.stderr);assert r.returncode==(1 if error else 0) and (not error or error in r.stdout+r.stderr),(name,r.returncode,r.stdout,r.stderr);results.append({'name':name,'expectedFailure':bool(error),'exit':r.returncode})
 (a.work/'api-result.json').write_text(json.dumps({'success':True,'checks':results},indent=2)+'\n');print(f'{len(results)} VSpace API checks passed')
if __name__=='__main__':main()
