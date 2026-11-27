#!/usr/bin/env python3
"""Per-frame digest of a trace's script-visible records.

A digest is small enough to share where the trace itself is not (a recording's
trace.bin is hundreds of MB): one line per frame with the number of script
records and a hash of their canonical form (the same records and the same
canonicalisation `rectrace.py compare` uses between two runs of the original).
It holds hashes and counts only, no record contents.

  python3 -I tools/trace_digest.py make  <trace.bin> <digest.txt>
  python3 -I tools/trace_digest.py check <trace.bin> <digest.txt>

`check` reports the first frame whose records differ. A run stopped with
TH175REC_FRAMES=N writes only the marker of frame N, so a trailing frame that
holds nothing but its marker is reported as the stop, not as a difference."""
import argparse
import collections
import hashlib
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import rectrace  # noqa: E402

HEADER_V1 = '# th175 trace digest v1: <frame> <script records> <sha256 of canonical records, 16 hex>'
HEADER = HEADER_V1.replace('digest v1:', 'digest v2:')


def frames(trace, *, resolver_lifetimes=True):
    """(frame, count, digest, natives) per frame, in order. natives counts
    native calls by name, used only to describe a differing frame."""
    current, count, h, natives = None, 0, None, collections.Counter()
    for rec in rectrace.script_stream(trace, resolver_lifetimes=resolver_lifetimes):
        f = rec.get('frame', 0)
        if f != current:
            if current is not None:
                yield current, count, h.hexdigest()[:16], natives
            current, count, h, natives = f, 0, hashlib.sha256(), collections.Counter()
        h.update(json.dumps(rec, sort_keys=True, ensure_ascii=False).encode('utf-8'))
        h.update(b'\n')
        count += 1
        if rec['t'] == 'ncall':
            natives[str(rec['native'])] += 1
    if current is not None:
        yield current, count, h.hexdigest()[:16], natives


def make(trace, out):
    total = n = 0
    with open(out, 'w', encoding='ascii', newline='\n') as f:
        f.write(HEADER + '\n')
        for frame, count, digest, _ in frames(trace):
            f.write(f'{frame} {count} {digest}\n')
            total += count
            n += 1
    print(f'{out}: {n} frames, {total} script records')
    return 0


def read(path):
    rows = {}
    lines = Path(path).read_text(encoding='ascii').splitlines()
    if not lines or lines[0] not in (HEADER_V1, HEADER):
        raise ValueError('unsupported trace digest header')
    for line in lines[1:]:
        if not line or line.startswith('#'):
            continue
        frame, count, digest = line.split()
        rows[int(frame)] = (int(count), digest)
    return rows, lines[0] == HEADER


def check(trace, digest_path):
    ref, resolver_lifetimes = read(digest_path)
    last_ref = max(ref) if ref else -1
    run = {}
    first_bad = None
    for frame, count, digest, natives in frames(trace, resolver_lifetimes=resolver_lifetimes):
        run[frame] = (count, digest)
        if first_bad is None and frame in ref and ref[frame] != (count, digest):
            first_bad = (frame, count, digest, natives)
    last_run = max(run) if run else -1
    matched = sum(1 for f in run if f in ref and run[f] == ref[f])
    records = sum(run[f][0] for f in run if f in ref and run[f] == ref[f])
    print(f'reference: frames 0-{last_ref}, {sum(c for c, _ in ref.values())} script records')
    print(f'this run:  frames 0-{last_run}, {sum(c for c, _ in run.values())} script records')
    stopped = None
    if first_bad and first_bad[0] == last_run and first_bad[1] == 1:
        stopped, first_bad = last_run, None
    missing = [f for f in ref if f not in run and (stopped is None or f < stopped)]
    extra = [f for f in run if f not in ref and run[f][0] > 1]
    if first_bad:
        frame, count, digest, natives = first_bad
        print(f'FIRST DIFFERENCE at frame {frame}: {count} records {digest}, reference {ref[frame][0]} records {ref[frame][1]}')
        print(f'{matched} frames ({records} records) identical in total; native calls in this run\'s frame {frame}:')
        for name, k in sorted(natives.items()):
            print(f'  {k:6d} {name}')
        return 1
    if missing:
        print(f'MISSING frames (this run ended early): {missing[0]}-{missing[-1]}')
        return 1
    note = f'; frame {stopped} holds only its marker (the run stopped there)' if stopped is not None else ''
    if extra:
        note += f'; frames {extra[0]}-{extra[-1]} are past the end of the reference'
    print(f'IDENTICAL: {matched} frames, {records} script records{note}')
    return 0


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest='cmd', required=True)
    m = sub.add_parser('make', help='write the digest of a trace')
    m.add_argument('trace', type=Path)
    m.add_argument('out', type=Path)
    c = sub.add_parser('check', help='compare a trace with a digest')
    c.add_argument('trace', type=Path)
    c.add_argument('digest', type=Path)
    args = ap.parse_args()
    if args.cmd == 'make':
        sys.exit(make(args.trace, args.out))
    sys.exit(check(args.trace, args.digest))


if __name__ == '__main__':
    main()
