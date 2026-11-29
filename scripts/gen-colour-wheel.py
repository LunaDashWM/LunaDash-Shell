#!/usr/bin/env python3
"""Draws the two pictures of components/colour-wheel.slint: assets/hue-ring.png, the ring of
hues, red on the right, then counterclockwise; and assets/hue-shades.png, what makes a disc of
a hue its shades, from white at the top left over the hue at the top right to black below.

They are pictures since renderers differ: they start Slint's conic gradients at different
angles, and the software one does not cut gradients round."""
import colorsys
import math
import pathlib
import struct
import zlib

ASSETS = pathlib.Path(__file__).resolve().parent.parent / "assets"
SIZE = 512
# The ring's thickness over the wheel's size, and where the square of the shades, the one
# inside the circle, begins; ColourWheel has the same.
THICKNESS = 0.155
EDGE = 0.1464


def ring(x: float, y: float) -> tuple[float, float, float, float]:
    outer = SIZE / 2
    inner = outer - THICKNESS * SIZE
    dx, dy = x - outer, y - outer
    distance = math.hypot(dx, dy)
    # How much of the pixel the ring covers, about.
    cover = min(1, max(0, outer - distance)) * min(1, max(0, distance - inner + 1))
    return (*colorsys.hsv_to_rgb((math.atan2(-dy, dx) / math.tau) % 1, 1, 1), cover)


def shades(x: float, y: float) -> tuple[float, float, float, float]:
    cover = min(1, max(0, SIZE / 2 - math.hypot(x - SIZE / 2, y - SIZE / 2)))
    saturation = min(1, max(0, (x / SIZE - EDGE) / (1 - 2 * EDGE)))
    value = 1 - min(1, max(0, (y / SIZE - EDGE) / (1 - 2 * EDGE)))
    # The grey that over the pure hue gives hsv(hue, saturation, value).
    alpha = 1 - saturation * value
    grey = (1 - saturation) * value / alpha if alpha else 0
    return (grey, grey, grey, alpha * cover)


def chunk(kind: bytes, data: bytes) -> bytes:
    return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))


for name, pixel in (("hue-ring.png", ring), ("hue-shades.png", shades)):
    rows = bytearray()
    for y in range(SIZE):
        rows.append(0)  # PNG: no filter
        for x in range(SIZE):
            rows += bytes(round(c * 255) for c in pixel(x + 0.5, y + 0.5))
    (ASSETS / name).write_bytes(
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 6, 0, 0, 0))
        + chunk(b"IDAT", zlib.compress(bytes(rows), 9))
        + chunk(b"IEND", b"")
    )
    print(f"wrote {name}, {(ASSETS / name).stat().st_size} bytes")
