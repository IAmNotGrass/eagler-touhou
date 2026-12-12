#!/usr/bin/env python3
"""Launcher-gate acceptance run (eagler-touhou docs/adaptation/reconstruction.md, notes/30).

Freezes the candidate (commit, binaries), then plays every registered sample, in
registration order, on the original and on the port through their normal entries,
and compares them frame by frame:

  logic    the original's full script trace (recorder) against the port's
           (run_entry_probe.py --play --trace), record for record (rectrace.py compare --port)
  picture  the original under the render sync, one picture per logic frame, against the
           port's pictures (--frame-hashes; tools/frame_hashes.py)

A sample passes when every record agrees and every frame the original drew is identical.
The original draws nothing during its startup (frames 1-10 before the renderer starts,
12-16 run back to back after loading); those frames are listed, not failed. A frame the
original skipped later (a render-sync timeout) fails the sample: the comparison would be
incomplete.

  gate_run.py REGISTRY.json OUT_DIR [--allow-dirty] [--stop-at-first-failure]

REGISTRY.json: {"samples": [{"name", "file", "sha256", "frames", "covers": {...}}, ...]}
OUT_DIR gets candidate.json, one <name>.json report per sample and summary.json.
"""
import argparse, hashlib, json, re, subprocess, sys, time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
STARTUP_LAST = 20     # frames the original never draws at startup lie within the first 20


def sha256(path):
    h = hashlib.sha256()
    with open(path, 'rb') as f:
        for block in iter(lambda: f.read(1 << 20), b''):
            h.update(block)
    return h.hexdigest()


def candidate(allow_dirty):
    commit = subprocess.check_output(['git', 'rev-parse', 'HEAD'], cwd=ROOT, text=True).strip()
    dirty = subprocess.check_output(['git', 'status', '--porcelain', '--untracked-files=no'], cwd=ROOT, text=True).strip()
    if dirty and not allow_dirty:
        sys.exit('the candidate must be a committed tree (or pass --allow-dirty for a trial run)')
    host = subprocess.check_output([sys.executable, '-I', str(ROOT / 'tools/run_entry_probe.py'), '--mode', 'sdl', '--build-only'],
                                   cwd=ROOT, text=True).strip().splitlines()[-1]
    subprocess.run([sys.executable, '-I', str(ROOT / 'tools/build_recorder.py')], cwd=ROOT, check=True, capture_output=True)
    rec = ROOT / 'work/recorder/build'
    return {'commit': commit, 'dirty': bool(dirty), 'frozen': time.strftime('%Y-%m-%d %H:%M:%S'),
            'host_binary': {'path': host, 'sha256': sha256(host)},
            'recorder': {n: sha256(rec / n) for n in ('th175rec.exe', 'th175rec.dll')}}


def logic_verdict(text, frames):
    m = re.search(r"streams agree for (\d+) records.*then one ends: A=\{'t': 'frame', 'frame': (\d+)\} B=None", text)
    if m and int(m.group(2)) == frames:
        return True, int(m.group(1)), None
    m = re.search(r'identical: (\d+) script records', text)
    if m:
        return True, int(m.group(1)), None
    first = next((l for l in text.splitlines() if 'divergence' in l or 'differ' in l or 'one ends' in l), text.strip()[:300])
    m = re.search(r'for (\d+) records', text)
    return False, int(m.group(1)) if m else None, first


def picture_verdict(original, port):
    def read(p):
        out = {}
        for line in Path(p).read_text().splitlines():
            f, h = line.split()
            out.setdefault(int(f), []).append(h)
        return out
    a, b = read(original), read(port)
    last = max(a) if a else 0
    same, differ, missing_port, unstable, startup, skipped = 0, [], [], [], [], []
    for f in range(1, last + 1):
        if f not in a:
            (startup if f <= STARTUP_LAST else skipped).append(f)
            continue
        if len(set(a[f])) > 1:
            unstable.append(f)
        if f not in b:
            missing_port.append(f)
        elif b[f][0] == a[f][0] and len(set(a[f])) == 1:
            same += 1
        else:
            differ.append(f)
    bad = sorted(differ + missing_port + unstable + skipped)
    return {'passed': not bad, 'frames_drawn_by_original': len(a), 'identical': same, 'different': len(differ),
            'missing_in_port': len(missing_port), 'original_unstable': len(unstable), 'original_skipped': skipped[:50],
            'startup_frames_without_picture': startup, 'first_deviation': bad[0] if bad else None,
            'first_different_frames': differ[:20]}


def run_sample(s, out):
    name, path = s['name'], ROOT / s['file']
    report = {'name': name, 'file': s['file'], 'covers': s.get('covers'), 'frames': s['frames'], 'started': time.strftime('%Y-%m-%d %H:%M:%S')}
    got = sha256(path)
    if got != s['sha256']:
        report.update(passed=False, error=f'sample hash {got} is not the registered {s["sha256"]}')
        return report
    label = f'gate-run-{name}'
    orig = ROOT / 'work/oracle/runs' / label
    r = subprocess.run([sys.executable, '-I', str(ROOT / 'tools/run_recorder.py'), label, '--play', str(path), '--no-record',
                        '--trace', '--render-sync', '--frame-hashes', '--speed', '8', '--timeout', '14400'],
                       cwd=ROOT, capture_output=True, text=True)
    log = (orig / 'recorder.log').read_text(errors='replace') if (orig / 'recorder.log').exists() else ''
    sync = re.search(r'finish: playback (\d+) of (\d+) frames, sync checked (\d+), mismatched (\d+)', log)
    report['original'] = {'exit': r.returncode, 'sync': sync.group(0) if sync else None,
                          'render_sync': re.findall(r'render sync: last.*', log)}
    host_trace = out / f'{name}.port.bin'
    host_hashes = out / f'{name}.port-hashes.txt'
    r2 = subprocess.run([sys.executable, '-I', str(ROOT / 'tools/run_entry_probe.py'), '--play', str(path), '--batch',
                         '--trace', str(host_trace), '--frame-hashes', str(host_hashes)], cwd=ROOT, capture_output=True, text=True)
    report['port'] = {'exit': r2.returncode}
    cmp = subprocess.run([sys.executable, '-I', str(ROOT / 'tools/rectrace.py'), 'compare', str(orig / 'trace.bin'), str(host_trace),
                          '--port', '--context', '4'], cwd=ROOT, capture_output=True, text=True)
    ok, records, first = logic_verdict(cmp.stdout + cmp.stderr, s['frames'])
    report['logic'] = {'passed': ok, 'records_compared': records, 'first_deviation': first}
    report['picture'] = picture_verdict(orig / 'frame-hashes.txt', host_hashes)
    report['passed'] = (r.returncode == 0 and r2.returncode == 0 and bool(sync) and sync.group(4) == '0'
                        and ok and report['picture']['passed'])
    report['finished'] = time.strftime('%Y-%m-%d %H:%M:%S')
    for p in (host_trace, orig / 'trace.bin'):
        p.unlink(missing_ok=True)
    return report


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('registry', type=Path); ap.add_argument('out', type=Path)
    ap.add_argument('--allow-dirty', action='store_true'); ap.add_argument('--stop-at-first-failure', action='store_true')
    args = ap.parse_args()
    reg = json.loads(args.registry.read_text())
    args.out.mkdir(parents=True, exist_ok=True)
    cand = candidate(args.allow_dirty)
    cand['registry'] = {'path': str(args.registry), 'sha256': sha256(args.registry)}
    (args.out / 'candidate.json').write_text(json.dumps(cand, indent=1) + '\n')
    results = []
    for s in reg['samples']:
        rep = run_sample(s, args.out)
        (args.out / f'{s["name"]}.json').write_text(json.dumps(rep, indent=1, ensure_ascii=False) + '\n')
        results.append(rep)
        pic = rep.get('picture', {})
        print(f'{s["name"]:28} {"PASS" if rep["passed"] else "FAIL"}  logic {rep.get("logic", {}).get("passed")}  '
              f'picture {pic.get("identical")}/{pic.get("frames_drawn_by_original")} first {pic.get("first_deviation")}', flush=True)
        if args.stop_at_first_failure and not rep['passed']:
            break
    items = {}
    for s in reg['samples']:
        for k, v in (s.get('covers') or {}).items():
            items.setdefault(f'{k}:{v}', []).append(s['name'])
    summary = {'candidate': cand, 'passed': all(r['passed'] for r in results) and len(results) == len(reg['samples']),
               'samples_run': len(results), 'samples_passed': sum(r['passed'] for r in results),
               'items_with_fewer_than_5_samples': {k: len(v) for k, v in items.items() if len(v) < 5},
               'first_failure': next((r['name'] for r in results if not r['passed']), None)}
    (args.out / 'summary.json').write_text(json.dumps(summary, indent=1, ensure_ascii=False) + '\n')
    print(json.dumps({k: summary[k] for k in ('passed', 'samples_run', 'samples_passed', 'first_failure', 'items_with_fewer_than_5_samples')}, ensure_ascii=False))


if __name__ == '__main__':
    main()
