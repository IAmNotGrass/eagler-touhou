#!/usr/bin/env python3
"""Verify SHA-256 and structural integrity of locally extracted th175 assets."""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
import struct
import sys
import zlib

sys.path.insert(0, str(Path(__file__).resolve().parent))
from sqbc import Closure


def check(data, kind):
    if kind == 'nut':
        Closure(data)
    elif kind == 'png':
        pos, last, compressed = 8, None, bytearray()
        while pos < len(data):
            size = struct.unpack_from('>I', data, pos)[0]
            tag = data[pos + 4:pos + 8]
            payload = data[pos + 8:pos + 8 + size]
            crc = struct.unpack_from('>I', data, pos + 8 + size)[0]
            if zlib.crc32(tag + payload) != crc:
                raise ValueError(f'{tag!r} CRC mismatch')
            if tag == b'IDAT':
                compressed.extend(payload)
            pos, last = pos + size + 12, tag
        if pos != len(data) or last != b'IEND':
            raise ValueError('PNG missing IEND or has trailing bytes')
        if compressed:
            zlib.decompress(compressed)
    elif kind == 'gif' and not data.endswith(b';'):
        raise ValueError('GIF missing trailer')
    elif kind == 'wav' and struct.unpack_from('<I', data, 4)[0] + 8 != len(data):
        raise ValueError('RIFF size mismatch')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('directory', type=Path)
    parser.add_argument('--closure-list', type=Path, help='write paths for check_closures stdin')
    parser.add_argument('--gif-list', type=Path, help='write GIF paths for test_gif_decode')
    args = parser.parse_args()
    root = args.directory.resolve()
    manifest = json.loads((root / 'manifest.json').read_text())
    counts, errors, closures, gifs = Counter(), [], [], []
    for name in manifest['archives']:
        package = json.loads((root / name / 'manifest.json').read_text())
        for row in package['entries']:
            path = (root / name / row['file']).resolve()
            try:
                path.relative_to(root)
                data = path.read_bytes()
                if len(data) != row['size'] or hashlib.sha256(data).hexdigest() != row['sha256']:
                    raise ValueError('size/SHA-256 mismatch')
                check(data, row['type'])
                counts[row['type']] += 1
                if row['type'] == 'gif':
                    gifs.append(str(path))
                if row['type'] == 'nut':
                    closures.append(str(path))
            except (OSError, ValueError, struct.error, zlib.error) as e:
                errors.append([name, row['hash'], str(e)])
    if args.closure_list:
        args.closure_list.write_text('\n'.join(closures) + '\n')
    if args.gif_list:
        args.gif_list.write_text('\n'.join(gifs) + '\n')
    print(json.dumps({'verified': dict(counts), 'errors': errors}, indent=2))
    return bool(errors)


if __name__ == '__main__':
    sys.exit(main())
