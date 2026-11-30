#!/usr/bin/env python3

import argparse
import os
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TARGET = os.path.join(os.path.dirname(os.path.dirname(HERE)), "FlatUI", "Media", "Ramp.tga")
WIDTH, HEIGHT = 256, 4


def build():
    header = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, WIDTH, HEIGHT, 32, 8)
    row = bytearray()
    for x in range(WIDTH):
        alpha = round(x * 255 / (WIDTH - 1))
        row += bytes((255, 255, 255, alpha))
    return header + bytes(row) * HEIGHT


def main():
    parser = argparse.ArgumentParser(
        description="Writes FlatUI/Media/Ramp.tga: white, its alpha rising evenly from clear at the left to solid at the right.")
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
            sys.exit("%s is out of date: run tools/dev/make_media_ramp.py" % TARGET)
        return
    with open(TARGET, "wb") as handle:
        handle.write(data)
    print("wrote %s (%d x %d)" % (TARGET, WIDTH, HEIGHT))


if __name__ == "__main__":
    main()
