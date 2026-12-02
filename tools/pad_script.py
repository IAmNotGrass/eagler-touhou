#!/usr/bin/env python3
"""Turn a keyboard input script into one played on an XInput controller.

    python3 -I tools/pad_script.py IN.txt OUT.txt --saves DIR [--frames N] [--slot S]
        [--keep VK,...] [--extra FILE]

Keys bound in the save's system.dat (config.nut: key[8] for the keyboard, pad[8]
for controller 1, as UP, DOWN, LEFT, RIGHT, BUTTON0-3) become the controller
input bound to the same action; other keys stay keyboard lines. The output has
a PAD line (slot 0) or PADn line for every frame 0..N-1, so the controller is
connected for the whole run (tools/run_recorder.py --input and the port host
read a frame without a line as not connected).

--keep leaves the listed keys on the keyboard. --extra adds controller input:
lines "<frame> <hold> <name> <value>", name a button (A B X Y LB RB LS RS BACK
START UP DOWN LEFT RIGHT, value 1) or an axis (LT RT 0..255, LX LY RX RY
-32768..32767; LY and RY point up), held for <hold> frames; or
"<frame> DISCONNECT <frames>" to leave the slot unplugged for a while.
"""
import argparse
import struct
from pathlib import Path

BUTTONS = {'UP': 0, 'DOWN': 1, 'LEFT': 2, 'RIGHT': 3, 'START': 4, 'BACK': 5, 'LS': 6, 'RS': 7,
           'LB': 8, 'RB': 9, 'A': 12, 'B': 13, 'X': 14, 'Y': 15}
AXES = ['LT', 'RT', 'LX', 'LY', 'RX', 'RY']
# input.avs XInput codes (012f3840) for the D-pad and buttons.
CODE_BITS = {0: 3, 1: 2, 2: 1, 3: 0, 0x10: 12, 0x11: 13, 0x12: 14, 0x13: 15, 0x14: 8, 0x15: 9,
             0x16: 6, 0x17: 7, 0x18: 5, 0x19: 4}


def config(saves):
    v = struct.unpack('<52i', (Path(saves) / 'system.dat').read_bytes()[:208])
    return v[4:12], v[12:20]


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('input')
    ap.add_argument('output')
    ap.add_argument('--saves', required=True)
    ap.add_argument('--frames', type=int)
    ap.add_argument('--slot', type=int, default=0)
    ap.add_argument('--keep', default='')
    ap.add_argument('--extra')
    a = ap.parse_args()
    pad, key = config(a.saves)
    keep = {int(k, 0) for k in a.keep.split(',') if k}
    bit_of = {}
    for i, vk in enumerate(key):
        code = pad[i]
        if code >> 8 == 1 + a.slot and (code & 0xff) in CODE_BITS and vk not in keep:
            bit_of[vk] = CODE_BITS[code & 0xff]
    events, out, last = [], [], 0
    for line in Path(a.input).read_text().splitlines():
        f = line.split()
        if not f or f[0].startswith('#') or not f[0].isdigit() or len(f) < 2:
            out.append(line)
            continue
        frame, hold = int(f[0]), int(f[2]) if len(f) > 2 else 2
        vk = int(f[1], 0) if f[1].startswith('0x') else None
        if vk in bit_of:
            events.append((frame, hold, 'bit', bit_of[vk]))
        else:
            out.append(line)
        last = max(last, frame + hold)
    unplugged = []
    if a.extra:
        for line in Path(a.extra).read_text().splitlines():
            f = line.split()
            if not f or f[0].startswith('#'):
                continue
            if f[1] == 'DISCONNECT':
                unplugged.append((int(f[0]), int(f[2])))
                continue
            frame, hold, name, value = int(f[0]), int(f[1]), f[2], int(f[3])
            events.append((frame, hold, 'bit', BUTTONS[name]) if name in BUTTONS else (frame, hold, name, value))
            last = max(last, frame + hold)
    frames = a.frames or last + 60
    tag = 'PAD' if a.slot == 0 else f'PAD{a.slot}'
    packet = 0
    previous = None
    lines = []
    for frame in range(frames):
        if any(s <= frame < s + n for s, n in unplugged):
            previous = None
            continue
        buttons, axes = 0, dict.fromkeys(AXES, 0)
        for start, hold, kind, value in events:
            if start <= frame < start + hold:
                if kind == 'bit':
                    buttons |= 1 << value
                else:
                    axes[kind] = value
        state = (buttons, axes['LT'], axes['RT'], axes['LX'], axes['LY'], axes['RX'], axes['RY'])
        if state != previous:
            packet += 1
            previous = state
        raw = struct.pack('<IHBBhhhh', packet, *state)
        lines.append(f'{frame} {tag} {raw.hex()}')
    Path(a.output).write_text('\n'.join(out + lines) + '\n')
    print(f'{len(events)} controller events, {len(lines)} controller frames, bound keys {sorted(hex(k) for k in bit_of)}')


if __name__ == '__main__':
    main()
