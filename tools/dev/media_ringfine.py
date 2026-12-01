#!/usr/bin/env python3

import argparse
import os
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TARGET = os.path.join(os.path.dirname(os.path.dirname(HERE)), "FlatUI", "Media", "RingFine.tga")
SIZE = 128
CENTRE = 64.0
OUTER, INNER = 61.0, 57.0
SAMPLES = 4


def coverage(x, y):
    inside = 0
    for sy in range(SAMPLES):
        dy = y + (sy + 0.5) / SAMPLES - CENTRE
        for sx in range(SAMPLES):
            dx = x + (sx + 0.5) / SAMPLES - CENTRE
            distance = (dx * dx + dy * dy) ** 0.5
            if INNER <= distance <= OUTER:
                inside += 1
    return round(inside * 255 / (SAMPLES * SAMPLES))


def build():
    header = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, SIZE, SIZE, 32, 8)
    pixels = bytearray()
    for y in range(SIZE):
        for x in range(SIZE):
            pixels += bytes((255, 255, 255, coverage(x, y)))
    return header + bytes(pixels)


def main():
    parser = argparse.ArgumentParser(
        description="Writes FlatUI/Media/RingFine.tga: a white ring with the outer edge of Ring.tga and a stroke 4 texels wide instead of 10.")
    parser.add_argument("--check", action="store_true", help="fail when the file on disk differs from what this script writes")
    args = parser.parse_args()
    data = build()
    if args.check:
        try:
            with open(TARGET, "rb") as handle:
                same = handle.read() == data
        except OSError:
            same = False
        if not same:
            sys.exit("%s is out of date: run tools/dev/media_ringfine.py" % TARGET)
        return
    with open(TARGET, "wb") as handle:
        handle.write(data)
    print("wrote %s (%d x %d)" % (TARGET, SIZE, SIZE))


if __name__ == "__main__":
    main()
