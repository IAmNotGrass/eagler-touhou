#!/usr/bin/env python3
"""Summarize a recorder vspace-memory.bin (tools/recorder/vspace_diagnostic.h).

Reports how new vspace entities reuse freed entity blocks: whether the bounds
a new entity starts with are exactly those its block held when the previous
entity was freed, and which of the free blocks the heap handed out (most
recently freed, or another one). --frame N lists the records of one frame.

  python3 -I tools/vspace_memory.py work/oracle/runs/<label>/vspace-memory.bin [--frame N]
"""
import argparse
import struct
import sys
from collections import Counter, OrderedDict


def records(path):
    data = open(path, 'rb').read()
    if data[:8] != b'THVSP001':
        sys.exit(f'{path}: not a vspace memory log')
    for off in range(8, len(data) - 47, 48):
        r = struct.unpack_from('<12I', data, off)
        yield (chr(r[0]), r[1], r[2], struct.unpack('<4i', struct.pack('<4I', *r[3:7])),
               struct.unpack('<2i', struct.pack('<2I', *r[7:9])), r[9:12])


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('log')
    ap.add_argument('--frame', type=int, action='append', default=[], help='list the records of this frame')
    args = ap.parse_args()

    freed = OrderedDict()      # address -> bounds at free time, in free order
    kinds = Counter()
    reuse = Counter()
    first = {}
    for kind, frame, addr, b, xy, extra in records(args.log):
        kinds[kind] += 1
        if frame in args.frame:
            print(f'{kind} frame {frame} entity {addr:08x} b={list(b)} x,y={list(xy)} extra={[hex(v) for v in extra]}')
        if kind == 'F':
            freed.pop(addr, None)
            freed[addr] = b
        elif kind == 'A':
            first[addr] = b
            if addr in freed:
                order = list(freed)
                rank = len(order) - 1 - order.index(addr)   # 0 = most recently freed
                same = freed.pop(addr) == b
                reuse['freed block, bounds kept' if same else 'freed block, bounds changed'] += 1
                reuse[f'rank {min(rank, 9)}{"+" if rank >= 9 else ""}'] += 1
            else:
                reuse['block never held an entity' if b == (0, 0, 0, 0) else 'other block, nonzero bounds'] += 1
    print('records:', dict(kinds))
    for k, v in sorted(reuse.items()):
        print(f'  {k}: {v}')


if __name__ == '__main__':
    main()
