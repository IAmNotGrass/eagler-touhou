#!/usr/bin/env python3
"""Recover compiled CGS float programs from a local th175 title-screen memory dump.

Output contains original compiled instructions; keep it under ignored work/.
The default vtable address is specific to the recorded Steam build/runtime.
"""
import argparse
import json
from pathlib import Path
import struct


class Memory:
    def __init__(self, root):
        self.regions = []
        for path in root.glob('*.bin'):
            start, end, *_ = path.stem.split('-')
            self.regions.append((int(start, 16), int(end, 16), path))

    def read(self, address, size):
        for start, end, path in self.regions:
            if start <= address and address + size <= end:
                with path.open('rb') as source:
                    source.seek(address - start)
                    data = source.read(size)
                if len(data) == size:
                    return data
        raise ValueError(f'address unavailable: {address:08x}+{size:x}')

    def word(self, address):
        return struct.unpack('<I', self.read(address, 4))[0]


def recover(root, vtable):
    memory = Memory(root)
    records = []
    for start, end, path in memory.regions:
        if 'rw' not in path.name:
            continue
        raw, position = path.read_bytes(), 0
        while (position := raw.find(struct.pack('<I', vtable), position)) >= 0:
            address = start + position
            position += 4
            if address % 4:
                continue
            try:
                obj = memory.word(address + 8)
                code0, code1 = struct.unpack('<2I', memory.read(obj, 8))
                var0, var1 = struct.unpack('<2I', memory.read(obj + 0x18, 8))
                if not (0 < code1-code0 <= 16384*24 and (code1-code0) % 24 == 0
                        and 0 < var1-var0 <= 256*276 and (var1-var0) % 276 == 0):
                    continue
                fields = []
                for cursor in range(var0, var1, 276):
                    row = memory.read(cursor, 276)
                    tag, slot = struct.unpack_from('<2I', row)
                    scope = struct.unpack_from('<I', row, 268)[0]
                    if tag != 10 or row[272] != 1 or scope != 0:
                        raise ValueError('not a supported extern-float program')
                    name = row[8:264].split(b'\0')[0].decode('ascii')
                    if not name.isidentifier() or slot != len(fields):
                        raise ValueError('invalid field table')
                    fields.append(name)
                instructions = [list(struct.unpack_from('<3I', memory.read(cursor, 24)))
                                for cursor in range(code0, code1, 24)]
                if any(i[0] not in (0, 1, 2, 3, 6, 7, 9, 10) for i in instructions):
                    continue
                records.append({'address': f'{address:08x}', 'object': f'{obj:08x}',
                                'fields': fields, 'instructions': instructions})
            except (OSError, UnicodeError, ValueError, struct.error):
                continue
    return {'format': 'th175-cgs-snapshot-1', 'vtable': f'{vtable:08x}', 'programs': records}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('dump', type=Path)
    parser.add_argument('--vtable', type=lambda x: int(x, 16), default=0x08d7f324)
    parser.add_argument('--out', type=Path, required=True)
    args = parser.parse_args()
    snapshot = recover(args.dump, args.vtable)
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(json.dumps(snapshot, indent=2) + '\n')
    print(json.dumps({'programs': len(snapshot['programs']), 'instructions': sum(len(p['instructions']) for p in snapshot['programs'])}))
    if not snapshot['programs']:
        parser.exit(1, 'No supported programs found; check build and vtable address.\n')


if __name__ == '__main__': main()
