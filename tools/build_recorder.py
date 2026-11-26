#!/usr/bin/env python3
"""Build th175rec.exe and th175rec.dll (32-bit Windows) with clang + lld, no SDK.

Import libraries are generated from the declarations in tools/recorder/win32.h.
Output goes to work/recorder/build/ (ignored)."""
import argparse
import re
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / 'tools' / 'recorder'

DLL_OF = {
    'user32': {'GetAsyncKeyState', 'GetKeyState', 'GetForegroundWindow', 'GetCursorPos', 'GetCursorInfo', 'CreateWindowExA'},
    'winmm': {'timeGetTime'},
}


def find_lld():
    for name in ('lld-link', 'ld.lld', 'lld'):
        path = shutil.which(name)
        if path:
            return [path] if name == 'lld-link' else [path, '-flavor', 'link']
    vendored = ROOT / 'work' / 'vendor' / 'emsdk' / 'upstream' / 'bin' / 'lld'
    if vendored.exists():
        return [str(vendored), '-flavor', 'link']
    raise SystemExit('no lld found (system lld-link/ld.lld or work/vendor/emsdk)')


def import_defs(out):
    text = (SRC / 'win32.h').read_text()
    libs = {'kernel32': [], 'user32': [], 'winmm': []}
    for m in re.finditer(r'^IMPORT\s+[\w\s*]+?WINAPI\s+(\w+)\(([^)]*)\);', text, re.M):
        name, args = m.group(1), m.group(2).strip()
        count = 0 if args in ('', 'void') else len(args.split(','))
        dll = next((d for d, names in DLL_OF.items() if name in names), 'kernel32')
        libs[dll].append(f'{name}@{count * 4}')
    paths = []
    for dll, entries in libs.items():
        d = out / f'{dll}.def'
        d.write_text(f'LIBRARY {dll}.dll\nEXPORTS\n' + '\n'.join(entries) + '\n')
        lib = out / f'{dll}.lib'
        subprocess.run(['llvm-dlltool', '-m', 'i386', '-d', str(d), '-l', str(lib), '-k'], check=True)
        paths.append(str(lib))
    return paths


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--out', type=Path, default=ROOT / 'work' / 'recorder' / 'build')
    args = ap.parse_args()
    out = args.out
    out.mkdir(parents=True, exist_ok=True)
    libs = import_defs(out)
    lld = find_lld()
    cflags = ['clang', '--target=i686-pc-windows-msvc', '-O2', '-ffreestanding', '-fno-builtin',
              '-fno-stack-protector', '-mno-stack-arg-probe', '-fno-omit-frame-pointer',
              '-Wall', '-Wextra', '-Wno-unused-parameter', '-Wno-unused-function', '-Werror']
    for unit in ('launcher', 'recorder'):
        subprocess.run(cflags + ['-c', str(SRC / f'{unit}.c'), '-o', str(out / f'{unit}.obj')], check=True)
    common = ['/nodefaultlib', '/machine:x86', '/dynamicbase:no', '/opt:ref']
    subprocess.run(lld + common + ['/subsystem:console', '/entry:start@0', f'/out:{out / "th175rec.exe"}',
                                   str(out / 'launcher.obj')] + libs, check=True)
    subprocess.run(lld + common + ['/dll', '/subsystem:windows', '/entry:DllMain@12', '/base:0x6f000000',
                                   f'/out:{out / "th175rec.dll"}', str(out / 'recorder.obj')] + libs, check=True)
    for f in ('th175rec.exe', 'th175rec.dll'):
        print(out / f, (out / f).stat().st_size)


if __name__ == '__main__':
    main()
