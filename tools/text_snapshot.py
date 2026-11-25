#!/usr/bin/env python3
"""Read font LUT and the six pre-registration button runs from a local title dump.

All extracted bytes and text remain private under work/. Addresses apply only to
work/dump-title-67449, not arbitrary processes or other game builds.
"""
import argparse
import json
from pathlib import Path
import struct


def extract(root, output):
    regions=[]
    for path in root.glob('*.bin'):
        start,end=map(lambda x:int(x,16),path.name.split('-')[:2])
        regions.append((start,end,path))
    def read(address,size):
        for start,end,path in regions:
            if start<=address and address+size<=end:
                with path.open('rb') as stream:
                    stream.seek(address-start)
                    data=stream.read(size)
                    if len(data)!=size:raise ValueError('short dump region')
                    return data
        raise ValueError(f'unmapped snapshot pointer {address:08x}')
    def u32(address):return struct.unpack('<I',read(address,4))[0]
    def f32(address):return struct.unpack('<f',read(address,4))[0]
    font=u32(0x0f3b0cc0)
    if u32(font)!=0x07e14334:raise ValueError('unexpected font_ft vtable/build')
    font_state=u32(font+8)
    lut=read(font_state+0x34,256)
    runs=[]
    for start,end,path in regions:
        if 'rw' not in path.name or end-start>32*1024*1024:continue
        data=path.read_bytes();offset=-1
        while True:
            offset=data.find(struct.pack('<I',0x0f3aa758),offset+1)
            if offset<0:break
            try:
                address=start+offset;state=u32(address+0x14)
                face=read(state+0x50,512).split(b'\0')[0].decode('utf-8')
                size,weight=u32(state+8),u32(state+12)
                if face!='genn_no_mincho-bold' or weight!=900 or size not in (12,16):continue
                node=u32(u32(u32(state+0x48))+8)
                if u32(node+8)!=1 or u32(node+0x44)!=0:continue
                text=read(node+1,1).decode('ascii')
                if text not in '012':continue
                runs.append(dict(address=f'{address:08x}',face=face,size=size,weight=weight,margin=u32(state+0x480),
                                 h_align=u32(state+0x48c),width=f32(state+0x498),height=f32(state+0x49c),
                                 x=f32(node+0x3c),y=f32(node+0x40),text=text))
            except (ValueError,UnicodeError,struct.error):continue
    if len(runs)!=6 or len({(r['size'],r['text']) for r in runs})!=6:raise ValueError('expected six initial input-guide button runs')
    output.mkdir(parents=True,exist_ok=True)
    (output/'coverage.bin').write_bytes(lut)
    (output/'runs.tsv').write_text(''.join('\t'.join(str(r[k]) for k in ('size','weight','margin','h_align','width','height','x','y','text'))+'\n' for r in runs))
    (output/'snapshot.json').write_text(json.dumps({'font_vtable':'07e14334','gamma':f32(font_state+0x30),'runs':runs},indent=2)+'\n')
    return len(runs)


if __name__=='__main__':
    project=Path(__file__).resolve().parent.parent
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dump',type=Path,default=project/'work/dump-title-67449')
    parser.add_argument('--output',type=Path,default=project/'work/text-tests/snapshot')
    args=parser.parse_args();print(f'{extract(args.dump,args.output)} original button layouts and 256 coverage entries extracted')
