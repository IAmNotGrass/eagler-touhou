#!/usr/bin/env python3
"""Record launcher-gate samples (notes/30): for each planned sample, run the gate agent on
the host to get a key script and starting saves, then run that script on the original under
the recorder, which writes the original replay (.rpy). Nothing is compared: the samples
stay unseen until the acceptance run. Writes work/gate/samples/<name>/ and registry.json.

  gate_record.py [--only NAME,...] [--test NAME CHAR DIFFICULTY MODE STAGE FRAMES]
"""
import argparse, hashlib, json, shutil, subprocess, sys, time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GATE = ROOT / 'work/gate'
SAVES = ROOT / 'work/play-saves'

# char, difficulty (-1 Easy, 0 Normal, 1 Hard), mode, practice stage, frames
PLAN = []
CHARS = ['reimu', 'marisa', 'kanako', 'murasa', 'yorigami_js', 'flandre', 'toutetu']
for i, c in enumerate(CHARS):
    for d in (-1, 0, 1):
        PLAN.append((f'{c}-story-{"easy normal hard".split()[d + 1]}', c, d, 'story', 1, 12000))
    if c == 'flandre':
        PLAN.append((f'{c}-story-normal-2', c, 0, 'story', 1, 12000))
    else:
        PLAN.append((f'{c}-practice', c, (i % 3) - 1, 'practice', 1 + i % 3, 9000))
    PLAN.append((f'{c}-challenge', c, ((i + 1) % 3) - 1, 'challenge', 1, 9000))


def sha256(p):
    return hashlib.sha256(Path(p).read_bytes()).hexdigest()


def record(name, char, difficulty, mode, stage, frames, seed, base='samples'):
    out = GATE / base / name
    # Keep registered samples at their original path, including older .th175r files.
    dest = out / f'{name}.rpy'
    if dest.exists() or (out / f'{name}.th175r').exists():
        return json.loads((out / 'sample.json').read_text())
    if out.exists():
        shutil.rmtree(out)
    out.mkdir(parents=True)
    agent = out / 'agent.nut'
    agent.write_text(f'gate_char <- "{char}"; gate_difficulty <- {difficulty}; gate_mode <- "{mode}"; '
                     f'gate_stage <- {stage}; gate_seed <- {seed};\n' + (ROOT / 'tools/autoplay/gate_route.nut').read_text())
    host = out / 'host'
    log = (out / 'host.log').open('w')
    r = subprocess.run([sys.executable, '-I', str(ROOT / 'tools/run_entry_probe.py'), '--mode', 'sdl', '--main',
                        '--frames', str(frames), '--timeout', '3600', '--saves-from', str(SAVES),
                        '--autoplay', str(agent), '--record', str(host)], stdout=log, stderr=subprocess.STDOUT)
    log.close()
    text = (out / 'host.log').read_text(errors='replace')
    events = [l for l in text.splitlines() if l.startswith('GATE_')]
    if r.returncode != 0 or any(l.startswith('GATE_BLOCKED') for l in events):
        raise RuntimeError(f'{name}: host run failed or blocked: {events[-3:]}')
    label = f'gate-{name}'
    log = (out / 'original.log').open('w')
    r = subprocess.run([sys.executable, '-I', str(ROOT / 'tools/run_recorder.py'), label, '--input', str(host / 'input.txt'),
                        '--saves', str(host / 'saves'), '--liquid-frame-sync', '--no-trace', '--speed', '8',
                        '--frames', str(frames), '--timeout', '3600'], stdout=log, stderr=subprocess.STDOUT)
    log.close()
    run = ROOT / 'work/oracle/runs' / label
    replay = run / 'replay.rpy'
    if r.returncode != 0 or not replay.exists():
        raise RuntimeError(f'{name}: original recording failed (see {out / "original.log"})')
    status = (run / 'status.txt').read_text(errors='replace') if (run / 'status.txt').exists() else ''
    shutil.copy2(replay, dest)
    sample = {'name': name, 'file': str(dest.relative_to(ROOT)), 'sha256': sha256(dest), 'bytes': dest.stat().st_size,
              'frames': frames, 'covers': {'character': char, 'difficulty': difficulty, 'mode': mode},
              'practice_stage': stage if mode == 'practice' else None, 'seed': seed,
              'recorded': time.strftime('%Y-%m-%d %H:%M:%S'), 'recorded_on': 'original under Proton (run_recorder.py --input)',
              'key_script_from': 'gate_route.nut on the host (run_entry_probe.py --autoplay --record)',
              'agent_events': events, 'recorder_status': status.strip().splitlines(),
              'prior_use': 'none'}
    (out / 'sample.json').write_text(json.dumps(sample, indent=1, ensure_ascii=False) + '\n')
    return sample


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--only')
    ap.add_argument('--test', nargs=6, metavar=('NAME', 'CHAR', 'DIFFICULTY', 'MODE', 'STAGE', 'FRAMES'),
                    help='a throwaway recording in work/gate/tests (pipeline checks; never registered)')
    args = ap.parse_args()
    if args.test:
        n, c, d, m, st, fr = args.test
        s = record(n, c, int(d), m, int(st), int(fr), 7, base='tests')
        print('test recorded', s['file'], s['sha256'][:16]); return
    only = set(args.only.split(',')) if args.only else None
    registry = GATE / 'registry.json'
    reg = json.loads(registry.read_text()) if registry.exists() else {'samples': []}
    done = {s['name'] for s in reg['samples']}
    for k, (name, char, difficulty, mode, stage, frames) in enumerate(PLAN):
        if only and name not in only:
            continue
        seed = 1000 + 37 * k
        t = time.time()
        try:
            s = record(name, char, difficulty, mode, stage, frames, seed)
        except RuntimeError as e:
            print('FAILED', e, flush=True)
            continue
        if name not in done:
            reg['samples'].append({kk: s[kk] for kk in ('name', 'file', 'sha256', 'bytes', 'frames', 'covers', 'recorded', 'prior_use')})
            done.add(name)
            registry.write_text(json.dumps(reg, indent=1, ensure_ascii=False) + '\n')
        print(f'recorded {name} {s["sha256"][:16]} {s["bytes"]} bytes in {time.time() - t:.0f}s', flush=True)


if __name__ == '__main__':
    main()
