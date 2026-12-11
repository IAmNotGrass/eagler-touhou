#!/usr/bin/env python3
"""Inspect Squirrel 3.1 Win32 serialized closures without executing them.

Format reference: upstream v3.1 squirrel/sqobject.cpp, SQFunctionProto::Load.
This reads structure and strings, not a source-code decompiler.
"""
import struct


class Closure:
    def __init__(self, data, capture=False):
        self.data = data
        self.pos = 0
        self.strings = set()
        self.functions = 0
        self.instructions = 0
        self.sources = set()
        self.capture = capture
        self.prototypes = []
        self.tag(b'\xfa\xfaRIQS')
        if self.take(12) != struct.pack('<III', 1, 4, 4):
            raise ValueError('expected Win32 closure: char=1, integer=4, float=4')
        self.source = self.proto(0)
        self.tag(b'LIAT')
        if self.pos != len(data):
            raise ValueError(f'{len(data) - self.pos} trailing bytes')

    def take(self, n):
        if n < 0 or self.pos + n > len(self.data):
            raise ValueError(f'truncated bytecode at {self.pos:#x}, need {n}')
        b = self.data[self.pos:self.pos + n]
        self.pos += n
        return b

    def integer(self):
        return struct.unpack('<i', self.take(4))[0]

    def tag(self, tag=b'TRAP'):
        if self.take(len(tag)) != tag:
            raise ValueError(f'bad section tag at {self.pos - len(tag):#x}')

    def obj(self):
        kind = self.integer() & 0xffffff
        if kind == 16:
            s = self.take(self.integer()).decode('utf-8', errors='surrogateescape')
            self.strings.add(s)
            return s
        if kind in (2, 8):
            return self.integer()
        elif kind == 4:
            return struct.unpack('<f', self.take(4))[0]
        elif kind != 1:
            raise ValueError(f'unsupported literal {kind:#x} at {self.pos:#x}')
        return None

    def proto(self, depth):
        if depth > 200:
            raise ValueError('excessive nested function depth')
        self.functions += 1
        self.tag()
        source = self.obj()
        name = self.obj()
        if isinstance(source, str):
            self.sources.add(source)
        self.tag()
        counts = [self.integer() for _ in range(8)]
        if any(n < 0 or n > len(self.data) for n in counts):
            raise ValueError('invalid function counts')
        literals, params, outers, locals_, lines, defaults, instructions, funcs = counts
        self.tag()
        literal_values = []
        for _ in range(literals):
            literal_values.append(self.obj())
        self.tag()
        for _ in range(params):
            self.obj()
        self.tag()
        for _ in range(outers):
            self.take(4)
            self.obj()
            self.obj()
        self.tag()
        for _ in range(locals_):
            self.obj()
            self.take(12)
        self.tag()
        line_data = self.take(lines * 8)
        self.tag()
        self.take(defaults * 4)
        self.tag()
        instruction_data = self.take(instructions * 8)
        if self.capture:
            self.prototypes.append({'source': source, 'name': name, 'depth': depth,
                                    'literals': literal_values,
                                    'lines': list(struct.iter_unpack('<II', line_data)),
                                    'instructions': list(struct.iter_unpack('<iBBBB', instruction_data))})
        self.instructions += instructions
        self.tag()
        for _ in range(funcs):
            self.proto(depth + 1)
        self.take(9)  # SQInteger stacksize, bool generator, SQInteger varparams
        return source


if __name__ == '__main__':
    import argparse
    import json
    from pathlib import Path
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('file', type=Path)
    parser.add_argument('--instructions', action='store_true', help='include function literals and numeric opcodes')
    args = parser.parse_args()
    closure = Closure(args.file.read_bytes(), capture=args.instructions)
    result = {'source': closure.source, 'functions': closure.functions,
                      'instructions': closure.instructions,
                      'strings': sorted(closure.strings)}
    if args.instructions:
        result['prototypes'] = closure.prototypes
    print(json.dumps(result, ensure_ascii=True, indent=2))
