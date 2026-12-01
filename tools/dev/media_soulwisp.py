import argparse
import math
import os
import struct
import sys

try:
    from PIL import Image
except ImportError:
    sys.exit("needs Pillow: pip install pillow")

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "FlatUI", "Media", "SoulWisp.tga")
BIG, SIZE = 512, 128
CENTRE = BIG / 2
CORE_SIGMA, CORE_PEAK = 40.0, 255.0
STRANDS, TWIST, INNER, OUTER, STEP = 3, 1.9, 32.0, 224.0, 1.5
DOT_SIGMA, DOT_PEAK, DOT_FALL = 6.4, 180.0, 1.3
EDGE_FROM, EDGE_TO = 224.0, 240.0


def core(field):
    for y in range(BIG):
        row = field[y]
        dy = y + 0.5 - CENTRE
        for x in range(BIG):
            dx = x + 0.5 - CENTRE
            row[x] = CORE_PEAK * math.exp(-(dx * dx + dy * dy) / (2 * CORE_SIGMA * CORE_SIGMA))


def stamp(field, cx, cy, peak):
    reach = int(math.ceil(DOT_SIGMA * 3))
    x0, x1 = max(0, int(cx) - reach), min(BIG - 1, int(cx) + reach)
    y0, y1 = max(0, int(cy) - reach), min(BIG - 1, int(cy) + reach)
    two = 2 * DOT_SIGMA * DOT_SIGMA
    for y in range(y0, y1 + 1):
        row = field[y]
        dy = y + 0.5 - cy
        for x in range(x0, x1 + 1):
            dx = x + 0.5 - cx
            value = peak * math.exp(-(dx * dx + dy * dy) / two)
            if value > row[x]:
                row[x] = value


def strands(field):
    for k in range(STRANDS):
        start = math.radians(k * 360.0 / STRANDS)
        r = INNER
        while r <= OUTER:
            theta = start + TWIST * math.log(r / INNER)
            peak = DOT_PEAK * (1 - r / OUTER) ** DOT_FALL
            stamp(field, CENTRE + r * math.cos(theta), CENTRE + r * math.sin(theta), peak)
            r += STEP


def edge(field):
    for y in range(BIG):
        row = field[y]
        dy = y + 0.5 - CENTRE
        for x in range(BIG):
            dx = x + 0.5 - CENTRE
            r = math.hypot(dx, dy)
            if r >= EDGE_TO:
                row[x] = 0.0
            elif r > EDGE_FROM:
                row[x] *= (EDGE_TO - r) / (EDGE_TO - EDGE_FROM)


def render():
    field = [[0.0] * BIG for _ in range(BIG)]
    core(field)
    strands(field)
    edge(field)
    alpha = Image.new("L", (BIG, BIG))
    alpha.putdata([max(0, min(255, int(round(v)))) for row in field for v in row])
    return alpha.resize((SIZE, SIZE), Image.LANCZOS)


def write(path, alpha):
    width, height = alpha.size
    pixels = alpha.load()
    out = bytearray(struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, width, height, 32, 8))
    for y in range(height - 1, -1, -1):
        for x in range(width):
            out += bytes((255, 255, 255, pixels[x, y]))
    with open(path, "wb") as handle:
        handle.write(out)


def main():
    parser = argparse.ArgumentParser(description="Draws FlatUI/Media/SoulWisp.tga, the soul of the killing blow flourish.")
    parser.add_argument("--out", default=OUT)
    args = parser.parse_args()
    write(args.out, render())
    print("wrote %s" % os.path.relpath(args.out))


if __name__ == "__main__":
    main()
