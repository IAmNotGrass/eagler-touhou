#!/usr/bin/env python3
"""Cross-check the host with an independent codec, real save copy and malformed data."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import random
import struct
import subprocess
import sys
import tempfile


def fnv(text):
    value=0x811c9dc5
    for byte in text.encode():value=((value^byte)*0x1000193)&0xffffffff
    return f'{value:08x}'


def main():
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('binary',type=Path)
    parser.add_argument('--original-copy',type=Path,required=True)
    parser.add_argument('--report',type=Path)
    args=parser.parse_args();sys.path.insert(0,str(Path(__file__).resolve().parent))
    import save_codec as ref
    original=args.original_copy.read_bytes();original_hash=hashlib.sha256(original).hexdigest();original_value=ref.decode(original)
    checks=0;roundtrips=0;random_source=random.Random(175)
    with tempfile.TemporaryDirectory(prefix='th175-save-test-') as directory:
        root=Path(directory);userdata=root/'userdata';userdata.mkdir();script=root/'test.nut';table=root/'mount.tsv';fixture=root/'fixture.dat'
        def run(source,fixtures=None,expected=0,message=None):
            nonlocal checks
            script.write_text(source);rows={fnv('test.nut'):script}
            for name,data in (fixtures or {}).items():
                path=root/(fnv(name)+'.dat');path.write_bytes(data);rows[fnv(name)]=path
            table.write_text(''.join(f'{key}\t{path}\n' for key,path in rows.items()))
            result=subprocess.run([str(args.binary.resolve()),str(table),'test.nut','--user-data',str(userdata)],capture_output=True,text=True,timeout=15)
            assert result.returncode==expected,(result.returncode,result.stdout,result.stderr)
            if message:assert message in result.stdout,(message,result.stdout,result.stderr)
            checks+=1;return result.stdout
        def sample(depth=0):
            tag=random_source.choice([ref.INTEGER,ref.FLOAT,ref.BOOL,ref.STRING]+([ref.TABLE,ref.ARRAY]*2 if depth<4 else []))
            if tag in (ref.TABLE,ref.ARRAY):return tag,[(f'k{i}'.encode(),sample(depth+1)) for i in range(random_source.randrange(5))]
            if tag==ref.INTEGER:return tag,random_source.getrandbits(32)
            if tag==ref.FLOAT:return tag,random_source.getrandbits(32)&0xfeffffff # avoid signaling NaNs in the randomized corpus
            if tag==ref.BOOL:return tag,random_source.randrange(2)
            return tag,random_source.choice(['','日本語','quote" slash\\ newline\n','plain']).encode()
        corpus=[(ref.TABLE,[(b'value',sample())]) for _ in range(256)]
        corpus.extend((ref.TABLE,[(b'value',(ref.FLOAT,bits))]) for bits in [0,0x80000000,1,0x7f7fffff,0x7f800000,0xff800000,0x7fc01234])
        corpus.append((ref.TABLE,[(b'value',(ref.BOOL,7))]))
        corpus.append((ref.TABLE,[(b'key',(ref.INTEGER,1)),(b'key',(ref.INTEGER,2))]))
        fixtures={f'fixture/{i}':ref.encode(value) for i,value in enumerate(corpus)}
        fixtures['fixture/original']=original;corpus.append(original_value)
        paths=[f'fixture/{i}' for i in range(len(corpus)-1)]+['fixture/original']
        source='local values=[];foreach(path in '+json.dumps(paths)+'){local t=_restore(path);if(t==null)throw "fixture rejected";values.append(t);} if(!_dump({values=values},"save.dat"))throw "dump rejected";'
        run(source,fixtures)
        combined=ref.decode((userdata/'save.dat').read_bytes());actual=dict(combined[1])[b'values'][1]
        assert len(actual)==len(corpus)
        for (_,value),expected in zip(actual,corpus):assert ref.canonical(value)==ref.canonical(expected),(value,expected)
        roundtrips=len(corpus)
        # Exact bytes for a fixed-order one-entry table, not just self-roundtrip.
        run('if(!_dump({answer=42},"save.dat"))throw "write failed";')
        assert (userdata/'save.dat').read_bytes()==ref.encode((ref.TABLE,[(b'answer',(ref.INTEGER,42))]))
        for label,value,source in [
            ('int_min',0x80000000,'-2147483647-1'),('int_max',0x7fffffff,'2147483647'),('int_neg',0xffffffff,'-1')]:
            run(f'if(!_dump({{value={source}}},"save.dat"))throw "write";')
            assert (userdata/'save.dat').read_bytes()==ref.encode((ref.TABLE,[(b'value',(ref.INTEGER,value))]))
        run('local t={x=[true,false,0.5,"日本語",{},[]]};if(!_dump(t,"system.dat"))throw "dump";local r=_restore("system.dat");if(typeof r.x!="array" || r.x.len()!=6 || r.x[2]!=0.5 || r.x[3]!="日本語")throw "roundtrip";')
        run('local t={};t.value<-"prefix"+format("%c",0)+"tail";t["key"+format("%c",0)+"tail"]<-"x";if(!_dump(t,"save.dat"))throw "dump";local r=_restore("save.dat");if(r.value!="prefix" || r.key!="x")throw "NUL truncation";')
        run('local sub={x=1};if(!_dump({a=sub,b=sub},"save.dat"))throw "shared table";local r=_restore("save.dat");r.a.x=2;if(r.b.x!=1)throw "alias unexpectedly retained";')
        run('local t={a=1};t.setdelegate({_get=function(k){throw "get";},_nexti=function(k){throw "next";}});if(!_dump(t,"save.dat"))throw "delegate affected dump";')
        previous=(userdata/'save.dat').read_bytes()
        failures=['null','[]','{x=null}','{x=function(){}}','{[1]=2}','{[""]=2}','{x=class {}}']
        for value in failures:
            run(f'if(_dump({value},"save.dat"))throw "unsupported value accepted";')
            assert (userdata/'save.dat').read_bytes()==previous
        run('local t={};t.x<-t;if(_dump(t,"save.dat"))throw "cycle accepted";t.x=null;collectgarbage();')
        assert (userdata/'save.dat').read_bytes()==previous
        run('local a=[];a.append(a);if(_dump({a=a},"save.dat"))throw "array cycle accepted";a.clear();collectgarbage();')
        assert (userdata/'save.dat').read_bytes()==previous
        run('local t={};local p=t;for(local i=0;i<70;i++){p.x<-{};p=p.x;}if(_dump(t,"save.dat"))throw "depth limit";')
        assert (userdata/'save.dat').read_bytes()==previous
        run('if(_restore("missing")!=null)throw "missing file";')
        malformed=[b'',b'1',b'1234',b'1234567',b'123456789',original[:-4],bytes([original[0]^1])+original[1:],original[:20]+bytes([original[20]^1])+original[21:]]
        malformed += [ref.wrap(b'x\0'+struct.pack('<I',0x01000001)),ref.wrap(b'x\0'+struct.pack('<I',0xdeadbeef)),ref.wrap(b'\0extra'),ref.wrap(b'xxxxxxxx'),ref.wrap(b'x\0'+struct.pack('<I',ref.STRING)+b'no terminator')]
        deep=b'x\0'+struct.pack('<I',ref.TABLE)
        malformed.append(ref.wrap(deep*70+b'\0'*71))
        for data in malformed:run('if(_restore("bad")!=null)throw "malformed file accepted";',{'bad':data})
        # Existing malformed userdata triggers the same null path as an absent file.
        (userdata/'save.dat').write_bytes(b'');run('if(_restore("save.dat")!=null)throw "empty file";')
        run('_restore();',expected=1,message='_restore(path)')
        run('_dump({});',expected=1,message='_dump(table, path)')
        run('_dump({},"../outside");',expected=1,message='isolated save.dat/system.dat')
        outside=root/'outside.dat';outside.write_bytes(b'UNCHANGED');(userdata/'save.dat').unlink();(userdata/'save.dat').symlink_to(outside)
        run('if(_dump({},"save.dat") || _restore("save.dat")!=null)throw "symlink followed";');assert outside.read_bytes()==b'UNCHANGED'
        (userdata/'save.dat').unlink();os.link(outside,userdata/'save.dat');run('if(!_dump({},"save.dat"))throw "hardlink replacement";');assert outside.read_bytes()==b'UNCHANGED'
        assert (userdata/'save.dat').stat().st_ino!=outside.stat().st_ino
        assert not list(userdata.glob('.probe-save-*'))
        assert args.original_copy.read_bytes()==original
    report=dict(checks=checks,roundtrip_cases=roundtrips,original_sha256=original_hash,original_bytes=len(original),original_tags={f'{k:08x}':v for k,v in ref.counts(original_value).items()},result='passed')
    if args.report:args.report.write_text(json.dumps(report,indent=2)+'\n')
    print(json.dumps(report))


if __name__=='__main__':main()
