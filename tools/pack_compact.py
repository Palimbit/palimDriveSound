#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Tables of palim_drive_sound_compact from those of palim_drive_sound_pcm.

    python tools/pack_compact.py [--check]

assets/compact35.hex: the 3.5-inch set; assets/compact525.hex: the 5.25-inch
set; both with the hard disk seek. The samples do not change."""
import sys
from pathlib import Path

ASSETS = Path(__file__).resolve().parents[1] / 'assets'


def table(name, bits, count):
    v = [int(x, 16) & (1 << bits) - 1 for x in (ASSETS / name).read_text().split()]
    assert len(v) == count, name
    return v


def pack(step, motor):
    burst = table(step, 7, 512) + table('hd.hex', 7, 256)
    m = table(motor, 3, 1024)
    words = [(m[n] & 3) << 7 | burst[n] for n in range(768)]
    words += [m[768 + k] << 6 | (m[512 + k] >> 2) << 5 | (m[256 + k] >> 2) << 4 | (m[k] >> 2) << 3 for k in range(256)]
    return ''.join(f'{w:03x}\n' for w in words)


bad = 0
for out, step, motor in (('compact35.hex', 'floppy35.hex', 'motor35.hex'), ('compact525.hex', 'floppy.hex', 'motor.hex')):
    text = pack(step, motor)
    if '--check' in sys.argv:
        bad |= (ASSETS / out).read_text() != text
    else:
        (ASSETS / out).write_text(text, newline='\n')
sys.exit('a compact table is not up to date' if bad else 0)
