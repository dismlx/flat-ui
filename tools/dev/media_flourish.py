#!/usr/bin/env python3

import argparse
import math
import os
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
MEDIA = os.path.join(os.path.dirname(os.path.dirname(HERE)), "FlatUI", "Media")
SAMPLES = 4

SLASH_REACH, SLASH_SAG, SLASH_HALF, SLASH_TAPER = 0.92, 0.22, 0.09, 0.7
SLASH_INNER, SLASH_HALO, SLASH_GLOW = 0.5, 0.05, 0.32
SHARD_REACH, SHARD_HALF, SHARD_RIDGE, SHARD_HALO, SHARD_GLOW = 0.92, 0.20, 0.45, 0.05, 0.25
BOLT_MAIN = [(34, 2), (27, 22), (38, 40), (24, 62), (37, 80), (27, 100), (33, 126)]
BOLT_FORK = [(24, 62), (13, 76), (17, 90)]
BOLT_CORE, BOLT_GLOW, BOLT_SIGMA = 1.7, 0.45, 4.0
FORK_CORE, FORK_GLOW, FORK_SIGMA, FORK_SHARE = 1.1, 0.3, 3.2, 0.85
BOLT_FADE = 14.0
ARROW_AXIS, ARROW_SHAFT, ARROW_HALF = 16.0, (12.0, 104.0), 1.6
ARROW_HEAD = [(98.0, 7.0), (126.0, 16.0), (98.0, 25.0)]
ARROW_VANE = [(8.0, 16.0), (3.0, 6.0), (22.0, 6.0), (28.0, 16.0)]
ARROW_VANE_ALPHA, ARROW_GLOW, ARROW_SIGMA = 0.8, 0.3, 2.0


def clamp(value):
    return 0.0 if value < 0 else 1.0 if value > 1 else value


def smoothstep(low, high, value):
    t = clamp((value - low) / (high - low))
    return t * t * (3 - 2 * t)


def segment(px, py, ax, ay, bx, by):
    vx, vy = bx - ax, by - ay
    length = vx * vx + vy * vy
    t = clamp(((px - ax) * vx + (py - ay) * vy) / length) if length > 0 else 0.0
    return math.hypot(px - (ax + t * vx), py - (ay + t * vy))


def polyline(px, py, points):
    return min(segment(px, py, *points[i], *points[i + 1]) for i in range(len(points) - 1))


def outline(px, py, points):
    count = len(points)
    return min(segment(px, py, *points[i], *points[(i + 1) % count]) for i in range(count))


def inside(px, py, points):
    hit = False
    count = len(points)
    for i in range(count):
        x1, y1 = points[i]
        x2, y2 = points[(i + 1) % count]
        if (y1 > py) != (y2 > py) and px < (x2 - x1) * (py - y1) / (y2 - y1) + x1:
            hit = not hit
    return hit


def slash(width, height):
    radius = (SLASH_REACH * SLASH_REACH + SLASH_SAG * SLASH_SAG) / (2 * SLASH_SAG)
    centre = SLASH_SAG - radius
    span = math.asin(SLASH_REACH / radius)

    def field(u, v):
        dy = v - centre
        r = math.hypot(u, dy)
        if r == 0:
            return 0.0
        s = (math.atan2(u, dy) + span) / (2 * span)
        if s <= 0 or s >= 1:
            return 0.0
        n = r - radius
        half = SLASH_HALF * math.sin(math.pi * s) ** SLASH_TAPER
        if half > 0 and abs(n) <= half:
            return SLASH_INNER + (1 - SLASH_INNER) * (n + half) / (2 * half)
        d = abs(n) - half
        return SLASH_GLOW * (half / SLASH_HALF) * math.exp(-d * d / (2 * SLASH_HALO * SLASH_HALO))
    return field


def shard(width, height):
    def field(u, v):
        if abs(u) >= SHARD_REACH:
            return 0.0
        t = abs(u) / SHARD_REACH
        half = SHARD_HALF * (1 - t * t)
        if abs(v) <= half:
            q = 1 - abs(v) / half
            return (1 - SHARD_RIDGE) + SHARD_RIDGE * q * q
        d = abs(v) - half
        return SHARD_GLOW * (1 - t) * math.exp(-d * d / (2 * SHARD_HALO * SHARD_HALO))
    return field


def bolt(width, height):
    def field(u, v):
        px, py = (u + 1) / 2 * width, (1 - v) / 2 * height
        main, fork = polyline(px, py, BOLT_MAIN), polyline(px, py, BOLT_FORK)
        a = 1.0 if main <= BOLT_CORE else BOLT_GLOW * math.exp(-(main - BOLT_CORE) ** 2 / (2 * BOLT_SIGMA * BOLT_SIGMA))
        b = 1.0 if fork <= FORK_CORE else FORK_GLOW * math.exp(-(fork - FORK_CORE) ** 2 / (2 * FORK_SIGMA * FORK_SIGMA))
        return max(a, b * FORK_SHARE) * smoothstep(0.0, BOLT_FADE, py)
    return field


def arrow(width, height):
    upper = ARROW_VANE
    lower = [(x, 2 * ARROW_AXIS - y) for x, y in ARROW_VANE]

    def field(u, v):
        px, py = (u + 1) / 2 * width, (1 - v) / 2 * height
        if ARROW_SHAFT[0] <= px <= ARROW_SHAFT[1] and abs(py - ARROW_AXIS) <= ARROW_HALF:
            return 1.0
        if inside(px, py, ARROW_HEAD):
            return 1.0
        if inside(px, py, upper) or inside(px, py, lower):
            return ARROW_VANE_ALPHA
        d = min(outline(px, py, ARROW_HEAD), outline(px, py, upper), outline(px, py, lower),
                segment(px, py, ARROW_SHAFT[0], ARROW_AXIS, ARROW_SHAFT[1], ARROW_AXIS) - ARROW_HALF)
        d = max(0.0, d)
        return ARROW_GLOW * math.exp(-d * d / (2 * ARROW_SIGMA * ARROW_SIGMA))
    return field


TEXTURES = (
    ("Slash", 128, 128, slash),
    ("Shard", 64, 64, shard),
    ("Bolt", 64, 128, bolt),
    ("Arrow", 128, 32, arrow),
)


def render(width, height, field):
    rows = []
    for y in range(height):
        row = []
        for x in range(width):
            total = 0.0
            for j in range(SAMPLES):
                v = 1 - (y + (j + 0.5) / SAMPLES) / height * 2
                for i in range(SAMPLES):
                    u = (x + (i + 0.5) / SAMPLES) / width * 2 - 1
                    total += field(u, v)
            row.append(int(round(clamp(total / (SAMPLES * SAMPLES)) * 255)))
        rows.append(row)
    return rows


def tga(width, height, rows):
    out = bytearray(struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, width, height, 32, 8))
    for y in range(height - 1, -1, -1):
        for alpha in rows[y]:
            out += bytes((255, 255, 255, alpha))
    return bytes(out)


def build():
    made = []
    for name, width, height, make in TEXTURES:
        made.append((os.path.join(MEDIA, name + ".tga"), width, height, tga(width, height, render(width, height, make(width, height)))))
    return made


def main():
    parser = argparse.ArgumentParser(
        description="Writes the four textures of the killing blow flourishes into FlatUI/Media: Slash.tga (a crescent blade), Shard.tga (a pointed shard), "
        "Bolt.tga (a forked lightning bolt) and Arrow.tga (an arrow pointing right), white with the shape in the alpha.")
    parser.add_argument("--check", action="store_true", help="fail when a file on disk differs from what this script writes")
    args = parser.parse_args()
    made = build()
    if args.check:
        stale = []
        for path, _, _, data in made:
            try:
                with open(path, "rb") as handle:
                    same = handle.read() == data
            except OSError:
                same = False
            if not same:
                stale.append(path)
        if stale:
            sys.exit("%s out of date: run tools/dev/media_flourish.py" % ", ".join(stale))
        return
    for path, width, height, data in made:
        with open(path, "wb") as handle:
            handle.write(data)
        print("wrote %s (%d x %d)" % (path, width, height))


if __name__ == "__main__":
    main()
