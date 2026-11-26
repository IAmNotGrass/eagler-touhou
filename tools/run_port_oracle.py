#!/usr/bin/env python3
"""Replay an original-game recording through the Linux host and compare.

Takes a run recorded by tools/run_recorder.py (work/oracle/runs/<name>/) and
its replay script (work/oracle/inputs/<name>.txt, from `rectrace.py input`),
runs the SDL host with --replay/--trace from the same save fixture, and
reports the first script-visible difference (`rectrace.py compare --port`).
Port traces go to work/port/<name>/."""
import argparse
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('name', help='recording name under work/oracle/runs')
    ap.add_argument('--frames', type=int, help='frames to run (default: all frames of the recording)')
    ap.add_argument('--timeout', type=int, default=900)
    ap.add_argument('--context', type=int, default=8)
    ap.add_argument('--ulps', type=int, default=0, help='float tolerance in ulps (0 since the math natives round double CRT results like the original)')
    args = ap.parse_args()

    original = ROOT / 'work/oracle/runs' / args.name / 'trace.bin'
    replay = ROOT / 'work/oracle/inputs' / f'{args.name}.txt'
    if not original.exists() or not replay.exists():
        sys.exit(f'need {original} and {replay} (tools/rectrace.py input)')
    frames = args.frames
    if frames is None:
        sys.path.insert(0, str(ROOT / 'tools'))
        import rectrace
        # Frame markers count from 0, so the recording's last frame N needs N+1 host frames.
        frames = max((r['frame'] for r in rectrace.records(original) if r['t'] == 'frame'), default=-1) + 1
    out = ROOT / 'work/port' / args.name
    out.mkdir(parents=True, exist_ok=True)
    log = ROOT / 'work/port' / f'{args.name}.log'
    with open(log, 'w') as fh:
        code = subprocess.run([sys.executable, '-I', str(ROOT / 'tools/run_entry_probe.py'), '--mode', 'sdl', '--main',
                               '--frames', str(frames), '--replay', str(replay), '--trace', str(out / 'trace.bin'),
                               '--saves-from', str(ROOT / 'work/oracle/fixture'), '--timeout', str(args.timeout)],
                              stdout=fh, stderr=subprocess.STDOUT).returncode
    tail = [line for line in log.read_text(errors='replace').splitlines() if line.startswith(('STOP', 'FRAME_PUMP'))]
    print(f'host exit {code}; ' + ' | '.join(tail[-2:]), flush=True)
    return subprocess.run([sys.executable, '-I', str(ROOT / 'tools/rectrace.py'), 'compare', str(original),
                           str(out / 'trace.bin'), '--port', '--context', str(args.context), '--ulps', str(args.ulps)]).returncode


if __name__ == '__main__':
    sys.exit(main())
