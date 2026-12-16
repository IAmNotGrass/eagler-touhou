#!/usr/bin/env python3
"""Build th175rec.exe and th175rec.dll (32-bit Windows) with clang + lld, no SDK.

Works the same on Linux and on Windows (LLVM for Windows provides clang,
lld-link and llvm-dlltool). Import libraries are generated from the
declarations in tools/recorder/win32.h. Output goes to work/recorder/build/
(ignored); --dist also packages the player download in work/recorder/dist/."""
import argparse
import re
import shutil
import subprocess
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / 'tools' / 'recorder'

DLL_OF = {
    'user32': {'GetAsyncKeyState', 'GetKeyState', 'GetForegroundWindow', 'GetCursorPos', 'GetCursorInfo',
               'CreateWindowExA', 'MessageBoxW'},
    'winmm': {'timeGetTime'},
}

README = """th175 replay mod (unofficial)
=============================

Records and plays back replays of Touhou Gouyoku Ibun (th175), which has no
replays of its own. The game itself is not modified: th175rec.exe starts the
original game.exe and loads th175rec.dll into it.

Install: copy th175rec.exe and th175rec.dll into the game folder, next to
game.exe (Steam: right-click the game > Manage > Browse local files).

Record: run th175rec.exe instead of game.exe and play. When you close the
game, the replay is saved in the "replays" folder of the game folder.

Watch: drag a .rpy file onto th175rec.exe (or run
"th175rec.exe file.rpy"). The game plays the recording and closes at its
end. Watching never changes your own save: the replay carries the save it
started from and uses a copy of it.

While watching: P pauses and resumes, holding Tab plays at 4x speed.
"th175rec.exe --speed 4 file.rpy" plays the whole replay faster
(up to 16). Speed and pauses do not change what happens in the replay.

Notes
- Replays only play on the same game version (game.exe, data.cga, data.cgb).
- Keyboard, XInput and DirectInput controllers are recorded. Steam Input is
  not used (Steam does not need to be running). During playback your own
  controllers do nothing; the recorded ones play.
- A replay covers a whole session from the title screen.
- Water is recorded exactly: the game waits for the water simulation each
  frame (about 1 ms). "th175rec.exe --no-liquid-frame-sync" records without
  waiting, as older versions did.
- New replays include compact collision initialization data and require both
  the updated EXE and DLL. This player also reads older replay files.
- If a replay goes out of sync, the program says at which frame.

th175 录像 mod（非官方）
- 安装：把 th175rec.exe 和 th175rec.dll 放到游戏目录（game.exe 旁边）。
- 录制：用 th175rec.exe 启动游戏并正常游玩，关闭游戏后录像保存在游戏目录的 replays 文件夹。
- 回放：把 .rpy 文件拖到 th175rec.exe 上。回放使用录像自带的存档副本，不会改动你的存档。
- 录制时游戏每帧等水的模拟算完（约 1 毫秒），水也能完全重现；--no-liquid-frame-sync 按旧版方式录。
- 回放时按 P 暂停/继续，按住 Tab 以 4 倍速播放；"th175rec.exe --speed 4 文件.rpy" 整段加速（最多 16 倍）。加速和暂停不改变录像的内容。
- 只能在同一游戏版本上回放。录制键盘、XInput 和 DirectInput 手柄；Steam Input 不录制。回放时你自己的手柄不起作用，播放的是录下的操作。
"""


def find_lld():
    for name in ('lld-link', 'ld.lld', 'lld'):
        path = shutil.which(name)
        if path:
            return [path] if name == 'lld-link' else [path, '-flavor', 'link']
    vendored = ROOT / 'work' / 'vendor' / 'emsdk' / 'upstream' / 'bin' / 'lld'
    if vendored.exists():
        return [str(vendored), '-flavor', 'link']
    raise SystemExit('no lld found (system lld-link/ld.lld or work/vendor/emsdk)')


def find_tool(name):
    path = shutil.which(name)
    if not path:
        raise SystemExit(f'{name} not found (install LLVM)')
    return path


def import_defs(out):
    text = (SRC / 'win32.h').read_text()
    libs = {'kernel32': [], 'user32': [], 'winmm': []}
    for m in re.finditer(r'^IMPORT\s+[\w\s*]+?WINAPI\s+(\w+)\(([^)]*)\);', text, re.M):
        name, args = m.group(1), m.group(2).strip()
        count = 0 if args in ('', 'void') else len(args.split(','))
        dll = next((d for d, names in DLL_OF.items() if name in names), 'kernel32')
        libs[dll].append(f'{name}@{count * 4}')
    paths = []
    dlltool = find_tool('llvm-dlltool')
    for dll, entries in libs.items():
        d = out / f'{dll}.def'
        d.write_text(f'LIBRARY {dll}.dll\nEXPORTS\n' + '\n'.join(entries) + '\n')
        lib = out / f'{dll}.lib'
        subprocess.run([dlltool, '-m', 'i386', '-d', str(d), '-l', str(lib), '-k'], check=True)
        paths.append(str(lib))
    return paths


def build(out):
    out.mkdir(parents=True, exist_ok=True)
    libs = import_defs(out)
    lld = find_lld()
    cflags = [find_tool('clang'), '--target=i686-pc-windows-msvc', '-O2', '-ffreestanding', '-fno-builtin',
              '-fno-stack-protector', '-mno-stack-arg-probe', '-fno-omit-frame-pointer',
              '-Wall', '-Wextra', '-Wno-unused-parameter', '-Wno-unused-function', '-Werror']
    for unit in ('launcher', 'recorder'):
        subprocess.run(cflags + ['-c', str(SRC / f'{unit}.c'), '-o', str(out / f'{unit}.obj')], check=True)
    common = ['/nodefaultlib', '/machine:x86', '/dynamicbase:no', '/opt:ref', '/Brepro']
    subprocess.run(lld + common + ['/subsystem:console', '/entry:start@0', f'/out:{out / "th175rec.exe"}',
                                   str(out / 'launcher.obj')] + libs, check=True)
    subprocess.run(lld + common + ['/dll', '/subsystem:windows', '/entry:DllMain@12', '/base:0x6f000000',
                                   f'/out:{out / "th175rec.dll"}', str(out / 'recorder.obj')] + libs, check=True)
    for f in ('th175rec.exe', 'th175rec.dll'):
        print(out / f, (out / f).stat().st_size)


def dist(build_dir, dist_dir):
    """The player download: the two binaries and a README, plus a zip of them."""
    pkg = dist_dir / 'th175-replay-mod'
    if pkg.exists():
        shutil.rmtree(pkg)
    pkg.mkdir(parents=True)
    for f in ('th175rec.exe', 'th175rec.dll'):
        shutil.copy2(build_dir / f, pkg / f)
    (pkg / 'README.txt').write_text(README.replace('\n', '\r\n'), encoding='utf-8')
    archive = dist_dir / 'th175-replay-mod.zip'
    with zipfile.ZipFile(archive, 'w', zipfile.ZIP_DEFLATED) as z:
        for f in sorted(pkg.iterdir()):
            z.write(f, f'th175-replay-mod/{f.name}')
    print(archive, archive.stat().st_size)


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--out', type=Path, default=ROOT / 'work' / 'recorder' / 'build')
    ap.add_argument('--dist', action='store_true', help='also package work/recorder/dist/th175-replay-mod.zip')
    args = ap.parse_args()
    build(args.out)
    if args.dist:
        dist(args.out, args.out.parent / 'dist')


if __name__ == '__main__':
    main()
