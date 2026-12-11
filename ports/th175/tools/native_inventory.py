#!/usr/bin/env python3
"""Recover evidenced Squirrel native registrations from relocated AVS dumps.

Recognizes this build's pushstring/newclosure/newslot sequences. Results are
registration evidence, not a promise to enumerate dynamic/table registrations.
"""
import argparse
from collections import Counter
import json
from pathlib import Path
import re
import struct
import sys


def pe_info(data):
    pe = struct.unpack_from('<I', data, 0x3c)[0]
    count, optional_size = struct.unpack_from('<H', data, pe + 6)[0], struct.unpack_from('<H', data, pe + 20)[0]
    sections = []
    for i in range(count):
        p = pe + 24 + optional_size + 40*i
        size, address = struct.unpack_from('<II', data, p + 8)
        flags = struct.unpack_from('<I', data, p + 36)[0]
        sections.append((address, address+size, flags))
    return sections


def scan(path):
    data = path.read_bytes()
    base = int(path.name[:8], 16)
    sections = pe_info(data)
    executable = [(a, b) for a, b, flags in sections if flags & 0x20000000]
    def is_code(value):
        return any(a <= value-base < b for a, b in executable)
    rows = []
    for start, end in executable:
        block = data[start:end]
        for match in re.finditer(b'\x6a\xff\x68', block):
            p = start + match.start() + 2
            string_address = struct.unpack_from('<I', data, p+1)[0]
            off = string_address-base
            if not 0 <= off < len(data):
                continue
            stop = data.find(b'\0', off, off+121)
            if stop < 0:
                continue
            name = data[off:stop]
            if not re.fullmatch(rb'[A-Za-z_][A-Za-z_0-9]*', name):
                continue
            window = data[p+5:p+120]
            next_name = window.find(b'\x6a\xff\x68')
            if next_name >= 0:
                window = window[:next_name]
            # Look for push <function address>, preceded by push 0 freevars.
            for closure in re.finditer(b'\x6a\x00\x68', window):
                q = p+5+closure.start()+2
                callback = struct.unpack_from('<I', data, q+1)[0]
                if not is_code(callback):
                    continue
                before = data[p+5:q]
                after = data[q+5:q+40]
                later = data[q+5:q+80]
                virtual = (b'\xac\x00\x00\x00' in before and
                           b'\x98\x00\x00\x00' in before + after and
                           b'\x70\x01\x00\x00' in later)
                direct = False
                if path.name.startswith('05db0000_'):
                    def calls(chunk, addr):
                        return [addr+i+5+struct.unpack_from('<i',chunk,i+1)[0]
                                for i in range(len(chunk)-4) if chunk[i]==0xe8]
                    direct = base+0x6e60 in calls(before,base+p+5) and base+0x8530 in calls(after,base+q+5)
                if virtual or direct:
                    rows.append({'module': path.name[9:], 'name': name.decode(),
                                 'function': f'{callback:08x}', 'registration': f'{base+p:08x}',
                                 'string': f'{string_address:08x}',
                                 'evidence': 'pushstring/newclosure/newslot' if virtual else 'direct Squirrel calls'})
                break
    return rows


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('modules', type=Path)
    parser.add_argument('--out', type=Path, required=True)
    args = parser.parse_args()
    rows = [row for p in sorted(args.modules.iterdir()) if p.is_file() and p.name.endswith(('.avs','.exe')) for row in scan(p)]
    args.out.write_text(json.dumps({'count': len(rows), 'by_module':dict(Counter(r['module'] for r in rows)), 'registrations':rows},indent=2)+'\n')
    print(json.dumps({'count':len(rows),'by_module':dict(Counter(r['module'] for r in rows))},indent=2))


if __name__ == '__main__':
    main()
