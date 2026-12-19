#!/bin/sh
# Builds BARISTA.XEX (needs cc65's ca65/ld65 and python3)
set -e
python3 gen_art.py
ca65 -o barista.o barista.s
ld65 -C barista.cfg -o barista.bin -m barista.map barista.o
python3 - <<'EOF'
data = open('barista.bin', 'rb').read()
start, end, run = 0x2000, 0x2000 + len(data) - 1, 0x2000
xex = bytes([0xFF, 0xFF, start & 255, start >> 8, end & 255, end >> 8]) + data
xex += bytes([0xE0, 0x02, 0xE1, 0x02, run & 255, run >> 8])
open('BARISTA.XEX', 'wb').write(xex)
print('BARISTA.XEX: $%04X-$%04X, %d bytes' % (start, end, len(xex)))
EOF
