#!/usr/bin/env python3
"""Launch th175 under Proton and dump its memory on request.

yama ptrace_scope=1 only lets a process read the memory of its descendants,
so this script starts the game itself and stays as its ancestor. Wine
double-forks new processes, which would reparent game.exe to systemd, so the
script also makes itself a child subreaper to keep them. While the
game runs, `touch work/dump.request` (optionally containing a label) makes it
dump every game.exe process; it then writes work/dump.done.

Each dump goes to work/dump-<label>-<pid>/: every readable region of the
32-bit address space that is not a file Wine loaded from disk (system DLLs,
fonts, ...), plus the game.exe image, as <start>-<end>-<perms>.bin, indexed
in regions.tsv.

Usage: dump.py
"""
import ctypes
import os
import subprocess
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WORK = ROOT / "work"
REQUEST = WORK / "dump.request"
DONE = WORK / "dump.done"
LIMIT = 1 << 32
PR_SET_CHILD_SUBREAPER = 36


def game_pids():
    pids = []
    for entry in os.listdir("/proc"):
        if not entry.isdigit():
            continue
        try:
            cmd = Path(f"/proc/{entry}/cmdline").read_bytes().split(b"\0")
        except OSError:
            continue
        if cmd and cmd[0].lower().endswith(b"game.exe"):
            pids.append(int(entry))
    return sorted(pids)


def regions(pid):
    for line in Path(f"/proc/{pid}/maps").read_text().splitlines():
        parts = line.split(maxsplit=5)
        start, end = (int(x, 16) for x in parts[0].split("-"))
        path = parts[5] if len(parts) > 5 else ""
        yield start, end, parts[1], path


def keep(start, perms, path):
    if start >= LIMIT or "r" not in perms:
        return False
    if not path or path.startswith("["):
        return True
    # File-backed: keep only the game itself, skip Wine's own DLLs and data.
    return path.lower().endswith("game.exe")


def dump(pid, label):
    out = WORK / f"dump-{label}-{pid}"
    out.mkdir(parents=True, exist_ok=True)
    index = []
    total = 0
    with open(f"/proc/{pid}/mem", "rb", buffering=0) as mem:
        for start, end, perms, path in regions(pid):
            if not keep(start, perms, path):
                continue
            try:
                mem.seek(start)
                data = mem.read(end - start)
            except OSError:
                continue
            (out / f"{start:08x}-{end:08x}-{perms}.bin").write_bytes(data)
            index.append(f"{start:08x}\t{end:08x}\t{perms}\t{len(data)}\t{path}")
            total += len(data)
    (out / "regions.tsv").write_text("start\tend\tperms\tsize\tpath\n" + "\n".join(index) + "\n")
    return f"pid {pid}: {len(index)} regions, {total / 2**20:.1f} MiB -> {out.name}"


def main():
    if ctypes.CDLL(None, use_errno=True).prctl(PR_SET_CHILD_SUBREAPER, 1, 0, 0, 0) != 0:
        raise OSError(ctypes.get_errno(), "prctl(PR_SET_CHILD_SUBREAPER)")
    WORK.mkdir(exist_ok=True)
    REQUEST.unlink(missing_ok=True)
    DONE.unlink(missing_ok=True)
    log = open(WORK / "launch.log", "w")
    game = subprocess.Popen([str(ROOT / "tools" / "launch.sh")], stdout=log, stderr=subprocess.STDOUT)
    print(f"launched (proton pid {game.pid}); touch {REQUEST} to dump", flush=True)
    while game.poll() is None or game_pids():
        if REQUEST.exists():
            label = REQUEST.read_text().strip() or time.strftime("%H%M%S")
            REQUEST.unlink()
            results = []
            for pid in game_pids():
                try:
                    results.append(dump(pid, label))
                except OSError as error:
                    results.append(f"pid {pid}: {error}")
            report = "\n".join(results) or "no game.exe process"
            print(report, flush=True)
            DONE.write_text(report + "\n")
        time.sleep(0.5)
    print(f"game exited with {game.returncode}", flush=True)


if __name__ == "__main__":
    main()
