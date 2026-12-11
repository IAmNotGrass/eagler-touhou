#!/usr/bin/env python3
"""Run the original th175 natively on Windows through th175rec.exe.

Windows counterpart of tools/run_recorder.py (which goes through Proton on
Linux) and passes the launcher the same command line (notes/25). The game runs
from an isolated folder, work/oracle/game-win: game.exe and steam_api.dll are
copied from the Steam install, data.cga and data.cgb are NTFS hard links
(copies when the repo is on another volume), and save.dat/system.dat come from
the fixture folder (required when recording; a playback reads and writes the
save embedded in the replay, under game-win/replays/playback). The Steam folder is
only read. Results go to work/oracle/runs/<label>/.

  python -I tools/run_recorder_windows.py win-a --play share/human-3/human-3.th175r
"""
import argparse
import hashlib
import os
import shutil
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_GAME = Path(r'C:\Program Files (x86)\Steam\steamapps\common\th175')
ORACLE = ROOT / 'work' / 'oracle'
BUILD = ROOT / 'work' / 'recorder' / 'build'
COPIED = ('game.exe', 'steam_api.dll')
LINKED = ('data.cga', 'data.cgb')
SAVES = ('save.dat', 'system.dat')


def sha256(path):
    h = hashlib.sha256()
    with open(path, 'rb') as f:
        for block in iter(lambda: f.read(1 << 20), b''):
            h.update(block)
    return h.hexdigest()


def running_games():
    out = subprocess.run(['tasklist', '/FI', 'IMAGENAME eq game.exe', '/FO', 'CSV', '/NH'],
                         capture_output=True, text=True).stdout
    return [line for line in out.splitlines() if line.lower().startswith('"game.exe"')]


def prepare(game, game_dir, fixture, build):
    if game_dir.resolve() == game.resolve():
        sys.exit('the run folder must not be the Steam folder')
    game_dir.mkdir(parents=True, exist_ok=True)
    for name in COPIED:
        src, dst = game / name, game_dir / name
        if not (dst.exists() and dst.stat().st_size == src.stat().st_size and sha256(dst) == sha256(src)):
            shutil.copy2(src, dst)
    for name in LINKED:
        src, dst = game / name, game_dir / name
        if dst.exists() and os.path.samefile(src, dst):
            continue
        if dst.exists():
            dst.unlink()
        try:
            os.link(src, dst)   # the game and the launcher only read the archives
        except OSError:
            shutil.copy2(src, dst)
    for name in SAVES:
        if fixture is not None:
            shutil.copy2(fixture / name, game_dir / name)
        elif (game_dir / name).exists():
            (game_dir / name).unlink()
    for name in ('th175rec.exe', 'th175rec.dll'):
        shutil.copy2(build / name, game_dir / name)
    log = game_dir / 'game.exe.log'
    if log.exists():
        log.unlink()


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('label')
    ap.add_argument('--game', type=Path, default=Path(os.environ.get('TH175_GAME', DEFAULT_GAME)),
                    help='Steam install of th175 (default: %(default)s, or TH175_GAME)')
    ap.add_argument('--work-dir', type=Path, default=ORACLE, help='isolated game, fixture and run directory')
    ap.add_argument('--build-dir', type=Path, default=BUILD, help='folder with the built recorder')
    ap.add_argument('--fixture', type=Path,
                    help='folder with the save.dat and system.dat a recording starts from (optional with --play)')
    ap.add_argument('--play', type=Path, help='play back a .rpy or .th175r replay')
    ap.add_argument('--frames', type=int, default=0,
                    help='stop when frame N starts (0 = the replay length, or until the window is closed)')
    ap.add_argument('--input', type=Path, help='synthetic key script (tools/rectrace.py input)')
    ap.add_argument('--no-record', action='store_true', help='do not write replay.th175r')
    trace_options = ap.add_mutually_exclusive_group()
    trace_options.add_argument('--trace', action='store_true', help='also write the full trace.bin')
    trace_options.add_argument('--no-trace', dest='trace', action='store_false', help='write only the replay and logs')
    ap.set_defaults(trace=True)
    ap.add_argument('--pins', help='determinism pins for a recording, hex (default bf: everything but nodinput; input scripts add nodinput unless --pins is given)')
    ap.add_argument('--steam', action='store_true', help='keep steam_api.avs (needs a running Steam client)')
    ap.add_argument('--liquid-diagnostic-from', type=int, metavar='FRAME', help='sample the original liquid state from this frame')
    ap.add_argument('--liquid-frame-sync', action='store_true', help='wait for one original liquid worker batch after each wake (recording or playback; notes/27)')
    ap.add_argument('--vspace-log', action='store_true', help='write vspace-memory.bin: bounds left in reused vspace entity memory (notes/24)')
    ap.add_argument('--vspace-queries', nargs=2, type=int, metavar=('FROM', 'TO'), help='with --vspace-log: also record every collision lookup in frames FROM..TO')
    ap.add_argument('--capture', metavar='FRAMES',
                    help='write the presented back buffer of these frames ("a-b/step,c"; frame-NNNNNN.cap, tools/capture_image.py)')
    ap.add_argument('--timeout', type=int, default=7200, help='seconds before the run is killed')
    args = ap.parse_args()

    if os.name != 'nt':
        sys.exit('this runner is for Windows; on Linux use tools/run_recorder.py')
    if not args.label or Path(args.label).name != args.label or args.label in ('.', '..'):
        ap.error('label must be a single directory name')
    if args.liquid_diagnostic_from is not None and not 0 < args.liquid_diagnostic_from <= 0xffffffff:
        ap.error('--liquid-diagnostic-from requires a positive frame number')
    games = running_games()
    if games:
        sys.exit('another game.exe is running:\n' + '\n'.join(games))
    for name in ('th175rec.exe', 'th175rec.dll'):
        if not (args.build_dir / name).exists():
            sys.exit(f'missing {args.build_dir / name}; run tools/build_recorder.py first')
    for name in COPIED + LINKED:
        if not (args.game / name).exists():
            sys.exit(f'missing {args.game / name}; pass --game <th175 folder>')
    fixture_dir = args.fixture or args.work_dir / 'fixture'
    fixture = fixture_dir if all((fixture_dir / name).exists() for name in SAVES) else None
    if fixture is None and not args.play:
        sys.exit(f'missing {fixture_dir}/save.dat or system.dat: a recording starts from a save fixture')

    game_dir = args.work_dir.resolve() / 'game-win'
    run_dir = args.work_dir.resolve() / 'runs' / args.label
    if run_dir.exists():
        sys.exit(f'{run_dir} already exists; choose a new run label')
    prepare(args.game, game_dir, fixture, args.build_dir)
    run_dir.mkdir(parents=True)

    opts = ['--batch']
    if args.frames:
        opts += ['--frames', str(args.frames)]
    if args.play:
        opts += ['--play', str(args.play.resolve())]
    opts += ['--trace' if args.trace else '--log-dir', str(run_dir.resolve())]
    if args.no_record:
        opts.append('--no-record')
    else:
        opts += ['--record', str((run_dir / 'replay.th175r').resolve())]
    if args.input:
        shutil.copy2(args.input, run_dir / 'input.txt')
        opts += ['--input', str((run_dir / 'input.txt').resolve())]
    if args.pins:
        opts += ['--pins', args.pins]
    if args.steam:
        opts.append('--steam')
    (run_dir / 'launcher-args.txt').write_text(subprocess.list2cmdline(opts) + '\n', encoding='utf-8')

    env = {k: v for k, v in os.environ.items() if not k.upper().startswith('TH175REC_')}
    if args.liquid_diagnostic_from is not None:
        env['TH175REC_LIQUID_FROM'] = str(args.liquid_diagnostic_from)
    if args.liquid_frame_sync:
        env['TH175REC_LIQUID_FRAME_SYNC'] = '1'
    if args.vspace_log:
        env['TH175REC_VSPACE_LOG'] = '1'
    if args.vspace_queries:
        env['TH175REC_VSPACE_QUERY_FROM'], env['TH175REC_VSPACE_QUERY_TO'] = map(str, args.vspace_queries)
    if args.capture:
        env['TH175REC_CAPTURE'] = args.capture
    started = time.time()
    with open(run_dir / 'launcher-stdout.log', 'wb') as log:
        proc = subprocess.Popen([str(game_dir / 'th175rec.exe')] + opts, cwd=game_dir, env=env,
                                stdout=log, stderr=subprocess.STDOUT)
        try:
            code = proc.wait(timeout=args.timeout)
        except subprocess.TimeoutExpired:
            if proc.poll() is None:
                subprocess.run(['taskkill', '/PID', str(proc.pid), '/T', '/F'], stdout=log, stderr=log)
                proc.kill()
                proc.wait()
            code = 124
    if (game_dir / 'game.exe.log').exists():
        shutil.copy2(game_dir / 'game.exe.log', run_dir / 'game.exe.log')
    print(f'{args.label}: exit {code} after {time.time() - started:.1f}s -> {run_dir}')
    for name in ('launcher-stdout.log', 'launcher.log', 'recorder.log', 'status.txt'):
        p = run_dir / name
        if p.exists():
            print(f'--- {name}')
            print(p.read_text(errors='replace')[-3000:])
    for name in ('trace.bin', 'replay.th175r', 'liquid-state.bin', 'vspace-memory.bin'):
        f = run_dir / name
        if f.exists():
            print(f'{name} {f.stat().st_size} bytes')
    return code if 0 <= code <= 255 else 1


if __name__ == '__main__':
    sys.exit(main())
