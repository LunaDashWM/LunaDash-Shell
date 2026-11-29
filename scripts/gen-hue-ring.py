#!/usr/bin/env python3
"""Draws assets/hue-ring.png, the ring of hues of components/colour-wheel.slint: red on the
right, then counterclockwise. A picture, since renderers start Slint's conic gradients at
different angles, and the handles have to match the colours."""
import colorsys
import math
import pathlib
import struct
import zlib

SIZE = 512
# The ring's thickness over the wheel's size; ColourWheel has the same.
THICKNESS = 0.155

outer = SIZE / 2
inner = outer - THICKNESS * SIZE
rows = bytearray()
for y in range(SIZE):
    rows.append(0)  # PNG: no filter
    for x in range(SIZE):
        dx, dy = x + 0.5 - outer, y + 0.5 - outer
        distance = math.hypot(dx, dy)
        # How much of the pixel the ring covers, about.
        cover = min(1, max(0, outer - distance)) * min(1, max(0, distance - inner + 1))
        hue = (math.atan2(-dy, dx) / math.tau) % 1
        rows += bytes(round(c * 255) for c in (*colorsys.hsv_to_rgb(hue, 1, 1), cover))


def chunk(kind: bytes, data: bytes) -> bytes:
    return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))


out = pathlib.Path(__file__).resolve().parent.parent / "assets" / "hue-ring.png"
out.write_bytes(
    b"\x89PNG\r\n\x1a\n"
    + chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 6, 0, 0, 0))
    + chunk(b"IDAT", zlib.compress(bytes(rows), 9))
    + chunk(b"IEND", b"")
)
print(f"wrote {out.name}, {out.stat().st_size} bytes")
