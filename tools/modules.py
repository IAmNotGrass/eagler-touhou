#!/usr/bin/env python3
"""Rebuild the PE modules the th175 loader mapped into memory.

For each page-aligned PE header found inside a region in a dump.py directory, the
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


def parse(image, loaded_base=None):
    pe = struct.unpack_from("<I", image, 0x3C)[0]
    sections = struct.unpack_from("<H", image, pe + 6)[0]
    optional_size = struct.unpack_from("<H", image, pe + 20)[0]
    optional = pe + 24
    if loaded_base is not None:
        # Dumped absolute pointers are already relocated by the game loader.
        # Keep the header consistent so PE tools do not map them at 0x10000000
        # or apply the relocation delta a second time.
        struct.pack_into('<I', image, optional + 28, loaded_base)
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


def image_headers(data, region_base):
    """Find mapped PE32 images, including headers inside merged memory regions.

    Linux/Wine can merge adjacent mappings with identical permissions, so the
    region start is not necessarily the image base. Never scan unaligned MZ
    strings as image headers or trust SizeOfImage before validating the header.
    """
    for offset in range((-region_base)%0x1000,len(data)-0x3f,0x1000):
        if data[offset:offset+2]!=b'MZ':continue
        pe=struct.unpack_from('<I',data,offset+0x3c)[0]
        if not 0x40<=pe<0x300 or offset+pe+24+0xe0>len(data):continue
        if data[offset+pe:offset+pe+4]!=b'PE\0\0':continue
        machine,sections=struct.unpack_from('<HH',data,offset+pe+4)
        optional_size=struct.unpack_from('<H',data,offset+pe+20)[0]
        optional=offset+pe+24
        if machine!=0x14c or not 1<=sections<=96 or optional_size<0xe0:continue
        if struct.unpack_from('<H',data,optional)[0]!=0x10b:continue
        section_table=optional+optional_size
        if section_table+sections*40>len(data):continue
        size,headers=struct.unpack_from('<II',data,optional+56)
        if not 0<headers<=size<=256*1024*1024 or size%0x1000:continue
        if section_table+sections*40-offset>headers:continue
        valid=True
        for i in range(sections):
            extent,address=struct.unpack_from('<II',data,section_table+40*i+8)
            if address+extent>size:valid=False;break
        if valid:yield region_base+offset,size


def main():
    root = Path(sys.argv[1])
    out = Path(sys.argv[2]) if len(sys.argv) > 2 else root.parent / "modules"
    out.mkdir(parents=True, exist_ok=True)
    rows = load_regions(root)
    candidates=[(base,size,path) for start,end,file,path in rows
                for base,size in image_headers(file.read_bytes(),start)]
    for start,size,path in candidates:
        image = read_image(rows, start, size)
        name, entry, exports, imports = parse(image, start)
        label = name or (Path(path).name if path else "")
        (out / f"{start:08x}_{label or 'noname'}").write_bytes(image)
        print(f"{start:08x} size={size // 1024:5}K entry=+{entry:x} {label or '(no export name)'} "
              f"exports={len(exports)} imports={','.join(imports)}")
        if exports:
            print("    " + " ".join(exports[:12]) + (" ..." if len(exports) > 12 else ""))


if __name__ == "__main__":
    main()
