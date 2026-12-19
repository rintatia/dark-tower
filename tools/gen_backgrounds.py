#!/usr/bin/env python3
"""Generates Dark Tower's parallax background layers as pixel art PNGs.

Every layer tiles seamlessly left/right. Each comes in a normal and a
winter (snow) version. Run from the repo root:  python3 tools/gen_backgrounds.py
Output: art/bg/<layer>.png and art/bg/<layer>_snow.png
"""
import math
import os
import random

import numpy as np
from PIL import Image

W = 640  # tile width in art pixels (drawn at 2x in game)
OUT = os.path.join(os.path.dirname(__file__), "..", "art", "bg")
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0


def hexc(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


class Canvas:
    def __init__(self, h):
        self.h = h
        self.px = np.zeros((h, W, 4), dtype=np.uint8)

    def put(self, x, y, c):
        x = int(x) % W
        y = int(y)
        if 0 <= y < self.h:
            if len(c) == 4 and c[3] < 255:
                a = c[3] / 255.0
                old = self.px[y, x].astype(float)
                new = np.array(c, dtype=float)
                rgb = old[:3] * (1 - a) + new[:3] * a
                al = max(old[3], c[3])
                self.px[y, x] = (*rgb.astype(np.uint8), int(al))
            else:
                self.px[y, x] = c

    def vline(self, x, y0, y1, c):
        for y in range(int(y0), int(y1)):
            self.put(x, y, c)

    def rect(self, x, y, w, h, c):
        for yy in range(int(y), int(y + h)):
            for xx in range(int(x), int(x + w)):
                self.put(xx, yy, c)

    def disc(self, cx, cy, r, c):
        for yy in range(int(cy - r - 1), int(cy + r + 2)):
            for xx in range(int(cx - r - 1), int(cx + r + 2)):
                if (xx - cx) ** 2 + (yy - cy) ** 2 <= r * r:
                    self.put(xx, yy, c)

    def glow(self, cx, cy, r, col, strength=0.6):
        for yy in range(int(cy - r), int(cy + r + 1)):
            for xx in range(int(cx - r), int(cx + r + 1)):
                d = math.hypot(xx - cx, yy - cy) / r
                if d < 1.0:
                    a = (1.0 - d) ** 2 * strength
                    if a > BAYER[yy % 4, xx % 4] * 0.25:
                        self.put(xx, yy, (*col[:3], int(min(255, a * 255))))

    def save(self, name):
        Image.fromarray(self.px, "RGBA").save(os.path.join(OUT, name + ".png"))


def periodic_noise(x, seed, octaves=(1, 2, 4, 8), amps=(1.0, 0.5, 0.25, 0.12)):
    """Smooth noise that repeats every W pixels."""
    v = 0.0
    for o, a in zip(octaves, amps):
        rnd = random.Random(seed * 1000 + o)
        ph1, ph2 = rnd.random() * 6.283, rnd.random() * 6.283
        v += a * (math.sin(x / W * 6.283 * o + ph1) * 0.6 + math.sin(x / W * 6.283 * (o * 2 + 1) + ph2) * 0.4)
    return v


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(4))


# ---------------------------------------------------------------- mountains
def tri(x, period, phase):
    v = ((x / period + phase) % 1.0)
    return 1.0 - abs(v * 2.0 - 1.0)


def mountains(snow):
    h = 220
    c = Canvas(h)
    lit = hexc("2a3170")
    mid = hexc("1e2458")
    dark = hexc("151a44")
    cap = hexc("aab2e0") if not snow else hexc("e4eaff")
    capshade = hexc("6a72b0") if not snow else hexc("a4b0e0")
    heights = []
    for x in range(W):
        v = tri(x, W / 3, 0.1) ** 1.6 * 70 + tri(x, W / 7, 0.37) ** 1.4 * 34 + tri(x, W / 16, 0.71) * 10
        heights.append(int(170 - v + periodic_noise(x, 3) * 6))
    for x in range(W):
        top = heights[x]
        slope = heights[(x + 1) % W] - heights[x - 1]
        snow_depth = (10 if not snow else 22) + periodic_noise(x * 2, 9) * 4
        for y in range(top, h):
            depth = y - top
            d = BAYER[y % 4, x % 4]
            if slope > 1:
                col = lit
            elif slope < -1:
                col = dark
            else:
                col = mid
            # faint vertical strata
            if (x * 7 + depth) % 23 == 0 and depth > 8:
                col = lerp(col, dark, 0.5)
            if depth < snow_depth or (depth < snow_depth + 4 and d < 0.4):
                col = cap if slope >= 0 else capshade
            if depth > 60:
                t = min(1.0, (depth - 60) / 70)
                if d < t:
                    col = hexc("12163a")
            c.put(x, y, col)
        c.put(x, top, hexc("cfd6ff") if slope >= 0 else hexc("7a82c0"))
    c.save("mountains_snow" if snow else "mountains")


# ---------------------------------------------------------------- town
def town(snow):
    h = 170
    c = Canvas(h)
    rnd = random.Random(11)
    x = 0
    body = hexc("1a1f4a")
    edge = hexc("2c3470")
    roof = hexc("28204e")
    while x < W:
        w = rnd.randint(18, 34)
        top = rnd.randint(40, 120)
        kind = rnd.random()
        for xx in range(x, x + w):
            for y in range(top, h):
                c.put(xx, y, body)
            c.put(xx, top, edge)
        c.vline(x, top, h, edge)
        if kind < 0.4:  # spire
            for k in range(26):
                hw = max(0, (w // 2) * (26 - k) // 26)
                for xx in range(x + w // 2 - hw, x + w // 2 + hw + 1):
                    c.put(xx, top - k, roof)
            c.put(x + w // 2, top - 27, edge)
            if snow:
                for k in range(8, 26):
                    hw = max(0, (w // 2) * (26 - k) // 26)
                    c.put(x + w // 2 - hw, top - k, hexc("eef2ff"))
        elif kind < 0.6:  # dome
            for yy in range(-w // 2, 1):
                hw = int(math.sqrt(max(0, (w / 2) ** 2 - yy * yy)))
                for xx in range(x + w // 2 - hw, x + w // 2 + hw):
                    c.put(xx, top + yy, roof)
            if snow:
                for xx in range(x + 2, x + w - 2):
                    c.put(xx, top - int(math.sqrt(max(0, (w / 2) ** 2 - (xx - x - w / 2) ** 2))), hexc("eef2ff"))
        else:  # battlement
            for b in range(x, x + w, 6):
                c.rect(b, top - 4, 3, 4, body)
        if snow:
            c.rect(x, top - 1, w, 2, hexc("e4eaff"))
        # windows
        for wy in range(top + 8, h - 6, 12):
            for wx in range(x + 4, x + w - 4, 8):
                if rnd.random() < 0.32:
                    c.rect(wx, wy, 3, 4, hexc("ffd27a"))
                    c.glow(wx + 1, wy + 2, 5, hexc("ffc060"), 0.35)
        x += w + rnd.randint(0, 6)
    c.save("town_snow" if snow else "town")


# ---------------------------------------------------------------- forests
LIGHT = (-0.55, -0.83)


def shade(nx, ny, x, y, col, rim, snow):
    """Three-tone moonlight shading with dithered edges; snow on top."""
    l = -(nx * LIGHT[0] + ny * LIGHT[1])
    d = BAYER[y % 4, x % 4]
    if snow and ny < -0.45 + (d - 0.5) * 0.2:
        return hexc("e6ecff") if l > 0.1 else hexc("b4c0ea")
    if l > 0.55 + (d - 0.5) * 0.2:
        return rim
    if l < -0.15 + (d - 0.5) * 0.2:
        return lerp(col, hexc("05060f"), 0.45)
    return col


def pine(c, x, base, hgt, col, rim, snow):
    tiers = 4
    for k in range(tiers):
        tw = int(hgt * 0.30 * (1 - k / (tiers + 1))) + 2
        th = int(hgt * 0.38)
        ty = base - int(k * hgt * 0.21)
        for yy in range(th):
            hw = max(1, int(tw * (yy + 1) / th))
            for xx in range(-hw, hw + 1):
                nx = xx / (hw + 0.5)
                ny = -0.9 + (yy / th) * 1.2
                ny = max(-1.0, min(1.0, ny - (1 - abs(nx)) * 0.2))
                c.put(x + xx, ty - th + yy, shade(nx * 0.9, ny, x + xx, ty - th + yy, col, rim, snow))
            # tier bottom edge darker
        for xx in range(-tw, tw + 1):
            c.put(x + xx, ty - 1, lerp(col, hexc("05060f"), 0.5))
    c.vline(x, base - 3, base + 2, hexc("1a1020"))


def oak(c, x, base, hgt, col, rim, snow):
    c.rect(x - 1, base - hgt // 3, 3, hgt // 3 + 2, hexc("1a1220"))
    r = hgt * 0.3
    rnd = random.Random(x * 7 + hgt)
    blobs = [(-r * 0.65, -hgt * 0.52, r * 0.72), (r * 0.65, -hgt * 0.5, r * 0.7), (0, -hgt * 0.7, r * 0.85),
             (rnd.uniform(-0.3, 0.3) * r, -hgt * 0.42, r * 0.6)]
    for bx, by, br in blobs:
        cx, cy = x + bx, base + by
        for yy in range(int(cy - br - 1), int(cy + br + 2)):
            for xx in range(int(cx - br - 1), int(cx + br + 2)):
                dx, dy = (xx - cx) / br, (yy - cy) / br
                if dx * dx + dy * dy <= 1.0:
                    c.put(xx, yy, shade(dx, dy, xx, yy, col, rim, snow))


def forest(name, h, base, step, col, rim, seed, snow, cottages):
    c = Canvas(h)
    rnd = random.Random(seed)
    c.rect(0, base - 6, W, h - base + 6, col)
    x = 0
    while x < W:
        hgt = rnd.randint(int(h * 0.4), int(h * 0.75))
        if rnd.random() < 0.5:
            pine(c, x, base, hgt, col, rim, snow)
        else:
            oak(c, x, base, hgt, col, rim, snow)
        x += rnd.randint(step - 4, step + 6)
    if cottages:
        for cx in [int(W * 0.18), int(W * 0.63)]:
            cy = base - 2
            c.rect(cx - 14, cy - 18, 28, 18, hexc("2a2648"))
            c.rect(cx - 14, cy - 18, 28, 1, hexc("4a4478"))
            for k in range(14):
                c.rect(cx - 17 + k, cy - 18 - k, 34 - k * 2, 1, hexc("3a2a6a") if not snow else hexc("e8eeff"))
            c.rect(cx - 9, cy - 13, 5, 5, hexc("ffd27a"))
            c.rect(cx + 4, cy - 13, 5, 5, hexc("ffd27a"))
            c.rect(cx - 2, cy - 9, 4, 9, hexc("4a2a1a"))
            c.glow(cx, cy - 10, 22, hexc("ffb850"), 0.45)
            c.rect(cx + 7, cy - 30, 3, 8, hexc("2a2648"))
    if snow:
        c.rect(0, base - 2, W, 3, hexc("dfe6ff"))
    c.save(name + ("_snow" if snow else ""))


# ---------------------------------------------------------------- hills
def hills(snow):
    h = 70
    c = Canvas(h)
    for x in range(W):
        top = int(26 + periodic_noise(x, 21) * 10)
        for y in range(top, h):
            col = hexc("0c1432")
            if y - top < 3:
                col = hexc("2a3a6a") if not snow else hexc("e8eeff")
            elif y - top < 5 and snow:
                col = hexc("a8b8e0")
            c.put(x, y, col)
    for lx in range(30, W, 96):
        top = int(26 + periodic_noise(lx, 21) * 10)
        c.vline(lx, top - 12, top, hexc("1a1830"))
        c.rect(lx - 1, top - 15, 3, 4, hexc("ffd070"))
        c.glow(lx, top - 13, 10, hexc("ffb040"), 0.55)
    c.save("hills_snow" if snow else "hills")


def main():
    os.makedirs(OUT, exist_ok=True)
    for snow in (False, True):
        mountains(snow)
        town(snow)
        forest("forest_far", 130, 118, 18, hexc("12183c"), hexc("2c3a7a"), 31, snow, False)
        forest("forest_near", 150, 138, 24, hexc("0a1028"), hexc("24347a"), 47, snow, True)
        hills(snow)
    print("backgrounds written to", os.path.abspath(OUT))


if __name__ == "__main__":
    main()
