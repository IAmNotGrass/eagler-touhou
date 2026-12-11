#!/usr/bin/env python3
"""Extract local ripple state from the existing title dump; write only derived work files."""
import argparse
import json
from pathlib import Path
import struct


def extract(root,out):
    regions=[]
    for path in root.glob('*.bin'):
        start,end=[int(x,16) for x in path.name.split('-')[:2]];regions.append((start,end,path))
    def read(address,size):
        for start,end,path in regions:
            if start<=address and address+size<=end:
                with path.open('rb') as stream:stream.seek(address-start);data=stream.read(size)
                if len(data)==size:return data
        raise ValueError(f'unmapped ripple address {address:08x}')
    def u32(address):return struct.unpack('<I',read(address,4))[0]
    found=[]
    for start,end,path in regions:
        if 'rw' not in path.name:continue
        data=path.read_bytes();offset=-1
        while True:
            offset=data.find(struct.pack('<I',0x013b4050),offset+1)
            if offset<0:break
            try:
                address=start+offset;state=u32(address+0x14)
                if (u32(state+12),u32(state+16))!=(256,256):continue
                a,b=state+0x2d4,state+0x402d4
                if {u32(state+0x802e0),u32(state+0x802e4)}!={a,b}:continue
                found.append((address,state,read(state,0x802e8)))
            except ValueError:continue
    if len(found)!=1:raise ValueError(f'expected one ripple, found {len(found)}')
    address,state,data=found[0];out.mkdir(parents=True,exist_ok=True)
    (out/'state.bin').write_bytes(data)
    report=dict(object=f'{address:08x}',state=f'{state:08x}',ticks=u32(state+0x802dc),phase=u32(state+0x802d4),
                countdown=u32(state+0x802d8),output=(u32(state+0x802e4)-(state+0x2d4))//0x40000,
                x=u32(0x13b83b0),y=u32(0x13b83c4))
    (out/'snapshot.json').write_text(json.dumps(report,indent=2)+'\n')
    # A compact test descriptor; native PTRs remain private in state.bin.
    (out/'control.bin').write_bytes(struct.pack('<III',report['output'],report['x'],report['y']))
    return report


if __name__=='__main__':
    project=Path(__file__).resolve().parent.parent
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dump',type=Path,default=project/'work/dump-title-67449')
    parser.add_argument('--output',type=Path,default=project/'work/ripple-tests/snapshot')
    args=parser.parse_args();print(json.dumps(extract(args.dump,args.output)))
