#!/usr/bin/env python3
"""Rebuild the PE modules the th175 loader mapped into memory.

For each PE header found at the start of a region in a dump.py directory, the
image is reassembled from the regions covering [base, base + SizeOfImage),
with unreadable gaps zero-filled. Section raw offsets and sizes are rewritten
to match their virtual layout, so disassemblers load the file as it was in
memory. The module's export name, export count and imported DLLs are listed.

Usage: modules.py work/dump-<label>-<pid> [out_dir]
"""
import struct
import sys
from pathlib import Path


def load_regions(root):
    rows = []
    for line in (root / "regions.tsv").read_text().splitlines()[1:]:
        start, end, perms, size, *path = line.split("\t")
        rows.append((int(start, 16), int(end, 16), root / f"{start}-{end}-{perms}.bin", path[0] if path else ""))
    return rows


def read_image(rows, base, size):
    image = bytearray(size)
    for start, end, file, _ in rows:
        lo, hi = max(start, base), min(end, base + size)
        if lo < hi:
            data = file.read_bytes()
            image[lo - base:hi - base] = data[lo - start:hi - start]
    return image


def cstring(image, rva):
    if not 0 < rva < len(image):
        return ""
    end = image.find(b"\0", rva)
    return image[rva:end].decode("latin-1")


def parse(image):
    pe = struct.unpack_from("<I", image, 0x3C)[0]
    sections = struct.unpack_from("<H", image, pe + 6)[0]
    optional_size = struct.unpack_from("<H", image, pe + 20)[0]
    optional = pe + 24
    entry = struct.unpack_from("<I", image, optional + 16)[0]
    export_rva, _ = struct.unpack_from("<II", image, optional + 96)
    import_rva, _ = struct.unpack_from("<II", image, optional + 104)
    name, exports = "", []
    if export_rva:
        name = cstring(image, struct.unpack_from("<I", image, export_rva + 12)[0])
        count, names_rva = struct.unpack_from("<I", image, export_rva + 24)[0], struct.unpack_from("<I", image, export_rva + 32)[0]
        for i in range(min(count, 4096)):
            exports.append(cstring(image, struct.unpack_from("<I", image, names_rva + 4 * i)[0]))
    imports = []
    offset = import_rva
    while import_rva and offset + 20 <= len(image):
        descriptor = struct.unpack_from("<IIIII", image, offset)
        if not any(descriptor):
            break
        imports.append(cstring(image, descriptor[3]))
        offset += 20
    table = optional + optional_size
    for i in range(sections):
        header = table + 40 * i
        virtual_size, virtual_address = struct.unpack_from("<II", image, header + 8)
        struct.pack_into("<II", image, header + 16, virtual_size, virtual_address)
    return name, entry, exports, imports


def main():
    root = Path(sys.argv[1])
    out = Path(sys.argv[2]) if len(sys.argv) > 2 else root.parent / "modules"
    out.mkdir(parents=True, exist_ok=True)
    rows = load_regions(root)
    for start, end, file, path in rows:
        head = file.read_bytes()[:0x400]
        if head[:2] != b"MZ":
            continue
        pe = struct.unpack_from("<I", head, 0x3C)[0]
        if not 0x40 <= pe < 0x300 or head[pe:pe + 4] != b"PE\0\0":
            continue
        size = struct.unpack_from("<I", head, pe + 24 + 56)[0]
        image = read_image(rows, start, size)
        name, entry, exports, imports = parse(image)
        label = name or (Path(path).name if path else "")
        (out / f"{start:08x}_{label or 'noname'}").write_bytes(image)
        print(f"{start:08x} size={size // 1024:5}K entry=+{entry:x} {label or '(no export name)'} "
              f"exports={len(exports)} imports={','.join(imports)}")
        if exports:
            print("    " + " ".join(exports[:12]) + (" ..." if len(exports) > 12 else ""))


if __name__ == "__main__":
    main()
