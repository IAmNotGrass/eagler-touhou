#!/usr/bin/env python3
"""Convert and compare frame captures (recorder frame-NNNNNN.cap, host PNG).

  python3 -I tools/capture_image.py png <in.cap> <out.png>
  python3 -I tools/capture_image.py compare <a.cap|a.png> <b.cap|b.png> [--diff out.png]
  python3 -I tools/capture_image.py match <orig frame-N.cap> <host capture dir> [--window -8 2] [--diff out.png]

match compares an original capture with the host's frame-M.png for M = N+lo .. N+hi
and reports the closest: the recorder's frame number at Present is only
approximate (the game thread can be several frames ahead, notes/28), and the
host's rendered frame M shows trace frame M-1.

compare prints the size, the number of pixels whose RGB differ, the largest
channel difference and a histogram of differences, and can write a diff image
(differing pixels in red over a dimmed copy of A). Alpha is ignored: the
presented image is opaque.
"""
import argparse
import struct
import sys
import zlib

DXGI_RGBA = (28, 29)    # R8G8B8A8_UNORM(_SRGB)
DXGI_BGRA = (87, 91)    # B8G8R8A8_UNORM(_SRGB)
DXGI_R8 = 61            # R8_UNORM


def read_cap(path):
    data = open(path, 'rb').read()
    if data[:8] != b'THCAP001':
        sys.exit(f'{path}: not a frame capture')
    frame, width, height, fmt, row = struct.unpack_from('<5I', data, 8)
    pixels = bytearray(data[28:28 + row * height])
    if fmt == DXGI_R8:
        # Glyph atlases: coverage in red, as the host stores them.
        out = bytearray(width * height * 4)
        for y in range(height):
            out[y * width * 4:(y + 1) * width * 4:4] = pixels[y * row:y * row + width]
        out[3::4] = b'\xff' * (width * height)
        return width, height, bytes(out)
    if fmt in DXGI_BGRA:
        pixels[0::4], pixels[2::4] = pixels[2::4], pixels[0::4]
    elif fmt not in DXGI_RGBA:
        sys.exit(f'{path}: unsupported DXGI format {fmt}')
    return width, height, bytes(pixels)


def read_png(path):
    data = open(path, 'rb').read()
    if data[:8] != b'\x89PNG\r\n\x1a\n':
        sys.exit(f'{path}: not a PNG')
    pos, idat, width = 8, [], None
    while pos < len(data):
        length, kind = struct.unpack_from('>I4s', data, pos)
        body = data[pos + 8:pos + 8 + length]
        if kind == b'IHDR':
            width, height, depth, color, _, _, interlace = struct.unpack('>IIBBBBB', body)
            if depth != 8 or color not in (2, 6) or interlace:
                sys.exit(f'{path}: only 8-bit RGB/RGBA non-interlaced PNGs are supported')
            channels = 4 if color == 6 else 3
        elif kind == b'IDAT':
            idat.append(body)
        pos += 12 + length
    raw = zlib.decompress(b''.join(idat))
    stride = width * channels
    out = bytearray(width * height * 4)
    prev = bytearray(stride)
    for y in range(height):
        f = raw[y * (stride + 1)]
        line = bytearray(raw[y * (stride + 1) + 1:(y + 1) * (stride + 1)])
        for i in range(stride):
            a = line[i - channels] if i >= channels else 0
            b = prev[i]
            c = prev[i - channels] if i >= channels else 0
            if f == 1: line[i] = (line[i] + a) & 255
            elif f == 2: line[i] = (line[i] + b) & 255
            elif f == 3: line[i] = (line[i] + (a + b) // 2) & 255
            elif f == 4:
                p = a + b - c; pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                line[i] = (line[i] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
        for x in range(width):
            o = (y * width + x) * 4
            out[o:o + 3] = line[x * channels:x * channels + 3]
            out[o + 3] = line[x * channels + 3] if channels == 4 else 255
        prev = line
    return width, height, bytes(out)


def read_image(path):
    return read_cap(path) if path.endswith('.cap') else read_png(path)


def write_png(path, width, height, rgba):
    rows = b''.join(b'\0' + rgba[y * width * 4:(y + 1) * width * 4] for y in range(height))
    def chunk(kind, body):
        return struct.pack('>I', len(body)) + kind + body + struct.pack('>I', zlib.crc32(kind + body) & 0xffffffff)
    with open(path, 'wb') as f:
        f.write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', width, height, 8, 6, 0, 0, 0))
                + chunk(b'IDAT', zlib.compress(rows, 6)) + chunk(b'IEND', b''))


def compare(a, b):
    (wa, ha, pa), (wb, hb, pb) = a, b
    if (wa, ha) != (wb, hb):
        return {'size': [[wa, ha], [wb, hb]]}
    differing, largest, histogram = 0, 0, [0] * 9
    for o in range(0, len(pa), 4):
        d = max(abs(pa[o] - pb[o]), abs(pa[o + 1] - pb[o + 1]), abs(pa[o + 2] - pb[o + 2]))
        if d:
            differing += 1
            largest = max(largest, d)
            histogram[min(d.bit_length(), 8)] += 1
    return {'size': [wa, ha], 'differing': differing, 'max': largest,
            'histogram': {f'<={(1 << k) - 1 if k else 0}': n for k, n in enumerate(histogram) if n}}


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest='cmd', required=True)
    p = sub.add_parser('png'); p.add_argument('cap'); p.add_argument('png')
    c = sub.add_parser('compare'); c.add_argument('a'); c.add_argument('b'); c.add_argument('--diff')
    m = sub.add_parser('match'); m.add_argument('cap'); m.add_argument('dir')
    m.add_argument('--window', nargs=2, type=int, default=[-8, 2], metavar=('LO', 'HI')); m.add_argument('--diff')
    args = ap.parse_args()
    if args.cmd == 'match':
        import os
        a = read_image(args.cap)
        frame = struct.unpack_from('<I', open(args.cap, 'rb').read(12), 8)[0]
        results = []
        for k in range(args.window[0], args.window[1] + 1):
            path = os.path.join(args.dir, f'frame-{frame + k:06d}.png')
            if os.path.exists(path):
                r = compare(a, read_image(path))
                results.append((r.get('differing', 1 << 30), frame + k, r))
        if not results:
            sys.exit(f'no host captures for frames {frame + args.window[0]}..{frame + args.window[1]} in {args.dir}')
        results.sort(key=lambda t: t[0])
        print(f'original frame {frame}: best host frame {results[0][1]}', results[0][2])
        print('  others:', ', '.join(f'{f}:{n}' for n, f, _ in sorted(results, key=lambda t: t[1])))
        if args.diff:
            b = read_image(os.path.join(args.dir, f'frame-{results[0][1]:06d}.png'))
            write_diff(args.diff, a, b)
        return
    if args.cmd == 'png':
        write_png(args.png, *read_image(args.cap))
        return
    a, b = read_image(args.a), read_image(args.b)
    print(compare(a, b))
    if args.diff:
        write_diff(args.diff, a, b)


def write_diff(path, a, b):
    if a[:2] != b[:2]:
        return
    w, h, pa = a
    pb = b[2]
    out = bytearray(len(pa))
    for o in range(0, len(pa), 4):
        if pa[o:o + 3] != pb[o:o + 3]:
            out[o:o + 4] = b'\xff\x00\x00\xff'
        else:
            out[o], out[o + 1], out[o + 2], out[o + 3] = pa[o] // 3, pa[o + 1] // 3, pa[o + 2] // 3, 255
    write_png(path, w, h, bytes(out))


if __name__ == '__main__':
    main()
