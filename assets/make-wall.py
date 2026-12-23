#!/usr/bin/env python3
# Default wallpaper generator. Script and output: CC0-1.0.
import random, struct, sys, zlib
W, H = 3840, 2160
r = random.Random(7)
def chunk(kind, data):
    body = kind + data
    return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body))
rows = []
for y in range(H):  # sky: black, fading to dim green at the horizon
    t = (y / H) ** 3
    tile = b"".join(bytes(int(c * t + r.random()) for c in (10, 58, 16)) for _ in range(512))
    rows.append(bytearray((tile * 8)[:W * 3]))
def rect(x, y, w, h, colour):
    x2 = min(x + w, W)
    for j in range(y, min(y + h, H)):
        rows[j][x * 3:x2 * 3] = bytes(colour) * (x2 - x)
for _ in range(500):  # stars
    s = r.randint(30, 110)
    rect(r.randrange(W), r.randrange(H // 2), 2, 2, (s // 2, s, s // 2))
# far skyline, then near skyline: body, window, share lit, min/max height
for body, lit, share, lo, hi in (((5, 26, 9), (20, 84, 24), .12, 380, 860),
                                 ((1, 7, 3), (44, 180, 30), .07, 160, 620)):
    x = 0
    while x < W:
        w, h = r.randint(90, 220), r.randint(lo, hi)
        rect(x, H - h, w, h, body)
        if r.random() < .3:  # antenna
            rect(x + w // 2, H - h - 70, 4, 70, body)
        for wy in range(H - h + 24, H - 20, 34):
            for wx in range(x + 16, min(x + w, W) - 20, 28):
                if r.random() < share:
                    rect(wx, wy, 9, 14, lit)
        x += w + r.randint(0, 14)
data = b"".join(b"\x00" + bytes(row) for row in rows)
head = struct.pack(">IIBBBBB", W, H, 8, 2, 0, 0, 0)
with open(sys.argv[1], "wb") as f:
    f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", head))
    f.write(chunk(b"IDAT", zlib.compress(data, 9)) + chunk(b"IEND", b""))
