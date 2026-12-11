#!/usr/bin/env python3
"""Exercise script object ownership, tree mutation, and actual lifecycle calls."""
import argparse,json,os,subprocess,tempfile
from pathlib import Path

def main():
 p=argparse.ArgumentParser(description=__doc__);p.add_argument('binary',type=Path);p.add_argument('--work',type=Path,default=Path('work/gameobject-tests'));a=p.parse_args();a.work.mkdir(parents=True,exist_ok=True)
 cases=[]
 factory='''local calls=[]; local make=function(name,env){if(this!=factory_env)throw "factory binding";if(name!="test"||env!=spawn_env)throw "factory args";return {label="A",construct=function(){calls.append("c"+label);},destruct=function(){calls.append("d"+label);},interactive=function(){calls.append("i"+label);},determination=function(){calls.append("q"+label);},plot=function(){calls.append("p"+label);},kill=function(){calls.append("k"+label);_gameobject_remove(native_handle);}};};local factory_env={};local spawn_env={};_gameobject_regist_classfactory("test",make,factory_env);'''
 # Squirrel closures cannot refer to a local declared after their declaration.
 factory=factory.replace('local calls=[]; local make=', 'local calls=[]; local factory_env={};local spawn_env={};local make=').replace('local factory_env={};local spawn_env={};_gameobject_regist','_gameobject_regist')
 def case(name,script,expected=0,message=''):cases.append((name,script,expected,message))
 case('factory_construct_order',factory+'local o=_gameobject_spawn("test",spawn_env);if(typeof o.native_handle!="userdata"||calls.len()!=1||calls[0]!="cA")throw "construct";_gameobject_interactive();_gameobject_plot();if(calls.len()!=4||calls[1]!="iA"||calls[2]!="qA"||calls[3]!="pA")throw "phases";')
 case('missing_factory','if(_gameobject_spawn("absent",null)!=null)throw "missing";')
 case('null_factory','_gameobject_regist_classfactory("test",function(n,e){return null;},null);if(_gameobject_spawn("test",null)!=null)throw "null";')
 case('bad_factory','_gameobject_regist_classfactory("test",function(n,e){return 7;},null);_gameobject_spawn("test",null);',1,'factory must return a table')
 case('factory_exception','_gameobject_regist_classfactory("test",function(n,e){throw "FACTORY_ERROR";},null);_gameobject_spawn("test",null);',1,'FACTORY_ERROR')
 case('instance_gc_ownership',factory+'local o=_gameobject_spawn("test",spawn_env);local w=o.weakref();o=null;collectgarbage();if(w.ref()==null)throw "lost active instance";local id=w.ref().native_handle;_gameobject_remove(id);collectgarbage();if(w.ref()!=null)throw "removed object retained";if(calls.top()!="dA")throw "no destructor";_gameobject_remove(id);')
 case('two_pass_order',factory+'local a=_gameobject_spawn("test",spawn_env),b=_gameobject_spawn("test",spawn_env);b.label="B";calls.clear();_gameobject_interactive();if(calls.len()!=4||calls[0]!="iA"||calls[1]!="iB"||calls[2]!="qA"||calls[3]!="qB")throw "phase order";')
 case('tree_and_reparent',factory+'''local a=_gameobject_spawn("test",spawn_env),b=_gameobject_spawn("test",spawn_env),c=_gameobject_spawn("test",spawn_env);local ha=a.native_handle,hb=b.native_handle,hc=c.native_handle;_gameobject_add_child(ha,hb);if(_gameobject_get_root()!=a||_gameobject_get_child(ha)!=b||_gameobject_get_parent(hb)!=a||_gameobject_get_next(ha)!=c||_gameobject_get_nextrecursive(ha)!=b||_gameobject_get_nextrecursive(hb)!=c)throw "tree";_gameobject_add_child(null,hb);if(_gameobject_get_next(hc)!=b||_gameobject_get_prev(hb)!=c)throw "root append";_gameobject_detach(hc);if(_gameobject_get_next(ha)!=b||_gameobject_get_parent(hc)!=null)throw "detach";''')
 case('cycle_rejected',factory+'local a=_gameobject_spawn("test",spawn_env);_gameobject_add_child(a.native_handle,a.native_handle);',1,'parent cycle')
 case('groups_only_filter_interactive',factory+'local o=_gameobject_spawn("test",spawn_env);_gameobject_set_group(o.native_handle,2);_gameobject_limit_group(-1,1);calls.clear();_gameobject_interactive();_gameobject_plot();if(calls.len()!=2||calls[0]!="qA"||calls[1]!="pA")throw "group filtering";')
 case('stop_countdown',factory+'local o=_gameobject_spawn("test",spawn_env);calls.clear();_gameobject_set_stop(2);if(_gameobject_get_active_group()!=0)throw "stop mask";_gameobject_interactive();_gameobject_interactive();if(calls.len()!=0)throw "stop";_gameobject_interactive();if(calls.len()!=2)throw "resume";')
 case('limit_reset_before_tick',factory+'_gameobject_spawn("test",spawn_env);calls.clear();_gameobject_limit_group(1,0);_gameobject_interactive();if(calls.len()!=2||_gameobject_get_active_group()!=-268435457)throw "limit expiry";')
 case('cached_interactive_dynamic_destructor',factory+'local o=_gameobject_spawn("test",spawn_env);o.interactive=function(){throw "must use cache";};o.destruct=function(){calls.append("changed");};calls.clear();_gameobject_interactive();_gameobject_remove(o.native_handle);if(calls[0]!="iA"||calls.top()!="changed")throw "cache/destruct";')
 case('overload',factory+'local o=_gameobject_spawn("test",spawn_env);o.custom<-function(){calls.append("custom");};_gameobject_overload(o.native_handle,1,"custom");calls.clear();_gameobject_interactive();if(calls[0]!="custom"||calls[1]!="qA")throw "overload";_gameobject_overload(o.native_handle,1,"absent");calls.clear();_gameobject_interactive();if(calls[0]!="iA")throw "overload reset";')
 case('self_remove','local log=[];_gameobject_regist_classfactory("test",function(n,e){return {interactive=function(){log.append("i");_gameobject_remove(native_handle);},determination=function(){throw "removed determination";},destruct=function(){log.append("d");}};},null);_gameobject_spawn("test",null);_gameobject_interactive();if(log.len()!=2||log[1]!="d"||_gameobject_get_root()!=null)throw "self removal";')
 case('spawn_in_update','local log=[];local child=false;_gameobject_regist_classfactory("test",function(n,e){return {interactive=function(){log.append("i");if(!child){child=true;_gameobject_spawn("test",null);}},determination=function(){log.append("q");}};},null);_gameobject_spawn("test",null);_gameobject_interactive();if(log.len()!=3||log[0]!="i"||log[1]!="q"||log[2]!="q")throw "spawn pass visibility";')
 case('clear_kill_destruct',factory+'local a=_gameobject_spawn("test",spawn_env),b=_gameobject_spawn("test",spawn_env);b.label="B";_gameobject_add_child(a.native_handle,b.native_handle);calls.clear();_gameobject_clear();if(calls.len()!=4||calls[0]!="kA"||calls[1]!="dA"||calls[2]!="kB"||calls[3]!="dB"||_gameobject_get_root()!=null)throw "clear";')
 # gameobject.avs ignores a failing callback: the error is printed, the object stays (notes/18).
 case('construct_error_kept','_gameobject_regist_classfactory("test",function(n,e){return {construct=function(){throw "CONSTRUCT_ERROR";}};},null);local o=_gameobject_spawn("test",null);if(o==null||_gameobject_get_root()!=o)throw "failed construct dropped the object";',0,'CONSTRUCT_ERROR')
 case('destruct_error_removed','_gameobject_regist_classfactory("test",function(n,e){return {destruct=function(){throw "DESTRUCT_ERROR";}};},null);local o=_gameobject_spawn("test",null);_gameobject_remove(o.native_handle);if(_gameobject_get_root()!=null)throw "failed destruct kept the object";',0,'DESTRUCT_ERROR')
 case('stale_handle',factory+'local a=_gameobject_spawn("test",spawn_env),id=a.native_handle;_gameobject_remove(id);local b=_gameobject_spawn("test",spawn_env);if(b.native_handle==id)throw "handle reused";_gameobject_remove(id);if(_gameobject_get_root()!=b)throw "stale removed live";')
 case('thread_shared_host','local t=newthread(function(){_gameobject_regist_classfactory("test",function(n,e){return {};},null);return _gameobject_spawn("test",null);});local o=t.call();if(_gameobject_get_root()!=o)throw "thread world";')
 case('callback_error_ignored',factory+'local o=_gameobject_spawn("test",spawn_env);o.bad<-function(){throw "UPDATE_ERROR";};_gameobject_overload(o.native_handle,1,"bad");calls.clear();_gameobject_interactive();if(calls.len()!=1||calls[0]!="qA"||_gameobject_get_root()!=o)throw "failed interactive stopped the walk";',0,'UPDATE_ERROR')
 case('bad_handle','_gameobject_remove(5);',1,'handle must be a userpointer')
 case('bad_spawn_args','_gameobject_spawn("test");',1,'_gameobject_spawn(name, environment)')
 case('copy_shallow_overwrite','local a={x=1,nested=[]};local b={x=2,y=3};if(_copy_table(a,b)!=null||b.x!=1||b.y!=3||b.nested!=a.nested)throw "copy";_copy_table(b,b);')
 case('copy_weak_reference','local a={};local w=a.weakref();local source={value=w},dest={};_copy_table(source,dest);a=null;collectgarbage();if(source.value!=null||dest.value!=null)throw "weakref became strong";')
 case('copy_does_not_copy_delegate','local source={x=1};source.setdelegate({inherited=2});local dest={};_copy_table(source,dest);if(dest.x!=1||("inherited" in dest))throw "delegate copied";')
 case('copy_bad_args','_copy_table({},null);',1,'_copy_table(source_table, destination_table)')
 results=[]
 with tempfile.TemporaryDirectory(prefix='th175-object-') as directory:
  root=Path(directory)
  for name,script,expected,message in cases:
   file=root/'test.nut';file.write_text(script);key=0x811c9dc5
   for byte in b'test.nut':key=((key^byte)*0x1000193)&0xffffffff
   mount=root/'mount.tsv';mount.write_text(f'{key:08x}\t{file}\n')
   r=subprocess.run([str(a.binary.resolve()),str(mount),'test.nut'],capture_output=True,text=True,timeout=10)
   (a.work/(name+'.log')).write_text(r.stdout+r.stderr)
   assert r.returncode==expected and (not message or message in r.stdout+r.stderr),(name,r.returncode,r.stdout,r.stderr)
   results.append({'name':name,'exit':r.returncode,'expected':expected})
 (a.work/'api-result.json').write_text(json.dumps({'success':True,'checks':results},indent=2)+'\n');print(f'{len(results)} gameobject API checks passed')
if __name__=='__main__':main()
