#!/usr/bin/env python3
"""Run the original th175 under Proton with th175rec.dll injected.

The game runs from an isolated directory (work/oracle/game) whose game.exe,
data.cga, data.cgb and steam_api.dll are symlinks to the Steam install. Every
run starts from the same save.dat/system.dat fixture, so the Steam copies are
never written. Results go to work/oracle/runs/<label>/: trace.bin (only with
--trace), replay.rpy (unless --no-record), logs and status.txt.

The launcher gets the same command line a Windows player would use
(notes/25-replay-mod.md); --player runs it with no developer options at all,
so the replay lands in work/oracle/game/replays/."""
import argparse
import os
import shutil
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
STEAM = Path.home() / '.local/share/Steam'
APPID = '1440500'
GAME = STEAM / 'steamapps/common/th175'
PROTON = STEAM / 'steamapps/common/Proton - Experimental/proton'
RUNTIME = STEAM / 'steamapps/common/SteamLinuxRuntime_4/_v2-entry-point'
ORACLE = ROOT / 'work' / 'oracle'
BUILD = ROOT / 'work' / 'recorder' / 'build'
LINKED = ('game.exe', 'data.cga', 'data.cgb', 'steam_api.dll')
SAVES = ('save.dat', 'system.dat')


def winpath(p: Path) -> str:
    return 'Z:' + str(p.resolve()).replace('/', '\\')


def prepare(game_dir: Path, fixture: Path):
    game_dir.mkdir(parents=True, exist_ok=True)
    fixture.mkdir(parents=True, exist_ok=True)
    for name in SAVES:
        if not (fixture / name).exists():
            shutil.copy2(GAME / name, fixture / name)
    for name in LINKED:
        link = game_dir / name
        if not link.is_symlink():
            if link.exists():
                link.unlink()
            link.symlink_to(GAME / name)
    for name in SAVES:
        shutil.copy2(fixture / name, game_dir / name)
    for name in ('th175rec.exe', 'th175rec.dll'):
        shutil.copy2(BUILD / name, game_dir / name)
    log = game_dir / 'game.exe.log'
    if log.exists():
        log.unlink()


def running_games():
    out = subprocess.run(['pgrep', '-a', '-x', 'game.exe'], capture_output=True, text=True).stdout
    return out.splitlines()


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('label')
    ap.add_argument('--frames', type=int, default=0, help='terminate after N frames (0 = run until closed)')
    ap.add_argument('--input', type=Path, help='synthetic key script: "<frame> <key> [hold]" per line')
    ap.add_argument('--saves', type=Path, help='start from the save.dat/system.dat in this folder instead of work/oracle/fixture '
                    '(e.g. the saves/ of a host recording, run_entry_probe.py --record)')
    ap.add_argument('--timeout', type=int, default=7200, help='seconds before the run is killed')
    ap.add_argument('--play', type=Path, help='play back a .rpy or .th175r replay')
    ap.add_argument('--no-record', action='store_true', help='do not write replay.rpy')
    trace_options=ap.add_mutually_exclusive_group()
    trace_options.add_argument('--trace', dest='no_trace', action='store_false', help='also write the full script trace')
    trace_options.add_argument('--no-trace', action='store_true', help='write the small replay and logs (default)')
    ap.set_defaults(no_trace=True)
    ap.add_argument('--player', action='store_true',
                    help='launch exactly as a player would (only --batch and --play/--frames): replays go to game/replays')
    ap.add_argument('--pins', help='determinism pins for a recording, hex (default bf: everything but nodinput; input scripts add nodinput unless --pins is given)')
    ap.add_argument('--steam', action='store_true', help='keep steam_api.avs (needs a running Steam client)')
    ap.add_argument('--liquid-frame-sync', action='store_true',
                    help='wait for the liquid worker after each wake, so liquid is reproducible (notes/27); use a replay without liquid streams')
    ap.add_argument('--liquid-diagnostic-from', type=int, metavar='FRAME',
                    help='write liquid-state.bin snapshots from this frame (notes/27)')
    ap.add_argument('--vspace-log', action='store_true',
                    help='write vspace-memory.bin: bounds left in reused vspace entity memory (notes/24)')
    ap.add_argument('--vspace-watch', metavar='N,N', help='with --vspace-queries: log the quadtree level of these entities (creation numbers from 0, up to 4) around every query')
    ap.add_argument('--vspace-queries', nargs=2, type=int, metavar=('FROM', 'TO'),
                    help='with --vspace-log: also record every collision lookup in frames FROM..TO')
    ap.add_argument('--speed', type=int, default=1, help='playback: run N times as fast (1-16); the game plays the same')
    ap.add_argument('--test-pause', metavar='FRAME,MS', help='playback: pause at FRAME for MS milliseconds, as the P key does (tests)')
    ap.add_argument('--capture-draws', metavar='FRAMES',
                    help='write the render target after every draw of the pass presented after each FRAME ("a,b,c" ascending, up to 16; draw-FFFFFF-NNNN.cap); '
                         'with --speed the run drops to 1x near every requested capture')
    ap.add_argument('--dinput-log', action='store_true', help='log every DirectInput call input.avs makes to recorder.log (use with --pins bf so controllers are visible)')
    ap.add_argument('--capture', metavar='FRAMES',
                    help='write the presented back buffer of these frames ("a-b/step,c"; frame-NNNNNN.cap, tools/capture_image.py)')
    ap.add_argument('--render-sync', action='store_true',
                    help='replays and input scripts: start each logic frame only after the previous frame was drawn and presented, '
                         'so every frame has exactly its own picture (notes/28)')
    ap.add_argument('--frame-hashes', action='store_true',
                    help='with --render-sync: write frame-hashes.txt, a hash of every presented frame (tools/frame_hashes.py)')
    ap.add_argument('--thread-log', metavar='FROM,TO',
                    help='log the thread entering each avs_* export and Present in frames FROM..TO (recorder.log "tl" lines)')
    ap.add_argument('--no-container', action='store_true',
                    help='call proton directly instead of through the Steam Linux Runtime container '
                         '(the game then runs but never presents a frame on this machine)')
    ap.add_argument('--no-inject', action='store_true', help='run the unmodified game.exe (baseline; needs Steam)')
    ap.add_argument('--screenshot', type=float, action='append', default=[],
                    help='take a desktop screenshot (spectacle) N seconds after launch; repeatable')
    args = ap.parse_args()

    if running_games():
        sys.exit('another game.exe is running:\n' + '\n'.join(running_games()))
    for name in ('th175rec.exe', 'th175rec.dll'):
        if not (BUILD / name).exists():
            sys.exit(f'missing {BUILD / name}; run tools/build_recorder.py first')

    game_dir = ORACLE / 'game'
    prepare(game_dir, args.saves.resolve() if args.saves else ORACLE / 'fixture')
    run_dir = ORACLE / 'runs' / args.label
    if run_dir.exists():
        shutil.rmtree(run_dir)
    run_dir.mkdir(parents=True)

    env = {k: v for k, v in os.environ.items() if not k.startswith('TH175REC_')}
    if args.test_pause:
        env['TH175REC_TEST_PAUSE'] = args.test_pause
    if args.liquid_frame_sync:
        env['TH175REC_LIQUID_FRAME_SYNC'] = '1'
    if args.liquid_diagnostic_from is not None:
        env['TH175REC_LIQUID_FROM'] = str(args.liquid_diagnostic_from)
    if args.vspace_log:
        env['TH175REC_VSPACE_LOG'] = '1'
    if args.vspace_queries:
        env['TH175REC_VSPACE_QUERY_FROM'], env['TH175REC_VSPACE_QUERY_TO'] = map(str, args.vspace_queries)
    if args.vspace_watch:
        env['TH175REC_VSPACE_WATCH'] = args.vspace_watch
    if args.dinput_log:
        env['TH175REC_DINPUT_LOG'] = '1'
    if args.thread_log:
        env['TH175REC_THREAD_LOG'] = args.thread_log
    if args.render_sync or args.frame_hashes:
        env['TH175REC_RENDER_SYNC'] = '1'
    if args.frame_hashes:
        env['TH175REC_FRAME_HASHES'] = '1'
    if args.capture:
        env['TH175REC_CAPTURE'] = args.capture
    if args.capture_draws:
        env['TH175REC_CAPTURE_DRAWS'] = args.capture_draws
    env.update({
        'STEAM_COMPAT_CLIENT_INSTALL_PATH': str(STEAM),
        'STEAM_COMPAT_DATA_PATH': str(STEAM / 'steamapps/compatdata' / APPID),
        'SteamAppId': APPID,
        'SteamGameId': APPID,
    })
    opts = ['--batch']
    if args.frames:
        opts += ['--frames', str(args.frames)]
    if args.speed != 1:
        opts += ['--speed', str(args.speed)]
    if args.play:
        opts += ['--play', winpath(args.play)]
    if not args.player:
        opts += ['--log-dir' if args.no_trace else '--trace', winpath(run_dir)]
        if args.no_record:
            opts.append('--no-record')
        else:
            opts += ['--record', winpath(run_dir / 'replay.rpy')]
        if args.input:
            shutil.copy2(args.input, run_dir / 'input.txt')
            opts += ['--input', winpath(run_dir / 'input.txt')]
        if args.pins:
            opts += ['--pins', args.pins]
        if args.steam:
            opts.append('--steam')
    (run_dir / 'launcher-args.txt').write_text(' '.join(opts) + '\n')

    started = time.time()
    with open(run_dir / 'proton.log', 'wb') as log:
        exe = ['./game.exe'] if args.no_inject else ['./th175rec.exe'] + opts
        cmd = [str(PROTON), 'run'] + exe
        if not args.no_container:
            cmd = [str(RUNTIME), '--verb=waitforexitandrun', '--', str(PROTON), 'waitforexitandrun'] + exe
        proc = subprocess.Popen(cmd, cwd=game_dir, env=env,
                                stdout=log, stderr=subprocess.STDOUT)
        shots = sorted(args.screenshot)
        code = None
        while code is None:
            elapsed = time.time() - started
            if elapsed > args.timeout:
                proc.kill()
                code = 'timeout'
                break
            if shots and elapsed >= shots[0]:
                at = shots.pop(0)
                subprocess.run(['spectacle', '-b', '-n', '-f', '-o', str(run_dir / f'screen-{at:g}s.png')],
                               stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=30)
            try:
                code = proc.wait(timeout=0.5)
            except subprocess.TimeoutExpired:
                pass
    for line in running_games():
        pid = line.split()[0]
        subprocess.run(['kill', pid])
    if (game_dir / 'game.exe.log').exists():
        shutil.copy2(game_dir / 'game.exe.log', run_dir / 'game.exe.log')
    log_dir = game_dir / 'replays' if args.player else run_dir
    if args.player and log_dir.exists():
        for name in ('launcher.log', 'recorder.log', 'status.txt'):
            if (log_dir / name).exists():
                shutil.copy2(log_dir / name, run_dir / name)
    print(f'{args.label}: exit {code} after {time.time() - started:.1f}s -> {run_dir}')
    for name in ('launcher.log', 'recorder.log', 'status.txt'):
        p = run_dir / name
        if p.exists():
            print(f'--- {name}')
            print(p.read_text(errors='replace')[-3000:])
    for name in ('trace.bin', 'replay.rpy'):
        f = run_dir / name
        if f.exists():
            print(f'{name} {f.stat().st_size} bytes')


if __name__ == '__main__':
    main()
