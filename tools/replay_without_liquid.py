#!/usr/bin/env python3
"""Copy a .th175r/.rpy replay without its recorded liquid results.

A replay normally feeds the liquid queries' recorded results back, because the
original's liquid worker is not reproducible between runs. With the recorder's
--liquid-frame-sync the original computes them itself, and the replay must not
override them (notes/27). Everything else (input, saves, other streams, entity
bounds, sync hashes) is kept; the sync hashes then describe the old schedule.

  python3 -I tools/replay_without_liquid.py <in.th175r> <out.th175r>"""
import argparse
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import rectrace  # noqa: E402


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('replay', type=Path)
    ap.add_argument('out', type=Path)
    args = ap.parse_args()
    r = rectrace.read_replay(args.replay)
    dropped = {k: len(v) for k, v in r['streams'].items() if k.startswith('_liquid_')}
    streams = {k: v for k, v in r['streams'].items() if not k.startswith('_liquid_')}
    data = rectrace.encode_replay(r['info'], r['game'], r['saves'], r['keys'], r['pads'], streams, r['sync'],
                                  r.get('raw_keys'), r.get('vbnd'))
    args.out.write_bytes(data)
    print(f'{args.out}: {len(data)} bytes, dropped {dropped}')


if __name__ == '__main__':
    main()
