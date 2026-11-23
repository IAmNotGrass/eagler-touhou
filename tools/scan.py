#!/usr/bin/env python3
"""Survey a dump directory written by dump.py.

Lists the regions, finds PE images (MZ + PE header) inside them, and counts
strings that hint at the engine's layers: Squirrel, Direct3D, XAudio, input,
the archive files and script file names.

Usage: scan.py work/dump-<label>-<pid>
"""
import re
import sys
from pathlib import Path

HINTS = [
    rb"squirrel", rb"sq_", rb"\.nut", rb"\.cnut", rb"D3D11", rb"d3d11",
    rb"XAudio", rb"DINPUT", rb"XInput", rb"data\.cg[ab]", rb"\.dds", rb"\.png",
    rb"\.ogg", rb"\.csv", rb"\.pat", rb"replay", rb"AVS", rb"CGS",
]


def pe_images(data):
    for match in re.finditer(rb"MZ", data):
        offset = match.start()
        if offset + 0x40 > len(data):
            continue
        pe = int.from_bytes(data[offset + 0x3C:offset + 0x40], "little")
        if 0x40 <= pe < 0x1000 and data[offset + pe:offset + pe + 4] == b"PE\0\0":
            machine = int.from_bytes(data[offset + pe + 4:offset + pe + 6], "little")
            sections = int.from_bytes(data[offset + pe + 6:offset + pe + 8], "little")
            yield offset, machine, sections


def main():
    root = Path(sys.argv[1])
    rows = [line.split("\t") for line in (root / "regions.tsv").read_text().splitlines()[1:]]
    print(f"{len(rows)} regions")
    totals = {hint: 0 for hint in HINTS}
    for start, end, perms, size, *path in rows:
        data = (root / f"{start}-{end}-{perms}.bin").read_bytes()
        images = list(pe_images(data))
        counts = {hint: len(re.findall(hint, data)) for hint in HINTS}
        for hint, count in counts.items():
            totals[hint] += count
        interesting = "x" in perms or images or counts[rb"squirrel"] or counts[rb"sq_"]
        if interesting and int(size) >= 0x1000:
            tags = " ".join(f"{h.decode()}={c}" for h, c in counts.items() if c)
            pes = " ".join(f"PE@{start}+{o:x}(m={m:x},s={s})" for o, m, s in images)
            print(f"{start}-{end} {perms} {int(size) / 1024:9.0f}K {path[0] if path else ''} {pes} {tags}")
    print("totals:", " ".join(f"{h.decode()}={c}" for h, c in totals.items() if c))


if __name__ == "__main__":
    main()
