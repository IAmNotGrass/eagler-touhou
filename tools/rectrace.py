#!/usr/bin/env python3
"""Decode, summarise and compare th175rec traces (work/oracle/runs/*/trace.bin).

Format: "TH175REC" + u32 version, then records of u8 tag + payload (little endian).
  1 FRAME        u32 frame
  2 MODULE       u8 idx, u32 base, u32 size, str name
  3 NATIVE_DEF   u16 id, u8 module, u32 rva, str name
  4 EXPORT       u16 export
  5 EXPORT_DEF   u16 export, u8 module, str name
  6 NCALL        u16 native, u8 depth, u8 nargs, value*nargs
  7 NRET         u16 native, i32 result, [value if result == 1]
  8 SET          u8 kind (0 set, 1 rawset, 2 newslot, 3 arrayappend), u8 depth,
                 value target, [value key unless arrayappend], value
  9 CALL         u8 depth, value closure, u8 nparams, value*nparams
 10 CALLRET      i32 result, u8 has_value, [value]
 11 WAKE         u8 resumed, [value]
 12 WAKERET      i32 result
 13 TIME         u8 func, u8 thread, u8 module, u64 value
 14 INPUT        u8 func, u8 thread, u8 module, u32 arg, u32 result
 15 THREAD       u32 tid, u8 module, u32 start, u8 caller module
 16 NOTE         str
 17 BLOB         u8 func, u16 len, bytes
 18 THREAD_INDEX u8 index, u32 tid (first time a thread reads the environment)
str = u16 length + bytes. value = u8 kind + payload:
  0 null | 1 int i32 | 2 float u32 bits | 3 bool u8 | 4 string str | 5 ref u32 type, u32 id | 6 other u32 type

Script-visible records (natives, writes, closure calls, wakeups, frames) form
the comparison stream; TIME/INPUT/THREAD are environment and are reported
separately."""
import argparse
import collections
import json
import struct
import sys
from pathlib import Path

FUNCS = ['QPC', 'QPF', 'GetTickCount', 'GetTickCount64', 'GetSystemTimeAsFileTime',
         'GetSystemTimePreciseAsFileTime', 'GetLocalTime', 'GetSystemTime', 'timeGetTime',
         'GetAsyncKeyState', 'GetKeyState', 'GetForegroundWindow', 'GetCursorPos',
         'GetCursorInfo', 'XInputGetState', 'CreateThread']
SET_KINDS = ['set', 'rawset', 'newslot', 'append']
REF_TYPES = {0x20: 'table', 0x40: 'array', 0x80: 'userdata', 0x100: 'closure', 0x200: 'native',
             0x400: 'generator', 0x800: 'userpointer', 0x1000: 'thread', 0x2000: 'funcproto',
             0x4000: 'class', 0x8000: 'instance', 0x10000: 'weakref', 0x20000: 'outer'}


class Reader:
    def __init__(self, data):
        self.d, self.p = data, 0

    def take(self, fmt):
        v = struct.unpack_from(fmt, self.d, self.p)
        self.p += struct.calcsize(fmt)
        return v if len(v) > 1 else v[0]

    def s(self):
        n = self.take('<H')
        b = self.d[self.p:self.p + n]
        self.p += n
        return b.decode('utf-8', 'replace')

    def value(self):
        k = self.take('<B')
        if k == 0:
            return None
        if k == 1:
            return self.take('<i')
        if k == 2:
            bits = self.take('<I')
            return {'f': struct.unpack('<f', struct.pack('<I', bits))[0], 'bits': bits}
        if k == 3:
            return bool(self.take('<B'))
        if k == 4:
            return self.s()
        if k == 5:
            ty, oid = self.take('<II')
            return {'ref': REF_TYPES.get(ty, hex(ty)), 'id': oid}
        return {'other': hex(self.take('<I'))}


def records(path):
    data = Path(path).read_bytes()
    if data[:8] != b'TH175REC':
        raise SystemExit(f'{path}: not a th175rec trace')
    r = Reader(data)
    r.p = 12
    modules, natives, exports = {}, {}, {}
    frame = 0
    while r.p < len(data):
        start = r.p
        try:
            tag = r.take('<B')
            if tag == 1:
                frame = r.take('<I')
                yield {'t': 'frame', 'frame': frame}
            elif tag == 2:
                idx, base, size = r.take('<BII')
                modules[idx] = r.s()
                yield {'t': 'module', 'idx': idx, 'name': modules[idx], 'size': size}
            elif tag == 3:
                nid, mod, rva = r.take('<HBI')
                name = r.s()
                natives[nid] = f'{name or "?"}@{modules.get(mod, mod)}+{rva:#x}'
                yield {'t': 'native_def', 'id': nid, 'name': natives[nid]}
            elif tag == 4:
                e = r.take('<H')
                yield {'t': 'export', 'frame': frame, 'name': exports.get(e, e)}
            elif tag == 5:
                e, mod = r.take('<HB')
                exports[e] = f'{modules.get(mod, mod)}:{r.s()}'
                yield {'t': 'export_def', 'id': e, 'name': exports[e]}
            elif tag == 6:
                nid, dep, n = r.take('<HBB')
                yield {'t': 'ncall', 'frame': frame, 'native': natives.get(nid, nid), 'depth': dep,
                       'args': [r.value() for _ in range(min(n, 32))]}
            elif tag == 7:
                nid, res = r.take('<Hi')
                yield {'t': 'nret', 'frame': frame, 'native': natives.get(nid, nid), 'r': res,
                       'value': r.value() if res == 1 else None}
            elif tag == 8:
                kind, dep = r.take('<BB')
                target = r.value()
                key = r.value() if kind != 3 else None
                yield {'t': 'set', 'frame': frame, 'kind': SET_KINDS[kind], 'depth': dep,
                       'target': target, 'key': key, 'value': r.value()}
            elif tag == 9:
                dep = r.take('<B')
                clo = r.value()
                n = r.take('<B')
                yield {'t': 'call', 'frame': frame, 'depth': dep, 'closure': clo,
                       'args': [r.value() for _ in range(min(n, 32))]}
            elif tag == 10:
                res, has = r.take('<iB')
                yield {'t': 'callret', 'frame': frame, 'r': res, 'value': r.value() if has else None}
            elif tag == 11:
                resumed = r.take('<B')
                yield {'t': 'wake', 'frame': frame, 'value': r.value() if resumed else None}
            elif tag == 12:
                yield {'t': 'wakeret', 'frame': frame, 'r': r.take('<i')}
            elif tag == 13:
                f, th, mod, v = r.take('<BBBQ')
                yield {'t': 'time', 'frame': frame, 'func': FUNCS[f], 'thread': th,
                       'module': modules.get(mod, mod), 'value': v}
            elif tag == 14:
                f, th, mod, arg, res = r.take('<BBBII')
                yield {'t': 'input', 'frame': frame, 'func': FUNCS[f], 'thread': th,
                       'module': modules.get(mod, mod), 'arg': arg, 'result': res}
            elif tag == 15:
                tid, mod, fn, caller = r.take('<IBIB')
                yield {'t': 'thread', 'frame': frame, 'tid': tid, 'module': modules.get(mod, mod),
                       'start': fn, 'caller': modules.get(caller, caller)}
            elif tag == 16:
                yield {'t': 'note', 'frame': frame, 'text': r.s()}
            elif tag == 17:
                f, n = r.take('<BH')
                b = r.d[r.p:r.p + n]
                r.p += n
                yield {'t': 'blob', 'frame': frame, 'func': FUNCS[f], 'hex': b.hex()}
            elif tag == 18:
                idx, tid = r.take('<BI')
                yield {'t': 'thread_index', 'frame': frame, 'index': idx, 'tid': tid}
            else:
                raise ValueError(f'unknown tag {tag}')
        except (struct.error, ValueError, IndexError) as exc:
            yield {'t': 'truncated', 'offset': start, 'error': str(exc)}
            return


SCRIPT = {'frame', 'ncall', 'nret', 'set', 'call', 'callret', 'wake', 'wakeret'}


def summary(path):
    counts = collections.Counter()
    native_calls = collections.Counter()
    env = collections.Counter()
    frames = 0
    for rec in records(path):
        counts[rec['t']] += 1
        if rec['t'] == 'frame':
            frames = rec['frame']
        elif rec['t'] == 'ncall':
            native_calls[rec['native']] += 1
        elif rec['t'] in ('time', 'input'):
            env[(rec['func'], rec['module'], rec['thread'])] += 1
    print(f'{path}: {frames} frames')
    for k, v in counts.most_common():
        print(f'  {k:12s} {v}')
    print('top natives:')
    for k, v in native_calls.most_common(25):
        print(f'  {v:8d} {k}')
    print('environment reads (func, module, thread):')
    for k, v in env.most_common(30):
        print(f'  {v:8d} {k}')


# Natives whose integer result is a heap pointer used as an opaque handle.
HANDLE_NATIVES = {'_vspace_regist'}


class Canon:
    """Rename object ids and pointer handles by first appearance, so streams
    from different processes (or the port) compare by structure."""

    def __init__(self, port=False):
        self.refs, self.handles = {}, {}
        self.next_ref = self.next_handle = 0
        # Port mode: natives are matched by name (the original's names carry
        # @module+rva, the host's do not) and native closures in values are
        # named by the slot they were registered under.
        self.port = port
        self.native_names = {}

    def learn(self, rec):
        v, k = rec.get('value'), rec.get('key')
        if rec['t'] == 'set' and isinstance(v, dict) and v.get('ref') == 'native' and isinstance(k, str):
            self.native_names[v['id']] = k

    def fresh_ref(self, raw):
        self.next_ref += 1
        self.refs[raw] = self.next_ref

    def value(self, v):
        if isinstance(v, dict) and 'ref' in v:
            if self.port and v['ref'] == 'native' and v['id'] in self.native_names:
                return {'native': self.native_names[v['id']]}
            if v['id'] not in self.refs:
                self.fresh_ref(v['id'])
            return {'ref': v['ref'], 'id': self.refs[v['id']]}
        if isinstance(v, int) and not isinstance(v, bool) and v in self.handles:
            return {'handle': self.handles[v]}
        return v

    def record(self, rec):
        rec = dict(rec)
        self.learn(rec)
        if self.port and 'native' in rec:
            rec['native'] = str(rec['native']).split('@')[0]
        # Returning 0 and returning 1 with null are the same to the script.
        if self.port and rec['t'] == 'nret' and rec['r'] == 1 and rec['value'] is None:
            rec['r'] = 0
        if rec['t'] == 'nret' and str(rec['native']).split('@')[0] in HANDLE_NATIVES and isinstance(rec['value'], int):
            self.next_handle += 1
            self.handles[rec['value']] = self.next_handle  # a new lifetime even if the value repeats
        # Native objects behind userpointers are freed by the kernel allocator,
        # which the recorder cannot see; storing one into a new slot starts a lifetime.
        v = rec.get('value')
        if rec['t'] == 'set' and rec['kind'] == 'newslot' and isinstance(v, dict) and v.get('ref') == 'userpointer':
            self.fresh_ref(v['id'])
        for key in ('value', 'target', 'key', 'closure'):
            if key in rec:
                rec[key] = self.value(rec[key])
        if 'args' in rec:
            rec['args'] = [self.value(a) for a in rec['args']]
        return rec


def script_stream(path, until=None, port=False):
    """Script-visible records, canonicalised. In port mode the plugin/host
    initialisation before the first script execution (first depth-0 call:
    boot.nut) is skipped, since registration order differs between the
    original's plugins and the host; it is still read to learn native names."""
    canon = Canon(port)
    started = not port
    for rec in records(path):
        if rec['t'] not in SCRIPT:
            continue
        if until and rec.get('frame', 0) > until:
            return
        if not started:
            if rec['t'] == 'call' and rec['depth'] == 0:
                started = True
            else:
                canon.learn(rec)
                continue
        # Registering natives and declaring class members is setup, not
        # behaviour: the host may build classes lazily where the original
        # plugins built them at init.
        if port and rec['t'] == 'set' and ((isinstance(rec.get('value'), dict) and rec['value'].get('ref') == 'native')
                                            or (isinstance(rec.get('target'), dict) and rec['target'].get('ref') == 'class')):
            canon.learn(rec)
            continue
        yield canon.record(rec)


def take_call_run(first, it):
    """Consume a run of consecutive calls to first's native (each ncall up to its
    nret at the same depth). Returns (sorted call texts, next record)."""
    native, depth, run, cur = first['native'], first['depth'], [], first
    while cur is not None and cur['t'] == 'ncall' and cur['native'] == native and cur['depth'] == depth:
        call = [json.dumps(cur, sort_keys=True)]
        while True:
            nxt = next(it, None)
            if nxt is None:
                break
            call.append(json.dumps(nxt, sort_keys=True))
            if nxt['t'] == 'nret' and nxt['native'] == native and len(call) and nxt.get('frame') == cur.get('frame'):
                break
        run.append('\n'.join(call))
        cur = next(it, None)
    return sorted(run), cur


def close(x, y, ulps, misses):
    """Structural equality, allowing floats `ulps` apart (counted in misses)."""
    if isinstance(x, dict) and isinstance(y, dict):
        if 'bits' in x and 'bits' in y:
            if x['bits'] == y['bits']:
                return True
            bx, by = x['bits'], y['bits']
            if ulps and (bx ^ by) >> 31 == 0 and abs(bx - by) <= ulps:
                misses[0] += 1
                return True
            return False
        return x.keys() == y.keys() and all(close(x[k], y[k], ulps, misses) for k in x)
    if isinstance(x, list) and isinstance(y, list):
        return len(x) == len(y) and all(close(i, j, ulps, misses) for i, j in zip(x, y))
    return x == y


def compare(a, b, until=None, context=6, port=False, ulps=0):
    sa, sb = script_stream(a, until, port), script_stream(b, until, port)
    history = collections.deque(maxlen=context)
    n = reordered = 0
    misses = [0]
    reordered_by = collections.Counter()
    ra, rb = next(sa, None), next(sb, None)
    while ra is not None and rb is not None:
        # Port mode: a run of calls to one native that differs only in order
        # (e.g. iterating a table whose order follows heap addresses) is accepted.
        if ra != rb and close(ra, rb, ulps, misses):
            ra = rb
        if port and ra != rb and ra['t'] == rb['t'] == 'ncall' and ra['native'] == rb['native']:
            run_a, next_a = take_call_run(ra, sa)
            run_b, next_b = take_call_run(rb, sb)
            if run_a == run_b:
                reordered += 1
                reordered_by[ra['native']] += 1
                n += 2 * len(run_a)
                ra, rb = next_a, next_b
                continue
            print(f'calls to {ra["native"]} differ beyond order at script record {n} (frame {ra.get("frame")})')
            for x, y in zip(run_a, run_b):
                if x != y:
                    print(' A:', x[:600]); print(' B:', y[:600]); break
            else:
                print(f' run lengths {len(run_a)} vs {len(run_b)}')
            return 1
        if ra != rb:
            print(f'first divergence at script record {n} (frame {ra.get("frame")} vs {rb.get("frame")})')
            for h in history:
                print('   ', json.dumps(h, ensure_ascii=False))
            print(' A:', json.dumps(ra, ensure_ascii=False))
            print(' B:', json.dumps(rb, ensure_ascii=False))
            if reordered or misses[0]:
                print(f'({reordered} call runs matched only after reordering, {misses[0]} floats within {ulps} ulp)')
            if reordered_by:
                print('reordered runs by native:', dict(reordered_by.most_common()))
            return 1
        history.append(ra)
        n += 1
        ra, rb = next(sa, None), next(sb, None)
    note = f' ({reordered} call runs matched only after reordering, {misses[0]} floats within {ulps} ulp)' if reordered or misses[0] else ''
    if ra is not None or rb is not None:
        print(f'streams agree for {n} records{note}, then one ends: A={ra} B={rb}')
        return 1
    print(f'identical: {n} script records{note}')
    return 0


# Natives whose recorded results a replay feeds back: the audio clock and liquid
# queries (both sides), and vspace queries the port does not implement yet
# (port only; the recorder ignores stream names it does not know).
STREAM_NATIVES = {'_audio_get_position', '_audio_get_freqamount', '_audio_get_looptimes',
                  '_liquid_hitcount', '_liquid_hittest', '_liquid_get_dynamiccount', '_liquid_get_staticcount',
                  '_liquid_kill', '_vspace_lookup_collisions', '_vspace_direction_test'}


def runs(frames):
    """Consecutive frame runs as (start, length)."""
    out, start, prev = [], None, None
    for f in sorted(frames):
        if prev is not None and f == prev + 1:
            prev = f
            continue
        if start is not None:
            out.append((start, prev - start + 1))
        start = prev = f
    if start is not None:
        out.append((start, prev - start + 1))
    return out


def input_script(path):
    """Turn the environment reads of a recorded run into a synthetic input
    script for run_recorder.py --input: keyboard runs and controller-0 states."""
    held = collections.defaultdict(set)   # vk -> frames held
    pads = {}
    last_xinput = None
    unfocused = set()   # frames where input.avs saw another foreground window
    stream = []         # audio-clock results in call order
    for rec in records(path):
        if rec['t'] == 'nret' and rec['native'].split('@')[0] in STREAM_NATIVES and rec['r'] == 1:
            v = rec['value']
            if isinstance(v, dict) and 'bits' in v:
                stream.append(f"S {rec['native'].split('@')[0]} f {v['bits']:08x}")
            elif isinstance(v, bool):
                stream.append(f"S {rec['native'].split('@')[0]} b {int(v)}")
            elif isinstance(v, int):
                stream.append(f"S {rec['native'].split('@')[0]} i {v}")
        elif rec['t'] == 'input':
            if rec['func'] == 'GetForegroundWindow' and rec['module'] == 'input.avs' and not rec['result']:
                unfocused.add(rec['frame'])
            if rec['func'] in ('GetAsyncKeyState', 'GetKeyState') and rec['result'] & 0x8000 and rec['frame'] not in unfocused:
                held[rec['arg'] & 0xFF].add(rec['frame'])
            last_xinput = rec if rec['func'] == 'XInputGetState' else None
        elif rec['t'] == 'blob' and rec['func'] == 'XInputGetState' and last_xinput and last_xinput['arg'] == 0:
            pads.setdefault(last_xinput['frame'], rec['hex'])
    events = [(f, f'0x{vk:02x}', n) for vk, frames in held.items() for f, n in runs(frames)]
    events += [(f, 'UNFOCUS', n) for f, n in runs(unfocused)]
    lines = [f'# from {path}'] + [f'{f} {key} {n}' for f, key, n in sorted(events)]
    lines += [f'{f} PAD {pads[f]}' for f in sorted(pads)]
    lines += stream
    return '\n'.join(lines) + '\n'


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest='cmd', required=True)
    s = sub.add_parser('summary'); s.add_argument('trace')
    d = sub.add_parser('dump'); d.add_argument('trace'); d.add_argument('--types', default='')
    d.add_argument('--frames', default='', help='a-b inclusive')
    c = sub.add_parser('compare'); c.add_argument('a'); c.add_argument('b'); c.add_argument('--until', type=int)
    c.add_argument('--port', action='store_true', help='B is a port/host trace: match natives by name, start at boot')
    c.add_argument('--context', type=int, default=6)
    c.add_argument('--ulps', type=int, default=0, help='accept floats this many ulps apart (counted); libm differences')
    k = sub.add_parser('input', help='write a replay input script from a recorded trace')
    k.add_argument('trace'); k.add_argument('out')
    args = ap.parse_args()
    if args.cmd == 'summary':
        summary(args.trace)
    elif args.cmd == 'dump':
        types = set(args.types.split(',')) if args.types else None
        lo, hi = (int(x) for x in args.frames.split('-')) if args.frames else (0, 1 << 32)
        for rec in records(args.trace):
            if types and rec['t'] not in types:
                continue
            if not lo <= rec.get('frame', 0) <= hi:
                continue
            print(json.dumps(rec, ensure_ascii=False))
    elif args.cmd == 'input':
        Path(args.out).write_text(input_script(args.trace))
        print(f'wrote {args.out}')
    else:
        sys.exit(compare(args.a, args.b, args.until, args.context, args.port, args.ulps))


if __name__ == '__main__':
    main()
