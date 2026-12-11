#!/usr/bin/env python3
"""Extract local th175 AVS packages; keeps each package separate.

Usage: python3 -I tools/extract.py data.cga data.cgb --out work/extract
Optional --names textfile adds known paths, one per line. Unnamed assets are
retained by hash. No proprietary payload is part of this tool.
"""
import argparse
from collections import Counter, defaultdict
import codecs
import ctypes
import hashlib
import json
import posixpath
from pathlib import Path, PurePosixPath
import re
import struct
import subprocess
import sys
import tempfile

sys.path.insert(0, str(Path(__file__).resolve().parent))
from sqbc import Closure

MOD = 2147483647


def xor_python(data, seed, position=0):
    out = bytearray(data)
    for i in range(0, len(out), 4):
        state = (seed + position // 4 + i // 4) & 0xffffffff
        if state >= 0x80000000:
            state -= 0x100000000
        key = 0
        for _ in range(4):
            quotient = abs(state) // 44488 * (-1 if state < 0 else 1)
            state = (state - quotient * 44488) * 48271 - quotient * 3399
            if state <= 0:
                state += MOD
            key = (key << 8) | (state & 255)
        for j in range(min(4, len(out) - i)):
            out[i + j] ^= (key >> (8 * j)) & 255
    return bytes(out)


def native_xor(cache):
    source = Path(__file__).with_name('cga_xor.c')
    lib = Path(cache) / 'cga_xor.so'
    subprocess.run(['cc', '-O3', '-shared', '-fPIC', str(source), '-o', str(lib)],
                   check=True, capture_output=True)
    dll = ctypes.CDLL(str(lib))
    func = dll.cga_xor
    func.argtypes = [ctypes.c_void_p, ctypes.c_size_t, ctypes.c_uint32, ctypes.c_uint32]
    func.restype = None

    def transform(data, seed, position=0):
        buf = ctypes.create_string_buffer(data, len(data) + 1)
        func(buf, len(data), seed, position)
        return buf.raw[:len(data)]
    return transform


def path_hash(path, mode=0):
    data = path.encode('utf-8', errors='surrogateescape')
    if mode != 0:
        raise ValueError('only the observed FNV-1a hash mode is supported')
    h = 0x811c9dc5
    for b in data:
        h = ((h ^ b) * 0x1000193) & 0xffffffff
    return h


def safe_name(name):
    name = name.replace('\\', '/')
    parts = name.split('/')
    if (not name or name.startswith('/') or any(p in ('', '.', '..') for p in parts)
            or any(ord(c) < 32 or 0xd800 <= ord(c) <= 0xdfff for c in name)
            or ':' in name or len(name.encode('utf-8')) > 1000):
        return None
    return str(PurePosixPath(name))


def read_index(file, xor):
    file.seek(0, 2)
    size = file.tell()
    if size < 32:
        raise ValueError('package is too small')
    file.seek(-32, 2)
    fields = struct.unpack('<8I', xor(file.read(32), (size - 32) ^ 32))
    _, _, timestamp, _, mode, record_size, count, footer_size = fields
    if mode != 0 or record_size != 24 or footer_size != 32:
        raise ValueError(f'unsupported/corrupt footer: {fields}')
    length = count * record_size
    offset = size - 32 - length
    if offset < 0:
        raise ValueError('index is outside package')
    file.seek(offset)
    table = xor(file.read(length), offset ^ length)
    entries = list(struct.iter_unpack('<QQQ', table))
    seen = set()
    for h, start, length in entries:
        if h > 0xffffffff or h in seen or start + length > offset:
            raise ValueError(f'invalid index entry {h:016x}')
        seen.add(h)
    return {'size': size, 'timestamp': timestamp, 'hash_mode': mode,
            'index_offset': offset, 'count': count}, entries


def classify(data):
    for magic, kind in ((b'\xfa\xfaRIQS', 'nut'), (b'\x89PNG\r\n\x1a\n', 'png'),
                        (b'GIF8', 'gif'), (b'OggS', 'ogg'), (b'DXBC', 'dxbc'),
                        (b'DDS ', 'dds'), (b'OTTO', 'otf'), (b'\x00\x01\x00\x00', 'ttf')):
        if data.startswith(magic):
            return kind
    if data.startswith(b'RIFF') and data[8:12] == b'WAVE':
        return 'wav'
    if not data:
        return 'empty'
    sample = data[:4096]
    try:
        s = codecs.getincrementaldecoder('utf-8-sig')().decode(sample, final=len(data) <= len(sample))
        if all(c.isprintable() or c.isspace() for c in s):
            return 'txt'
    except UnicodeDecodeError:
        pass
    return 'bin'


def extract(args, xor):
    out = args.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    names = defaultdict(set)
    stats = Counter()
    all_rows = []
    packages = []
    bytecode_errors = []

    def candidate(s):
        name = safe_name(s)
        if name and name.startswith(('data/', 'lib/')) and '.' in name.rsplit('/', 1)[-1]:
            names[path_hash(name)].add(name)

    for s in ('lib/script/boot.nut', 'data/script/main.nut', '.block_filter'):
        name = safe_name(s)
        names[path_hash(name)].add(name)
    if args.names:
        for s in args.names.read_text().splitlines():
            name = safe_name(s.strip())
            if name:
                names[path_hash(name)].add(name)
    # Always create a fresh extraction so stale output cannot masquerade as success.
    for archive in args.archives:
        package_out = out / archive.name
        if package_out.exists():
            raise ValueError(f'output exists: {package_out}; choose a fresh --out')
    if len({a.name for a in args.archives}) != len(args.archives):
        raise ValueError('input archive basenames must be unique')
    for archive in args.archives:
        package_out = out / archive.name
        package_out.mkdir()
        rows = []
        with archive.open('rb') as f:
            metadata, entries = read_index(f, xor)
            for h, offset, size in entries:
                f.seek(offset)
                raw = f.read(size)
                if len(raw) != size:
                    raise ValueError(f'short read at {offset}')
                data = xor(raw, offset ^ size)
                kind = classify(data)
                row = {'hash': f'{h:08x}', 'offset': offset, 'size': size,
                       'type': kind, 'sha256': hashlib.sha256(data).hexdigest(),
                       'file': f'__unknown/{h:08x}.{kind}', 'package': archive.name}
                if kind == 'nut':
                    try:
                        closure = Closure(data)
                        row['source'] = closure.source
                        row['functions'] = closure.functions
                        row['instructions'] = closure.instructions
                        row['bytecode_valid'] = True
                        source = safe_name(closure.source or '')
                        for s in closure.strings:
                            candidate(s)
                            if source:
                                relative = posixpath.normpath(posixpath.join(
                                    posixpath.dirname(source), s.replace('\\', '/')))
                                candidate(relative)
                        if source and path_hash(source) != h:
                            row['source_hash_mismatch'] = True
                    except ValueError as e:
                        row['bytecode_valid'] = False
                        row['error'] = str(e)
                        bytecode_errors.append([archive.name, row['hash'], str(e)])
                elif kind == 'txt':
                    text = data.decode('utf-8-sig', errors='replace')
                    for s in re.findall(r'(?:data|lib)[/\\][^\s"\x00<>|\[\]{};,()=]+', text):
                        candidate(s)
                dest = package_out / row['file']
                dest.parent.mkdir(parents=True, exist_ok=True)
                dest.write_bytes(data)
                rows.append(row)
                stats[kind] += 1
        metadata['archive'] = str(archive.resolve())
        packages.append({'name': archive.name, 'metadata': metadata, 'entries': rows})
        all_rows.extend(rows)
        print(f'{archive.name}: {len(rows)} entries extracted', flush=True)

    # Only assign a path when a single candidate matches the stored filename hash.
    for row in all_rows:
        matches = sorted(names[int(row['hash'], 16)])
        if len(matches) == 1:
            name = matches[0]
            old = out / row['package'] / row['file']
            dest = out / row['package'] / name
            if dest.exists():
                raise ValueError(f'path collision: {dest}')
            dest.parent.mkdir(parents=True, exist_ok=True)
            old.rename(dest)
            row['file'] = name
            row['name'] = name
        elif len(matches) > 1:
            row['name_candidates'] = matches
    for package in packages:
        (out / package['name'] / 'manifest.json').write_text(
            json.dumps(package, ensure_ascii=True, indent=2) + '\n')
    # Later packages override earlier hashes. Keep their original files separately.
    effective = {r['hash']: r for r in all_rows}
    summary = {'archives': [p['name'] for p in packages], 'entries': len(all_rows),
               'unique_hashes': len(effective), 'named_entries': sum('name' in r for r in all_rows),
               'types': dict(stats), 'bytecode_errors': bytecode_errors,
               'effective': effective}
    (out / 'manifest.json').write_text(json.dumps(summary, ensure_ascii=True, indent=2) + '\n')
    print(json.dumps({k: v for k, v in summary.items() if k != 'effective'}, indent=2))
    if bytecode_errors:
        raise ValueError('some bytecode files failed structural validation; see manifest')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('archives', type=Path, nargs='+')
    parser.add_argument('--out', type=Path, required=True)
    parser.add_argument('--names', type=Path)
    parser.add_argument('--python', action='store_true', help='skip optional native accelerator')
    args = parser.parse_args()
    try:
        with tempfile.TemporaryDirectory(prefix='th175-xor-') as cache:
            xor = xor_python
            if not args.python:
                try:
                    xor = native_xor(cache)
                except (OSError, subprocess.CalledProcessError) as e:
                    print(f'Native acceleration unavailable ({e}); using Python', file=sys.stderr)
            extract(args, xor)
    except (OSError, ValueError) as e:
        parser.exit(1, f'error: {e}\n')


if __name__ == '__main__':
    main()
