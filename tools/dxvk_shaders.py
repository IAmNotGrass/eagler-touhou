#!/usr/bin/env python3
"""Pixel shaders as the original runs them: DXVK's SPIR-V, rewritten for the host (notes/28).

The original's shaders are compiled by Microsoft's compiler (fxc), whose output fuses
products into mad, divides by multiplying with a reciprocal, folds constants in double
and reorders additions; DXVK then turns the DXBC into SPIR-V with every operation exact
(NoContraction) and fxc's mad as fma, and lowers sincos to its own polynomial. The host's
own translation of the .fx source cannot predict fxc's choices, so the last bit of some
pixels differs. This tool takes the SPIR-V that DXVK actually produced for each shader
(DXVK_SHADER_DUMP_PATH, named by the DXBC checksum) and makes it a GLSL 3.30-style
fragment shader for the host's GLES 3.2 context (probe_gl.hpp turns #version 330 into
ESSL 3.20, which has precise and fma):

  - DXVK's sampler heap and push constants become one combined sampler per texture,
    named SPIRV_Cross_Combined<t>s so the host binds texture register t to unit t;
  - the constant buffer becomes a plain std140 block (the host uploads raw binary32);
  - inputs at locations 1 and 2 (COLOR, TEXCOORD of the canvas vertex shader) read the
    host's input_color and input_texcord;
  - SPIR-V's NMin/NMax/NClamp become GLSL min/max.

Which dump belongs to which .fx comes from the order both sides create shaders
(--map, made by shader_map below). The output is derived from the game's shaders and
stays in work/, like the extracted data.

  dxvk_shaders.py map ORIGINAL_PS_DIR HOST_LOG DUMP_DIR [OUT_DIR] [--builtins 4]
  dxvk_shaders.py build [OUT_DIR] [--cache work/entry-probe/shaders/cache.tsv]

map pairs the original's pixel shaders (ps-NNN.dxbc from run_recorder.py --capture-draws,
in creation order, after the composition module's own built-in ones) with the host's
"SHADER linked" lines of a run of the same replay, and copies the SPIR-V DXVK made for each
(fs.<DXBC checksum>.spv from DXVK_SHADER_DUMP_PATH) into OUT_DIR/spv. build converts them
and writes OUT_DIR/cache.tsv, the host's shader map with those shaders replaced;
run_entry_probe.py does this by itself when OUT_DIR/map.json exists.
"""
import argparse, json, re, subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CROSS = ROOT / 'work/vendor/spirv-cross/usr/bin/spirv-cross'
HOST_VARYING = {1: ('vec4', 'input_color'), 2: ('vec2', 'input_texcord')}
NFUNC = {79: 'min', 80: 'max'}


def convert(spv, extra=()):
    src = subprocess.run([str(CROSS), str(spv), '--vulkan-semantics', *extra], capture_output=True, text=True, check=True).stdout
    out, defines, samplers, nfuncs, scalar_members = [], [], set(), set(), []
    heap_names = set()   # --force-temporary: the sampler-heap index and sampler as temporaries
    lines = src.splitlines()
    i = 0
    while i < len(lines):
        line = lines[i]
        s = line.strip()
        if s.startswith('#version') or s.startswith('#extension'):
            i += 1; continue
        if s.startswith('layout(push_constant'):
            while not lines[i].strip().startswith('}'):
                i += 1
            i += 1; continue
        m = re.match(r'layout\(set = \d+, binding = \d+, scalar\) uniform (\w+)$', s)
        if m:
            # Scalar layout (HLSL packing, e.g. an int then a float3 in the same register):
            # GLES cannot place members that way, so the block becomes raw 32-bit words
            # (the host uploads the constant buffer's bytes as they are) and each member
            # a bit cast of its words.
            block, members, word = m.group(1), [], 0
            i += 2
            while not lines[i].strip().startswith('}'):
                mm = re.match(r'(?:precise )?(\w+) (\w+);', lines[i].strip())
                ty, name = mm.group(1), mm.group(2)
                n = int(ty[-1]) if ty[-1].isdigit() else 1
                members.append((name, ty, n, word))
                word += n
                i += 1
            inst = lines[i].strip().strip('} ;')
            out.append(f'layout(std140) uniform {block} {{ uvec4 _w[{(word + 3) // 4}]; }} {inst};')
            for name, ty, n, at in members:
                base = 'float' if ty.startswith('vec') or ty == 'float' else 'int' if ty.startswith('ivec') or ty == 'int' else 'uint'
                parts = []
                for k in range(n):
                    e = f'{inst}._w[{(at + k) // 4}].{"xyzw"[(at + k) % 4]}'
                    parts.append(f'uintBitsToFloat({e})' if base == 'float' else f'int({e})' if base == 'int' else e)
                scalar_members.append((f'{inst}.{name}', parts[0] if n == 1 else f'{ty}({", ".join(parts)})'))
            i += 1; continue
        m = re.match(r'layout\(set = \d+, binding = \d+, std140\) uniform (\w+)$', s)
        if m:
            out.append(f'layout(std140) uniform {m.group(1)}')
            i += 1
            while not lines[i].strip().startswith('}'):
                out.append(lines[i].replace('precise ', ''))
                i += 1
            out.append(lines[i]); i += 1; continue
        if re.match(r'layout\(set = \d+, binding = \d+\) uniform (texture2D \w+|sampler \w+\[\]);', s):
            i += 1; continue
        m = re.match(r'layout\(location = (\d+), component = 0\) in (?:precise )?(\w+) (\w+);', s)
        if m:
            loc, ty, name = int(m.group(1)), m.group(2), m.group(3)
            if loc not in HOST_VARYING:
                raise ValueError(f'{spv}: input at location {loc}')
            hty, hname = HOST_VARYING[loc]
            n, hn = int(ty[-1]) if ty.startswith('vec') else 1, int(hty[-1])
            expr = hname if ty == hty else (f'{hname}.{"xyzw"[:n]}' if n < hn else f'{ty}({hname}{", 0.0" * (n - hn)})')
            defines.append((name, expr, hty, hname))
            i += 1; continue
        m = re.match(r'layout\(location = 0, component = 0\) out (?:precise )?(\w+) (\w+);', s)
        if m:
            out.append(f'layout(location = 0) precise out {m.group(1)} {m.group(2)};'); i += 1; continue
        m = re.match(r'spirv_instruction\(set = "GLSL.std.450", id = (\d+)\) (\w+) (\w+)\(', s)
        if m:
            fid, ty, fname = int(m.group(1)), m.group(2), m.group(3)
            if fid == 81:
                out.append(f'{ty} {fname}({ty} x, {ty} a, {ty} b) {{ return min(max(x, a), b); }}')
            elif fid in NFUNC:
                out.append(f'{ty} {fname}({ty} a, {ty} b) {{ return {NFUNC[fid]}(a, b); }}')
            else:
                raise ValueError(f'{spv}: GLSL.std.450 instruction {fid}')
            i += 1; continue
        fm = re.match(r'(precise )?(\w+) (\w+)\((.*)\)$', s)
        if fm and fm.group(2) not in ('return',) and (fm.group(1) or 'precise ' in fm.group(4)):
            # GLSL takes precise on variables only, not on a function's result or parameters
            out.append(f'{fm.group(2)} {fm.group(3)}({fm.group(4).replace("precise ", "")})'); i += 1; continue
        if s == 'demote;':
            out.append(line.replace('demote;', 'discard;')); i += 1; continue   # HLSL discard (demote to helper)
        if re.match(r'uint _\d+ = uint\(push_data\.s\w+\);$', s):
            i += 1; continue   # a hoisted sampler-heap index; the sampler comes from the texture unit
        m = re.match(r'(?:uint16_t (_\d+) = push_data\.s\w+|uint (_\d+) = uint\((_\d+)\)|sampler (_\d+) = sampler_heap\[(_\d+)\]);$', s)
        if m and (m.group(1) or m.group(3) in heap_names or m.group(5) in heap_names):
            heap_names.add(m.group(1) or m.group(2) or m.group(4)); i += 1; continue
        # GLES has only dFdx/dFdy (coarse on this driver, as fxc's deriv_rt*_coarse asks)
        line = re.sub(r'\b(dFd[xy])Coarse\b', r'\1', line)
        def sampler(mt):
            samplers.add(mt.group(1)); return f'SPIRV_Cross_Combined{mt.group(1)}s'
        line = re.sub(r'sampler2D\((t\d+), (?:sampler_heap\[[^\]]*\]|_\d+)\)', sampler, line)
        if 'sampler_heap' in line or 'push_data' in line or 'uint16_t' in line:
            raise ValueError(f'{spv}: cannot rewrite: {s}')
        out.append(line)
        i += 1
    # DXVK's SPIR-V has no fast-math default: every float operation is exact. GLSL keeps
    # an operation exact only when its value reaches a precise variable, and Mesa splits
    # an fma that does not into a multiply and an add (sphere.fx's output, notes/28
    # round 18). So the output above, every float temporary SPIRV-Cross declares without
    # precise (branch and loop merges), and every float function result are made precise.
    ret, exact = None, []
    for line in out:
        head = re.match(r'(float|vec[234]|uint|int|bool|u?vec[234]|ivec[234]|bvec[234]|void) \w+\(.*\)$', line)
        if head:
            ret = head.group(1)
        decl = re.match(r'(\s+)(float|vec[234]) (_\w+)( = .*)?;$', line)
        back = re.match(r'(\s+)return (.+);$', line)
        if decl:
            line = f'{decl.group(1)}precise {decl.group(2)} {decl.group(3)}{decl.group(4) or ""};'
        elif back and ret in ('float', 'vec2', 'vec3', 'vec4') and not re.fullmatch(r'_\w+', back.group(2)):
            line = f'{back.group(1)}{{ precise {ret} _result = {back.group(2)}; return _result; }}'
        exact.append(line)
    out = exact
    if scalar_members:
        text = '\n'.join(out)
        for name, expr in sorted(scalar_members, key=lambda x: -len(x[0])):
            text = re.sub(re.escape(name) + r'\b', '(' + expr + ')', text)
        out = text.split('\n')
    head = ['#version 330']
    head += [f'uniform sampler2D SPIRV_Cross_Combined{t}s;' for t in sorted(samplers)]
    seen = set()
    for name, expr, hty, hname in defines:
        if hname not in seen:
            head.append(f'in {hty} {hname};'); seen.add(hname)
        head.append(f'#define {name} {expr}')
    return '\n'.join(head + out) + '\n'


def webgl(spv):
    """The same shader for WebGL 2 (ESSL 3.00), which has neither precise nor fma
    (tools/probe_gl_exact.hpp). SPIRV-Cross gives every SPIR-V result its own temporary
    (--force-temporary), so each statement is one operation; each float temporary's value
    passes through th175_x, which keeps the compiler from fusing or rewriting it together
    with the operations that use it, and fma becomes th175_fma, the integer fma that
    matches the GPU's. The browser host adds both definitions when it compiles it."""
    out = []
    for line in convert(spv, ('--force-temporary',)).split('\n'):
        if line == '#version 330':
            out += ['#version 300 es', 'precision highp float;', 'precision highp int;']; continue
        m = re.match(r'(\s*)precise (float|vec[234]) (\w+) = (.+);$', line)
        if m:
            line = f'{m.group(1)}{m.group(2)} {m.group(3)} = th175_x({m.group(4)});'
        m = re.match(r'(\s*)\{ precise (float|vec[234]) _result = (.+); return _result; \}$', line)
        if m:
            line = f'{m.group(1)}{{ {m.group(2)} _result = th175_x({m.group(3)}); return _result; }}'
        line = re.sub(r'\bfma\(', 'th175_fma(', line.replace('precise ', ''))
        out.append(line)
    return '\n'.join(out)


def build(out, cache):
    """Convert the mapped shaders (only those whose SPIR-V or this tool changed) and write
    out/cache.tsv: the host's map from cache with their entries pointing at the conversions."""
    mapping = json.loads((out / 'map.json').read_text())
    tool = Path(__file__).stat().st_mtime
    by_stem, missing = {}, []
    for fx, checksum in mapping.items():
        spv = out / 'spv' / f'fs.{checksum}.spv'
        if not spv.exists():
            missing.append(fx); continue
        target = out / (fx.replace('/', '_') + '.dxvk.frag')
        web = out / (fx.replace('/', '_') + '.webgl.frag')
        if not target.exists() or target.stat().st_mtime < max(spv.stat().st_mtime, tool):
            target.write_text(convert(spv))
        if not web.exists() or web.stat().st_mtime < max(spv.stat().st_mtime, tool):
            web.write_text(webgl(spv))
        by_stem[fx[:-3] if fx.endswith('.fx') else fx] = str(target)
    merged, replaced = [], 0
    for row in cache.read_text().splitlines():
        key, frag = row.rsplit('\t', 1)
        for stem, target in by_stem.items():
            if frag.endswith('/' + stem + '.gl330.frag'):
                frag = target; replaced += 1; break
        merged.append(f'{key}\t{frag}\n')
    (out / 'cache.tsv').write_text(''.join(merged))
    # The browser's map: only the shaders DXVK made (the rest it translates itself), as
    # their WebGL 2 versions (tools/run_web_oracle.mjs --shaders).
    (out / 'cache.webgl.tsv').write_text(''.join(
        f'{key}\t{frag[:-len(".dxvk.frag")]}.webgl.frag\n' for key, frag in (row.rstrip('\n').rsplit('\t', 1) for row in merged)
        if frag.endswith('.dxvk.frag')))
    return out / 'cache.tsv', len(by_stem), replaced, missing


def shader_map(ps_dir, host_log, dump, out, builtins):
    created = sorted(Path(ps_dir).glob('ps-*.dxbc'))
    original = [p.read_bytes()[4:20].hex() for p in created]
    host = re.findall(r'SHADER linked (\S+)', Path(host_log).read_text(errors='replace'))
    mapping = {}
    for i, path in enumerate(host):
        if builtins + i >= len(original):
            break
        ck = original[builtins + i]
        if mapping.setdefault(path, ck) != ck:
            sys.exit(f'{path}: compiled to two different shaders; the creation orders do not line up')
    out.mkdir(parents=True, exist_ok=True)
    (out / 'spv').mkdir(exist_ok=True)
    old = json.loads((out / 'map.json').read_text()) if (out / 'map.json').exists() else {}
    for path, ck in old.items():
        if mapping.setdefault(path, ck) != ck:
            sys.exit(f'{path}: maps to {ck} in the existing map and {mapping[path]} now')
    for ck in set(mapping.values()):
        spv = Path(dump) / f'fs.{ck}.spv'
        if spv.exists():
            (out / 'spv' / spv.name).write_bytes(spv.read_bytes())
    (out / 'map.json').write_text(json.dumps(dict(sorted(mapping.items())), indent=1) + '\n')
    print(f'{len(mapping)} shader files mapped ({len(host)} creations on the host, {len(original)} on the original)')


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest='cmd', required=True)
    m = sub.add_parser('map'); m.add_argument('ps_dir'); m.add_argument('host_log'); m.add_argument('dump')
    m.add_argument('out', type=Path, nargs='?', default=ROOT / 'work/dxvk-shaders'); m.add_argument('--builtins', type=int, default=4)
    b = sub.add_parser('build'); b.add_argument('out', type=Path, nargs='?', default=ROOT / 'work/dxvk-shaders')
    b.add_argument('--cache', type=Path, default=ROOT / 'work/entry-probe/shaders/cache.tsv')
    a = ap.parse_args()
    if a.cmd == 'build':
        path, made, replaced, missing = build(a.out, a.cache)
        print(f'{made} shaders from DXVK, {replaced} map entries replaced, missing SPIR-V: {missing}; {path}')
    else:
        shader_map(a.ps_dir, a.host_log, a.dump, a.out, a.builtins)


if __name__ == '__main__':
    main()
