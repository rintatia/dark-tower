#!/usr/bin/env python3
"""Draws Dark Tower's app icon as pixel art (48x48 art pixels) and writes
the launcher PNGs: art/icon/icon_192.png, art/icon/icon_fg_432.png,
art/icon/icon_bg_432.png and the project icon art/icon/icon_256.png.
Run from the repo root:  python3 tools/gen_icon.py
"""
import math
import os

from PIL import Image

N = 48
OUT = os.path.join(os.path.dirname(__file__), "..", "art", "icon")
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def hexc(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(4))


def background():
    img = Image.new("RGBA", (N, N))
    top, mid, low = hexc("0a0a2e"), hexc("2a1a5a"), hexc("6a2a7a")
    for y in range(N):
        for x in range(N):
            f = y / (N - 1)
            c = lerp(top, mid, f / 0.6) if f < 0.6 else lerp(mid, low, (f - 0.6) / 0.4)
            # moon halo (dithered)
            d = math.hypot(x - 34, y - 12)
            if d < 16:
                k = (1 - d / 16) ** 2 * 0.6
                if k > BAYER[y % 4][x % 4] / 16 * 0.5:
                    c = lerp(c, hexc("8a80d0"), k)
            img.putpixel((x, y), c)
    # stars
    for sx, sy in [(6, 5), (14, 9), (22, 4), (41, 25), (8, 18), (44, 6), (27, 15)]:
        img.putpixel((sx, sy), hexc("e8e8ff"))
    # moon
    for y in range(N):
        for x in range(N):
            d = math.hypot(x - 34, y - 12)
            if d <= 7.5:
                c = hexc("f0ecff") if math.hypot(x - 32.5, y - 10.5) < 6.5 else hexc("b8b0e8")
                if (x, y) in [(36, 11), (37, 11), (33, 14), (35, 15)]:
                    c = hexc("cfc8f0")
                img.putpixel((x, y), c)
    # hills
    for x in range(N):
        h = int(40 + 3 * math.sin(x * 0.25))
        for y in range(h, N):
            img.putpixel((x, y), hexc("140c2a") if y > h else hexc("3a2a6a"))
    return img


def tower(img):
    body, lit, dark = hexc("2a2450"), hexc("4a4080"), hexc("16122e")
    ol = hexc("06040e")
    x0, x1 = 17, 31
    for y in range(18, 44):
        for x in range(x0 - 1, x1 + 2):
            if x == x0 - 1 or x == x1 + 1:
                img.putpixel((x, y), ol)
            else:
                c = lit if x < x0 + 3 else (dark if x > x1 - 3 else body)
                if (y - 18) % 4 == 0 and x not in (x0, x1):
                    c = lerp(c, ol, 0.35)
                img.putpixel((x, y), c)
    # battlements
    for bx in range(x0 - 1, x1 + 2, 3):
        for y in (16, 17):
            img.putpixel((bx, y), ol)
            if bx + 1 <= x1 + 1:
                img.putpixel((bx + 1, y), body)
    # spire roof
    for k in range(14):
        hw = 8 - k * 8 // 14
        for x in range(24 - hw, 25 + hw):
            c = hexc("8a5ad8") if x < 24 else hexc("5a2aa0")
            if x in (24 - hw, 24 + hw):
                c = ol
            img.putpixel((x, 15 - k), c)
    img.putpixel((24, 1), hexc("ffd84a"))
    img.putpixel((24, 0), hexc("ffd84a"))
    # glowing windows
    for wx, wy in [(20, 22), (27, 22), (20, 30), (27, 30), (23, 26)]:
        for dy in range(3):
            for dx in range(2):
                img.putpixel((wx + dx, wy + dy), hexc("ffd27a") if dy > 0 else hexc("fff0b0"))
        for gx in range(wx - 2, wx + 4):
            for gy in range(wy - 2, wy + 5):
                if 0 <= gx < N and 0 <= gy < N and (gx, gy) != (wx, wy):
                    p = img.getpixel((gx, gy))
                    if p[:3] in (body[:3], lit[:3], dark[:3]):
                        img.putpixel((gx, gy), lerp(p, hexc("ffb850"), 0.12))
    # door
    for y in range(38, 44):
        for x in range(22, 27):
            img.putpixel((x, y), hexc("3a1a10") if y > 38 else ol)
    img.putpixel((25, 41), hexc("ffd84a"))
    # green spirit window in the spire
    img.putpixel((24, 10), hexc("7affd0"))
    img.putpixel((24, 11), hexc("7affd0"))


def bats(img):
    for bx, by in [(8, 26), (39, 33), (12, 12)]:
        pts = [(0, 0), (-1, -1), (-2, -1), (-3, 0), (1, -1), (2, -1), (3, 0)]
        for dx, dy in pts:
            img.putpixel((bx + dx, by + dy), hexc("06040e"))
        img.putpixel((bx, by), hexc("ff4060"))


def main():
    os.makedirs(OUT, exist_ok=True)
    bg = background()
    full = bg.copy()
    tower(full)
    bats(full)
    full.resize((192, 192), Image.NEAREST).save(os.path.join(OUT, "icon_192.png"))
    full.resize((256, 256), Image.NEAREST).save(os.path.join(OUT, "icon_256.png"))
    # adaptive icon: foreground (tower + bats on transparent) inside the safe zone
    fg = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    tower(fg)
    bats(fg)
    big = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
    art = fg.resize((288, 288), Image.NEAREST)
    big.alpha_composite(art, (72, 72))
    big.save(os.path.join(OUT, "icon_fg_432.png"))
    bg.resize((432, 432), Image.NEAREST).save(os.path.join(OUT, "icon_bg_432.png"))
    print("icons written to", os.path.abspath(OUT))


if __name__ == "__main__":
    main()
