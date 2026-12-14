#!/usr/bin/env python3
"""Build/run the diagnostic Linux Squirrel host against local extracted assets.

Default mode stops at unsupported rendering. --mode metadata permits explicit
metadata-only initialization. SDL mode runs the original title scripts with real
textures, shaders, text, audio and a deferred Canvas queue. --title opens that
prototype until the window is closed. Gameplay remains in progress; the browser build is handled by build_web_probe.py.
"""
import argparse
import time
import atexit
import shutil
import tempfile
import hashlib
import json
from pathlib import Path
import re
import subprocess
import os
import sys


def squirrel_as_original(vendor):
    """Make the local Squirrel 3.1 tree behave as the game's lang_squirrel3.1.avs
    where the two differ (notes/22 round 13). The vendor tree is not in the
    repository, so the change is applied here, before every build:
    - a new table starts at 32 nodes, not MINPOWER2 (4): the original's SQTable
      constructor (0x5dddc40 in a 05db0000 image) loads 0x20 before doubling to
      the requested size. Rehash still clamps to 4 and shrinks while above 4, as
      stock. Table layout, and so the order a foreach visits keys, depends on it
      (each rehash reinserts and reorders the chains)."""
    unit = vendor / 'squirrel' / 'sqtable.cpp'
    text = unit.read_text()
    mine = 'SQInteger pow2size=32;  /* th175: lang_squirrel3.1.avs SQTable starts at 32 nodes */'
    patched = re.sub(r'SQInteger pow2size=MINPOWER2;', mine, text, count=1)
    if patched != text:
        unit.write_text(patched)
    if mine not in patched:
        raise ValueError(f'{unit}: SQTable constructor not as expected')


def build(vendor, work, source, sdl_root=None, giflib=None, freetype=None):
    import fcntl
    squirrel_as_original(vendor)
    includes = vendor / 'include'
    units = sorted((vendor / 'squirrel').glob('*.cpp')) + [source.with_name('probe_squtil.cpp')]
    units += [vendor / 'sqstdlib' / f'{name}.cpp' for name in ('sqstdaux','sqstdmath','sqstdstring','sqstdrex')]
    if not units or not (includes / 'squirrel.h').is_file() or any(not p.is_file() for p in units):
        raise ValueError('Squirrel v3.1 source tree is incomplete; see notes/03-native-api-and-entry.md')
    files = [Path(__file__),source] + sorted(source.parent.glob('probe_*.hpp')) + units + sorted(vendor.rglob('*.h'))
    # SSE2 float math, as the original (MSVC/clang-cl x86) and wasm: x87 extended precision rounds differently.
    flags = ['-std=c++17','-m32','-msse2','-mfpmath=sse','-ffp-contract=off','-D_FILE_OFFSET_BITS=64','-O2','-fno-strict-aliasing','-DSQ_EXCLUDE_DEFAULT_MEMFUNCTIONS']
    link=[];gif_units=[]
    if sdl_root is not None:
        library=sdl_root/'usr/lib32'
        if not (library/'libSDL3.so').is_file():raise ValueError(f'project-local SDL3 library missing: {library}')
        # FreeType 2.10.4 from source, as the original font_ft links (tools/prepare_freetype.py).
        if freetype is None:freetype=Path(__file__).resolve().parent.parent/'work/vendor/freetype-2.10.4'
        if not (freetype/'include/ft2build.h').is_file():raise ValueError('FreeType sources missing; run tools/prepare_freetype.py')
        flags += ['-DTH175_SDL','-I',str(freetype/'include')]
        link = ['-L',str(library),'-Wl,-rpath,'+str(library),'-lSDL3']
        files += [source.with_name('probe_sdl.hpp'),source.with_name('probe_gl.hpp'),source.with_name('probe_gif.hpp'),source.with_name('probe_text.hpp'),source.with_name('probe_ripple.hpp'),source.with_name('probe_canvas.hpp'),source.with_name('probe_canvas_math.hpp'),source.with_name('probe_tilemap.hpp'),source.with_name('probe_tilemap_bindings.hpp'),source.with_name('probe_audio.hpp'),library/'libSDL3.so']
        gif_units=[giflib/name for name in ('dgif_lib.c','gifalloc.c','gif_err.c','openbsd-reallocarray.c')]
        if any(not p.is_file() for p in gif_units):raise ValueError('GIFLIB sources missing; run tools/prepare_giflib.py')
        files += gif_units + sorted(giflib.glob('*.h'))
        flags += ['-I',str(giflib)]
    suffix='-sdl' if sdl_root is not None else ''
    binary, stamp = work / ('entry_probe'+suffix), work / ('build'+suffix+'.json')
    # Runs started together must not build the same binary at once.
    work.mkdir(parents=True, exist_ok=True)
    with open(work / ('build'+suffix+'.lock'), 'w') as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        if sdl_root is not None:
            sys.path.insert(0, str(Path(__file__).resolve().parent))
            from prepare_freetype import objects as freetype_objects
            ft_objects = freetype_objects(freetype, work/'freetype-sdl', ['gcc','-m32','-O2'])
            files += ft_objects; link = [*map(str,ft_objects), *link]
        digest = hashlib.sha256(json.dumps(flags).encode())
        for file in files:
            digest.update(file.read_bytes())
        fingerprint = digest.hexdigest()
        if binary.is_file() and stamp.is_file() and json.loads(stamp.read_text()).get('fingerprint') == fingerprint:
            return binary
        return compile_binary(binary, stamp, fingerprint, suffix, work, sdl_root, gif_units, giflib, flags, includes, vendor, source, units, link)


def compile_binary(binary, stamp, fingerprint, suffix, work, sdl_root, gif_units, giflib, flags, includes, vendor, source, units, link):
    temporary = work / ('entry_probe'+suffix+'.new')
    gif_objects=[]
    if sdl_root is not None:
        for unit in gif_units:
            obj=work/(unit.stem+'.o')
            subprocess.run(['gcc','-m32','-O2','-DHAVE_REALLOCARRAY','-I',str(giflib),'-c',str(unit),'-o',str(obj)],check=True)
            gif_objects.append(str(obj))
    command = ['g++'] + flags + ['-I', str(includes), '-I', str(vendor/'squirrel'), str(source)] + [str(p) for p in units] + gif_objects + link + ['-o', str(temporary)]
    subprocess.run(command, check=True)
    temporary.replace(binary)
    stamp.write_text(json.dumps({'fingerprint': fingerprint, 'command': command}, indent=2) + '\n')
    return binary


def mount_table(extracted, output):
    manifest = json.loads((extracted / 'manifest.json').read_text())
    lines = []
    for h,row in sorted(manifest['effective'].items()):
        if len(h) != 8 or not all(c in '0123456789abcdef' for c in h):
            raise ValueError(f'invalid manifest hash {h}')
        path = (extracted / row['package'] / row['file']).resolve()
        path.relative_to(extracted)
        if not path.is_file() or '\t' in str(path) or '\n' in str(path):
            raise ValueError(f'invalid mounted resource {path}')
        lines.append(f'{h}\t{path}\n')
    output.write_text(''.join(lines))
    return len(lines)


def replay_version_problem(replay,game_dir,work):
    """Why a replay cannot be played against the game in game_dir (None when it can):
    the game.exe, data.cga and data.cgb it was recorded with, by size and SHA-256, as
    th175rec.exe checks before starting. Hashes are cached by size and mtime."""
    sys.path.insert(0,str(Path(__file__).resolve().parent))
    from rectrace import read_replay,ReplayError
    try:rp=read_replay(replay)
    except (OSError,ReplayError) as e:return str(e)
    cache_path=work/'game-hashes.json'
    try:cache=json.loads(cache_path.read_text())
    except (OSError,ValueError):cache={}
    changed=False
    for g in rp['game']:
        path=game_dir/g['name']
        try:st=path.stat()
        except OSError:return f'{path} is missing'
        if st.st_size!=g['size']:return f"{g['name']} is {st.st_size} bytes, the replay's is {g['size']}"
        key=f'{path}|{st.st_size}|{st.st_mtime_ns}'
        if key not in cache:
            h=hashlib.sha256()
            with open(path,'rb') as f:
                for block in iter(lambda:f.read(1<<20),b''):h.update(block)
            cache[key]=h.hexdigest();changed=True
        if cache[key]!=g['sha256']:return f"{g['name']} is a different version (SHA-256 {cache[key][:16]}…, the replay's {g['sha256'][:16]}…)"
    if changed:
        work.mkdir(parents=True,exist_ok=True);cache_path.write_text(json.dumps(cache,indent=1))
    return None


def main():
    import fcntl
    project = Path(__file__).resolve().parent.parent
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--extract', type=Path, default=project / 'work/extract')
    parser.add_argument('--vendor', type=Path, default=project / 'work/vendor/squirrel-3.1')
    parser.add_argument('--work', type=Path, default=project / 'work/entry-probe')
    parser.add_argument('--mode', choices=['bare','filesystem','metadata','sdl'], default='filesystem')
    parser.add_argument('--sdl-root',type=Path,default=project/'work/vendor/sdl3-32')
    parser.add_argument('--giflib',type=Path,default=project/'work/vendor/giflib-6.1.3')
    parser.add_argument('--freetype',type=Path,default=project/'work/vendor/freetype-2.10.4')
    parser.add_argument('--shader-map',type=Path,help='use a prepared GLSL cache map')
    parser.add_argument('--cross',type=Path,default=project/'work/vendor/spirv-cross/usr/bin/spirv-cross')
    parser.add_argument('--headless',action='store_true',help='explicitly use SDL dummy video/audio drivers for tests')
    parser.add_argument('--show-window',action='store_true')
    parser.add_argument('--title',action='store_true',help='run the original title in a visible SDL window until closed')
    parser.add_argument('--capture-frame',type=int,default=0,help='capture this frame while continuing the loop')
    parser.add_argument('--frames',type=int,default=0,help='resume the real Squirrel main coroutine for N frames')
    parser.add_argument('--trace-frame',nargs=2,metavar=('FRAME','PREFIX'),help='capture each rendering command at the selected frame (FRAME may be a comma list: PREFIX-FRAME-i.png)')
    parser.add_argument('--canvas-capture',type=Path,help='flush once and capture the window as PNG or BMP')
    parser.add_argument('--canvas-flush',action='store_true',help='render published canvases once after a successful entry; no game frame pump')
    parser.add_argument('--backend-test',nargs=2,metavar=('SCREENSHOT','WAV'),help='render/read back pixels and play a supplied test WAV')
    parser.add_argument('--entry', default='lib/script/boot.nut')
    parser.add_argument('--main', action='store_true', help='invoke the root main function after boot')
    parser.add_argument('--timeout', type=float, help='execution limit in seconds (default 20; --title has no limit)')
    parser.add_argument('--build-only', action='store_true')
    parser.add_argument('--trace',type=Path,help='write an oracle trace (tools/rectrace.py format)')
    parser.add_argument('--replay',type=Path,help='replay input script/streams from tools/rectrace.py input')
    parser.add_argument('--no-liquid-streams',action='store_true',help='drop recorded liquid results: the host liquid solver answers')
    parser.add_argument('--liquid-diagnostic',nargs=2,metavar=('FILE','FROM'),help='write host liquid snapshots (recorder liquid-state.bin format) from frame FROM')
    parser.add_argument('--capture-frames',metavar='FRAMES',help='save these rendered frames ("a-b/step,c") as PNG into --capture-dir')
    parser.add_argument('--capture-dir',type=Path,help='folder for --capture-frames (frame-NNNNNN.png)')
    parser.add_argument('--frame-hashes',type=Path,help='write a hash of every rendered frame, as run_recorder.py --frame-hashes (tools/frame_hashes.py)')
    parser.add_argument('--vspace-memory',type=Path,help='recorder vspace-memory.bin: start new vspace entities with the bounds the original had (notes/24)')
    parser.add_argument('--saves-from',type=Path,help='start from these save.dat/system.dat in a fresh userdata dir (e.g. work/oracle/fixture)')
    parser.add_argument('--record-input',type=Path,help='write the keys the game read as a key script ("<frame> <key> <hold>", tools/run_recorder.py --input format)')
    parser.add_argument('--autoplay',type=Path,help='a Squirrel agent whose frame(n) returns the keys to hold (AUTOPLAY.md); replaces the keyboard')
    parser.add_argument('--play',type=Path,metavar='REPLAY',
        help="play a replay of the original (.rpy or .th175r from the replay mod, notes/25) as th175rec.exe does: its keys, "
             "controllers, recorded results, starting saves and vspace bounds; the game version must match the replay's")
    parser.add_argument('--batch',action='store_true',help='with --play: no window pacing, the window stays hidden')
    parser.add_argument('--no-dxvk-shaders',action='store_true',
        help="use the host's own translation of every shader even when work/dxvk-shaders holds the original's (tools/dxvk_shaders.py)")
    parser.add_argument('--game-dir',type=Path,default=Path.home()/'.local/share/Steam/steamapps/common/th175',
        help='the game folder whose game.exe/data.cga/data.cgb a replay is checked against (only read)')
    parser.add_argument('--record',nargs='?',type=Path,const=Path(''),metavar='DIR',
        help='record a session for oracle comparison (default work/recordings/<time>): the starting saves go to DIR/saves, '
             'the keys to DIR/input.txt, and the run uses the oracle configuration (traced; --trace defaults to /dev/null)')
    args = parser.parse_args()
    if args.title:
        args.mode='sdl';args.main=True;args.show_window=True
        if not args.frames:args.frames=4294967295
    if args.play:
        if args.replay or args.saves_from or args.vspace_memory or args.record is not None:
            parser.error('--play brings its own keys, saves and vspace bounds (no --replay, --saves-from, --vspace-memory, --record)')
        args.mode='sdl';args.main=True;args.show_window=not args.batch
        problem=replay_version_problem(args.play,args.game_dir,project/'work')
        if problem:
            print(f'REPLAY_REFUSED {args.play}: {problem}',file=sys.stderr)
            return 2
    if args.frames<0 or args.frames>4294967295 or args.capture_frame<0 or args.capture_frame>args.frames:
        parser.error('frames must be 0..4294967295 and capture-frame must be within frames')
    if args.mode != "sdl" and (args.headless or args.show_window or args.backend_test or args.canvas_flush or args.canvas_capture):
        parser.error("--headless, --show-window, --canvas-flush, --canvas-capture and --backend-test require --mode sdl")
    try:
        work = args.work.resolve();work.mkdir(parents=True,exist_ok=True)
        binary = build(args.vendor.resolve(), work, Path(__file__).with_name('entry_probe.cpp'),args.sdl_root.resolve() if args.mode=='sdl' else None,args.giflib.resolve(),args.freetype.resolve())
        if args.build_only:
            print(binary)
            return 0
        # Per-run folder: concurrent runs must not share the mount table or the
        # oracle saves (a run deleting another's saves changes what it reads).
        run_dir = Path(tempfile.mkdtemp(prefix='run-', dir=work))
        atexit.register(shutil.rmtree, run_dir, True)
        mounts = run_dir / 'mount.tsv'
        count = mount_table(args.extract.resolve(), mounts)
        user_data = work / 'userdata'
        if args.play:
            # The host writes the replay's starting saves into <this>/playback.
            user_data = run_dir / 'userdata-play'
            user_data.mkdir()
        if args.saves_from:
            user_data = run_dir / 'userdata-oracle'
            user_data.mkdir()
            for name in ('save.dat','system.dat'):
                if (args.saves_from/name).exists():shutil.copy2(args.saves_from/name,user_data/name)
        user_data.mkdir(exist_ok=True)
        record_dir=None
        if args.record is not None:
            # The oracle configuration is the traced one: clocks, frame rates and audio
            # positions are pinned as in the recorder, so the original replays the keys
            # into the same game.
            record_dir=(args.record if str(args.record) else project/'work/recordings'/time.strftime('%Y%m%d-%H%M%S')).resolve()
            (record_dir/'saves').mkdir(parents=True,exist_ok=True)
            for name in ('save.dat','system.dat'):
                if (user_data/name).exists():shutil.copy2(user_data/name,record_dir/'saves'/name)
            args.record_input=record_dir/'input.txt'
            if not args.trace:args.trace=Path('/dev/null')
        command = [str(binary),str(mounts),args.entry]
        if args.mode != 'filesystem':command.append('--' + args.mode)
        command += ['--user-data',str(user_data)]
        if args.main:command.append('--invoke-main')
        shader_map=args.shader_map
        if args.mode=='sdl' and args.main and shader_map is None:
            sys.path.insert(0,str(Path(__file__).resolve().parent))
            from probe_shaders import prepare
            # Parallel runs share the cache; one regenerating it (after probe_shaders.py or
            # SPIRV-Cross changes) must not be read half-written by another.
            with open(work/'shaders.lock','w') as lock:
                fcntl.flock(lock,fcntl.LOCK_EX)
                shader_map,reports=prepare(args.extract,work/'shaders',args.cross)
            if any(not r['success'] for r in reports):raise ValueError('entry shader translation failed; see shader cache report')
            # The original's own shader arithmetic, where DXVK's SPIR-V of it is at hand
            # (desktop GLES 3.2 only: it needs precise and fma; notes/28 round 17).
            dxvk=project/'work/dxvk-shaders'
            if not args.no_dxvk_shaders and (dxvk/'map.json').exists():
                from dxvk_shaders import build as dxvk_build
                with open(work/'shaders.lock','w') as lock:
                    fcntl.flock(lock,fcntl.LOCK_EX)
                    shader_map,made,replaced,missing=dxvk_build(dxvk,shader_map)
                print(f'DXVK_SHADERS {made} from the original, {replaced} replaced',flush=True)
        if shader_map:command+=['--shader-map',str(shader_map.resolve())]
        if args.show_window:command.append('--show-window')
        if args.frames:command += ['--frames',str(args.frames)]
        if args.capture_frame:command += ['--capture-frame',str(args.capture_frame)]
        if args.trace_frame:command += ['--trace-frame',*args.trace_frame]
        if args.canvas_flush:command.append('--canvas-flush')
        if args.canvas_capture:command+=['--canvas-capture',str(args.canvas_capture.resolve())]
        if args.backend_test:command+=['--backend-test',*args.backend_test]
        # Traced runs use the kernel's own startup SqFunction, as the original does.
        if args.trace:args.trace.parent.mkdir(parents=True,exist_ok=True);command+=['--trace',str(args.trace.resolve()),'--startup']
        if args.replay:command+=['--replay',str(args.replay.resolve())]
        if args.play:command+=['--play',str(args.play.resolve()),'--startup']
        if args.no_liquid_streams:command+=['--no-liquid-streams']
        if args.liquid_diagnostic:command+=['--liquid-diagnostic',str(Path(args.liquid_diagnostic[0]).resolve()),args.liquid_diagnostic[1]]
        if args.vspace_memory:command+=['--vspace-memory',str(args.vspace_memory.resolve())]
        if args.autoplay:command+=['--autoplay',str(args.autoplay.resolve())]
        if args.record_input:args.record_input.parent.mkdir(parents=True,exist_ok=True);command+=['--record-input',str(args.record_input.resolve())]
        if args.frame_hashes:args.frame_hashes.parent.mkdir(parents=True,exist_ok=True);command+=['--frame-hashes',str(args.frame_hashes.resolve())]
        if args.capture_frames:
            if not args.capture_dir:parser.error('--capture-frames needs --capture-dir')
            args.capture_dir.mkdir(parents=True,exist_ok=True)
            command+=['--capture-frames',args.capture_frames,'--capture-dir',str(args.capture_dir.resolve())]
        env=os.environ.copy()
        if args.mode=='sdl':
            env.setdefault('SDL_RENDER_DRIVER','opengles2')  # SDL's GLES 2 renderer on a GLES 3.2 context (probe_gl.hpp)
            env['LD_LIBRARY_PATH']=str(args.sdl_root.resolve()/'usr/lib32')+(':'+env['LD_LIBRARY_PATH'] if env.get('LD_LIBRARY_PATH') else '')
            if args.headless:
                env.update(SDL_VIDEO_DRIVER='dummy',SDL_AUDIO_DRIVER='dummy',SDL_RENDER_DRIVER='software')
        print(f'Probe mode={args.mode}; {count} mounted hashes; userdata={user_data}',flush=True)
        returncode=subprocess.run(command,timeout=args.timeout if args.timeout is not None else None if args.title or args.play else 20,env=env).returncode
        if record_dir:print(f'RECORDED {record_dir} (input.txt, saves/): replay with --replay {record_dir/"input.txt"} --saves-from {record_dir/"saves"} --trace FILE',flush=True)
        return returncode
    except subprocess.TimeoutExpired:
        print('Probe reached the execution time limit',file=sys.stderr)
        return 124
    except (OSError,ValueError,KeyError,subprocess.CalledProcessError) as e:
        parser.exit(2,f'error: {e}\n')


if __name__ == '__main__':
    sys.exit(main())
