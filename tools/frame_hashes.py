#!/usr/bin/env python3
"""Compare per-frame picture hashes of the original and the port (notes/28).

Both sides write "<frame> <hash>" lines: the recorder with --render-sync
--frame-hashes (frame-hashes.txt in the run folder), the host with
--frame-hashes FILE. The frame is the logic frame whose drawing commands the
picture shows; the hash covers the RGB of every pixel (tools/recorder/
frame_capture.h). Every frame from the first to the last of the expected side
must be present once in both and hash the same.

  frame_hashes.py compare ORIGINAL PORT [--from N] [--to N] [--list]
"""
import argparse
import sys
from pathlib import Path


def read(path):
    """frame -> list of hashes in file order (the original may present a frame twice)."""
    frames = {}
    for n, line in enumerate(Path(path).read_text().splitlines(), 1):
        parts = line.split()
        if len(parts) != 2:
            raise ValueError(f'{path}:{n}: expected "<frame> <hash>"')
        frames.setdefault(int(parts[0]), []).append(parts[1])
    return frames


def runs(frames):
    """Sorted frame numbers as "a-b" ranges."""
    out, start, prev = [], None, None
    for f in frames:
        if start is None:
            start = prev = f
        elif f == prev + 1:
            prev = f
        else:
            out.append(f'{start}-{prev}' if prev > start else str(start))
            start = prev = f
    if start is not None:
        out.append(f'{start}-{prev}' if prev > start else str(start))
    return out


def compare(a_path, b_path, lo, hi, listing):
    a, b = read(a_path), read(b_path)
    if not a:
        print(f'{a_path}: no frames')
        return 2
    first = lo if lo is not None else min(a)
    last = hi if hi is not None else max(a)
    same, differ, missing_a, missing_b, unstable_a, repeated_b = [], [], [], [], [], []
    for f in range(first, last + 1):
        ha, hb = a.get(f), b.get(f)
        if ha and len(set(ha)) > 1:
            unstable_a.append(f)
        if hb and len(hb) > 1:
            repeated_b.append(f)
        if not ha:
            missing_a.append(f)
        elif not hb:
            missing_b.append(f)
        elif ha[0] == hb[0] and len(set(ha)) == 1:
            same.append(f)
        else:
            differ.append(f)
    total = last - first + 1
    print(f'frames {first}-{last}: {total}  identical {len(same)}  different {len(differ)}  '
          f'missing in original {len(missing_a)}  missing in port {len(missing_b)}')
    if unstable_a:
        print(f'original presented {len(unstable_a)} frames twice with different pictures: {" ".join(runs(unstable_a)[:20])}')
    if repeated_b:
        print(f'port has {len(repeated_b)} frames more than once: {" ".join(runs(repeated_b)[:20])}')
    bad = sorted(differ + missing_a + missing_b)
    if bad:
        f = bad[0]
        what = 'missing in the original' if f in missing_a else 'missing in the port' if f in missing_b else 'different'
        print(f'first difference: frame {f} ({what})')
        ranges = runs(differ)
        print(f'different: {len(ranges)} runs' + (': ' + ' '.join(ranges if listing else ranges[:40]) if ranges else ''))
        if missing_a:
            print('missing in original: ' + ' '.join(runs(missing_a)[:40]))
        if missing_b:
            print('missing in port: ' + ' '.join(runs(missing_b)[:40]))
        return 1
    print('every frame identical')
    return 0


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest='cmd', required=True)
    c = sub.add_parser('compare')
    c.add_argument('original'); c.add_argument('port')
    c.add_argument('--from', dest='lo', type=int); c.add_argument('--to', dest='hi', type=int)
    c.add_argument('--list', action='store_true', help='list every run of different frames')
    args = ap.parse_args()
    sys.exit(compare(args.original, args.port, args.lo, args.hi, args.list))


if __name__ == '__main__':
    main()
