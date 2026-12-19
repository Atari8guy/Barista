#!/usr/bin/env python3
"""Generates art.inc for BARISTA: mode 4/5 tiles, station maps, sprites, text.

Pixel letters for playfield art (ANTIC mode 4/5, 4 px per char, 2 bits/px):
  .  background (COLBK)    w  PF0 white
  b  PF1 brown             g  PF2 green (bits 11, normal char)
  r  PF3 red (bits 11, inverse char) - a char can't hold both g and r
"""

PIX = {'.': 0, 'w': 1, 'b': 2, 'g': 3, 'r': 3}

# ---------------------------------------------------------------- stations
# 16x16 px each -> 4 chars wide x 2 rows of ANTIC mode 5 (16 scanlines/row)
STATIONS = {
'cup': """
................
................
...wwwwwwwwww...
....wwwwwwww....
...wwwwwwwwww...
....wwwwwwww....
...wwwwwwwwww...
....wwwwwwww....
...wwwwwwwwww...
....wbbbbbbw....
...wwwwwwwwww...
....wwwwwwww....
....wwwwwwww....
gggggggggggggggg
g..............g
g..............g
""",
'esp': """
.wwwwwwwwwwwwww.
.wbbbbbbbbbbbbw.
.wwwwwwwwwwwwww.
.ww..........ww.
.ww..gggggg..ww.
.ww....gg....ww.
.ww....bb....ww.
.ww..........ww.
.ww....bb....ww.
.ww..........ww.
.ww...wwww...ww.
.ww...wbbw...ww.
.ww....ww....ww.
.wwwwwwwwwwwwww.
.wwwwwwwwwwwwww.
.bbbbbbbbbbbbbb.
""",
'milk': """
................
.....wwwwww.....
......wwww......
.....wwwwwww....
....wwwwwwwwww..
....wwwwwwww.ww.
....wggggggw..w.
....wggggggw.ww.
....wwwwwwwwww..
....wwwwwwww....
....wwwwwwww....
....wwwwwwww....
....wwwwwwww....
.....wwwwww.....
................
gggggggggggggggg
""",
'syrup': """
..www.....www...
....w.......w...
...www.....www..
....w.......w...
...rrr.....rrr..
..rrrrr...rrrrr.
..rrrrr...rrrrr.
..rwwwr...rwwwr.
..rwbwr...rwbwr.
..rwwwr...rwwwr.
..rrrrr...rrrrr.
..rrrrr...rrrrr.
..rrrrr...rrrrr.
..rrrrr...rrrrr.
................
bbbbbbbbbbbbbbbb
""",
'serve': """
................
................
.......ww.......
......wwww......
................
.....wwwwww.....
....wwwwwwww....
...wwwwwwwwww...
...wwwwwwwwww...
..wwwwwwwwwwww..
..bbbbbbbbbbbb..
................
................
gggggggggggggggg
gwwggwwggwwggwwg
gggggggggggggggg
""",
}
STATION_ORDER = ['cup', 'esp', 'milk', 'syrup', 'serve']

# ---------------------------------------------------------------- single tiles
TILES = {
'blobE': ["....", ".bb.", "bbbb", "bbbb", "bbbb", "bbbb", ".bb.", "...."],
'blobM': ["....", ".ww.", "wwww", "wwww", "wwww", "wwww", ".ww.", "...."],
'blobS': ["....", ".rr.", "rrrr", "rrrr", "rrrr", "rrrr", ".rr.", "...."],
'ticket': ["wwww", "wbbw", "wwww", "wbbw", "wwww", "wbbw", "wwww", "...."],
'bar':   ["....", "gggg", "gggg", "gggg", "gggg", "gggg", "....", "...."],
'counter': ["wwww", "bbbb", "bbbb", "bbbb", "bbbb", "bbbb", "bbbb", "b.b."],
'floor': ["bbbb", "bbbb", "bbbb", "bbbb", "bbbb", "bbbb", "bbbb", "bbbb"],
'cupL':  ["....", "wwww", "wwww", "wwww", "wwww", "wwww", ".www", "...."],
'cupR':  ["....", "ww..", "wwww", "ww.w", "ww.w", "wwww", "w...", "...."],
}

# ---------------------------------------------------------------- sprites
# barista: 8 px wide (double width), 17 rows (double-line PMG)
# s = skin (P0), a = apron (P1), h = hair/trousers/shoes (P3)
BARISTA = [
"""
..hhhh..
.hhhhhh.
.hssssh.
.shsshs.
..ssss..
...ss...
.aaaaaa.
saaaaaas
saaaaaas
saaaaaas
s.aaaa.s
..aaaa..
..aaaa..
..hhhh..
..h..h..
..h..h..
.hh..hh.
""",
"""
..hhhh..
.hhhhhh.
.hssssh.
.shsshs.
..ssss..
...ss...
.aaaaaa.
saaaaaas
saaaaaas
saaaaaas
s.aaaa.s
..aaaa..
..aaaa..
..hhhh..
.h....h.
h......h
hh....hh
""",
]
CUP_SPR = """
######..
#####.#.
#####.#.
######..
.####...
"""

# ---------------------------------------------------------------- text
# mode 6/7 colour: 0=PF0 white 1=PF1 brown 2=PF2 green 3=PF3 red
def text(s, col=0, cols=None):
    s = s.ljust(20)[:20] if cols is None else s
    out = []
    for i, ch in enumerate(s):
        c = ord(ch)
        if ch == '$':           # heart glyph lives in char 4
            code = 4
        else:
            code = c - 32 if 32 <= c < 96 else 0
        cc = int(cols[i]) if cols else col
        out.append(code | (cc << 6))
    assert len(out) == 20, s
    return out

def center(s):
    pad = (20 - len(s)) // 2
    return (' ' * pad + s).ljust(20)

TITLE  = text("   B A R I S T A    ", cols="00033221133221100000")
STATUS = text("SERVED:000 LIVES:$$$", cols="11111110001111113333")
LABELS = text("CUPSESPRMILKSYRPSERV", cols="00001111000033332222")
MESSAGES = [
    ('MSG_START',   "PRESS FIRE TO START", 2),
    ('MSG_GOOD',    "ORDER UP!",           2),
    ('MSG_WRONG',   "WRONG ORDER!",        3),
    ('MSG_EXPIRED', "TOO SLOW!",           3),
    ('MSG_OVER',    "YOU'RE FIRED!",       3),
    ('MSG_BEG1',    "PRESS FIRE TO BEG",   0),
    ('MSG_BEG2',    "TO BE HIRED AGAIN",   0),
    ('MSG_NOCUP',   "GRAB A CUP FIRST",    0),
    ('MSG_EMPTY',   "THE CUP IS EMPTY",    0),
    ('MSG_FULL',    "THE CUP IS FULL",     0),
    ('MSG_TOSS',    "CUP TOSSED",          0),
]

HEART = [0b00000000, 0b01101100, 0b11111110, 0b11111110,
         0b01111100, 0b00111000, 0b00010000, 0b00000000]

# ---------------------------------------------------------------- build tiles
tile_bytes = []      # list of 8-byte tuples, index -> code 64+i
tile_index = {}

def tile_code(rows):
    """rows: 8 strings of 4 px. Returns screen byte (with inverse bit)."""
    s = ''.join(rows)
    has_r, has_g = 'r' in s, 'g' in s
    assert not (has_r and has_g), "tile mixes red and green: %r" % rows
    data = []
    for r in rows:
        assert len(r) == 4, r
        v = 0
        for p in r:
            v = (v << 2) | PIX[p]
        data.append(v)
    data = tuple(data)
    if not any(data):
        return 0                      # ROM space char is blank
    if data not in tile_index:
        tile_index[data] = len(tile_bytes)
        tile_bytes.append(data)
    code = 64 + tile_index[data]
    return code | (0x80 if has_r else 0)

consts = {}
for name, rows in TILES.items():
    consts['T_' + name.upper()] = tile_code(rows)

st_map = []
for name in STATION_ORDER:
    lines = STATIONS[name].strip().split('\n')
    assert len(lines) == 16 and all(len(l) == 16 for l in lines), name
    for crow in range(2):
        for ccol in range(4):
            rows = [lines[crow * 8 + y][ccol * 4: ccol * 4 + 4] for y in range(8)]
            st_map.append(tile_code(rows))

assert len(tile_bytes) <= 64, "too many tiles: %d" % len(tile_bytes)

# ---------------------------------------------------------------- sprites
def sprite_layers(art, letter):
    rows = art.strip().split('\n')
    out = []
    for r in rows:
        assert len(r) == 8
        v = 0
        for p in r:
            v = (v << 1) | (1 if p == letter else 0)
        out.append(v)
    return out

spr = {k: [] for k in 'sah'}
for frame in BARISTA:
    assert len(frame.strip().split('\n')) == 17
    for k in 'sah':
        spr[k] += sprite_layers(frame, k)
cup = sprite_layers(CUP_SPR, '#')

# ---------------------------------------------------------------- emit
def bytes_line(vals):
    return '\n'.join('    .byte ' + ','.join('$%02X' % v for v in vals[i:i + 16])
                     for i in range(0, len(vals), 16))

o = []
o.append('; generated by gen_art.py - do not edit')
for k, v in consts.items():
    o.append('%s = $%02X' % (k, v))
for i, (name, _, _) in enumerate(MESSAGES):
    o.append('%s = %d' % (name, i))
o.append('NUM_TILES = %d' % len(tile_bytes))
o.append('')
o.append('.segment "RODATA"')
o.append('st_map:');      o.append(bytes_line(st_map))
o.append('spr_p0:');      o.append(bytes_line(spr['s']))
o.append('spr_p1:');      o.append(bytes_line(spr['a']))
o.append('spr_p3:');      o.append(bytes_line(spr['h']))
o.append('cup_spr:');     o.append(bytes_line(cup))
o.append('CUP_SPR_LEN = %d' % len(cup))
o.append('heart:');       o.append(bytes_line(HEART))
o.append('title_text:');  o.append(bytes_line(TITLE))
o.append('status_text:'); o.append(bytes_line(STATUS))
o.append('label_text:');  o.append(bytes_line(LABELS))
for name, s, col in MESSAGES:
    o.append('txt_%s:' % name.lower())
    o.append(bytes_line(text(center(s), col)))
o.append('msg_lo:')
o.append('    .byte ' + ','.join('<txt_%s' % n.lower() for n, _, _ in MESSAGES))
o.append('msg_hi:')
o.append('    .byte ' + ','.join('>txt_%s' % n.lower() for n, _, _ in MESSAGES))
o.append('')
o.append('.segment "CHARSET"')
o.append('    .res 512          ; chars 0-63 copied from ROM at startup')
o.append('tiles:')
flat = [b for t in tile_bytes for b in t]
o.append(bytes_line(flat))

open('art.inc', 'w').write('\n'.join(o) + '\n')
print('tiles used: %d of 64' % len(tile_bytes))
print(consts)
