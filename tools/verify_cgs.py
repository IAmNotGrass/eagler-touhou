#!/usr/bin/env python3
"""Compare host CGS results with an independent interpreter of original dumped instructions.

Requires local game assets and cgs_snapshot.py output. Does not execute Windows code.
"""
import argparse
import json
from pathlib import Path
import random
import struct
import subprocess
import tempfile


def f32(value):
    return struct.unpack('<f', struct.pack('<f', value))[0]


def reference(program, inputs, frames):
    values = list(inputs)
    history = []
    for frame in range(frames):
        stack = []
        for op, arg, kind in program['instructions']:
            if op == 7: stack.append(('address', arg))
            elif op == 6: stack.append(float(values[arg]))
            elif op in (0, 1, 2, 3):
                right, left = stack.pop(), stack.pop()
                stack.append((left + right) if op == 0 else (left - right) if op == 1 else (left * right) if op == 2 else (left / right))
            elif op == 10:
                value, address = stack.pop(), stack.pop()
                assert address[0] == 'address'
                values[address[1]] = value
                stack.append(value)
            elif op == 9: stack.pop()
            else: raise ValueError(f'unsupported reference opcode: {op}')
        assert not stack
        values = [f32(x) for x in values]
        history.append(list(values))
    return history


def fnv(name):
    value = 0x811c9dc5
    for byte in name.encode(): value = ((value ^ byte) * 0x1000193) & 0xffffffff
    return f'{value:08x}'


def literal(value):
    return str(value) if isinstance(value, int) else repr(float(value))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('binary', type=Path)
    parser.add_argument('--extract', type=Path, required=True)
    parser.add_argument('--snapshot', type=Path, required=True)
    parser.add_argument('--cases', type=int, default=128)
    parser.add_argument('--frames', type=int, default=30)
    args = parser.parse_args()
    if not 1 <= args.cases <= 1024 or not 1 <= args.frames <= 1000:
        parser.error('cases must be 1..1024, frames 1..1000')
    snapshot = json.loads(args.snapshot.read_text())
    assert snapshot['format'] == 'th175-cgs-snapshot-1'
    root = args.extract.resolve(); manifest = json.loads((root / 'manifest.json').read_text())
    randomizer = random.Random(175)
    source, mounts, count = [], [], 0
    names = {('x', 'y', 'vx', 'vy'): 'commit_velocity', ('x', 'y', 'v', 'vx', 'vy'): 'commit_v_velocity',
             ('x', 'y', 'g', 'vx', 'vy'): 'commit_g_velocity'}
    seen = set()
    for program in snapshot['programs']:
        fields = tuple(program['fields'])
        assert fields in names and fields not in seen
        seen.add(fields)
        name = 'data/script/cgs/' + names[fields] + '.cgs'
        row = manifest['effective'][fnv(name)]
        path = (root / row['package'] / row['file']).resolve(); path.relative_to(root)
        mounts.append(f'{fnv(name)}\t{path}\n')
        source.append('{local program=_cgs_compile_file(' + json.dumps(name) + ');')
        for case in range(args.cases):
            inputs = [f32(randomizer.uniform(-1e6, 1e6) if k in ('x', 'y') else randomizer.uniform(-4, 4)) for k in fields]
            if case == 0:
                inputs = [{'x': 16777217, 'y': -16777216.0, 'vx': -16777216, 'vy': 16777216.0, 'g': 1.0, 'v': 1.0}[k] for k in fields]
            expected = reference(program, inputs, args.frames)
            source.append('{local target={' + ','.join(k + '=' + literal(v) for k, v in zip(fields, inputs)) + '}; local resolver=_cgs_create_resolver(target);')
            source.append('local expected=[' + ','.join('[' + ','.join(literal(v) for v in row) + ']' for row in expected) + '];')
            source.append(f'for(local frame=0;frame<{args.frames};frame++) {{ _cgs_wakeup_vm(program,resolver);')
            for index, field in enumerate(fields):
                source.append(f'if(target.{field}!=expected[frame][{index}]) throw "CGS differential mismatch: {names[fields]} case {case} field {field}";')
            source.append('}')
            source.append('_cgs_destroy_resolver(resolver);}')
            count += 1
        source.append('}')
    assert len(seen) == 3, 'Expected all three original startup CGS programs'
    with tempfile.TemporaryDirectory(prefix='th175-cgs-verify-') as directory:
        folder = Path(directory); script = folder / 'verify.nut'; script.write_text('\n'.join(source))
        mounts.append(f'{fnv("verify.nut")}\t{script}\n')
        table = folder / 'mount.tsv'; table.write_text(''.join(mounts))
        result = subprocess.run([str(args.binary.resolve()), str(table), 'verify.nut'], capture_output=True, text=True, timeout=30)
        if result.returncode:
            print(result.stdout); print(result.stderr)
            return result.returncode
    print(json.dumps({'programs': len(seen), 'cases': count, 'frames_per_case': args.frames,
                      'frame_executions': count * args.frames, 'result': 'all frame float32 outputs matched exactly'}))
    return 0


if __name__ == '__main__': raise SystemExit(main())
