#!/usr/bin/env python3
import struct
import sys
import zlib


def load(path):
    data = open(path, "rb").read()
    pos = 8
    width = height = None
    depth = 8
    color = 6
    payload = b""
    while pos < len(data):
        length = struct.unpack(">I", data[pos:pos + 4])[0]
        kind = data[pos + 4:pos + 8]
        if kind == b"IHDR":
            width, height, depth, color = struct.unpack(">IIBB", data[pos + 8:pos + 18])
        if kind == b"IDAT":
            payload += data[pos + 8:pos + 8 + length]
        pos += 12 + length
    channels = 4 if color == 6 else 3
    raw = zlib.decompress(payload)
    previous = bytearray(width * channels)
    rows = []
    offset = 0
    for _ in range(height):
        filter_type = raw[offset]
        offset += 1
        line = bytearray(raw[offset:offset + width * channels])
        offset += width * channels
        for index in range(width * channels):
            left = line[index - channels] if index >= channels else 0
            above = previous[index]
            corner = previous[index - channels] if index >= channels else 0
            if filter_type == 1:
                line[index] = (line[index] + left) & 255
            elif filter_type == 2:
                line[index] = (line[index] + above) & 255
            elif filter_type == 3:
                line[index] = (line[index] + (left + above) // 2) & 255
            elif filter_type == 4:
                guess = left + above - corner
                da, db, dc = abs(guess - left), abs(guess - above), abs(guess - corner)
                nearest = left if da <= db and da <= dc else (above if db <= dc else corner)
                line[index] = (line[index] + nearest) & 255
        rows.append(line)
        previous = line
    return rows, channels


def pixel(rows, channels, x, y):
    return rows[y][x * channels], rows[y][x * channels + 1], rows[y][x * channels + 2]


def sample(path, x, y):
    rows, channels = load(path)
    print("%d %d %d" % pixel(rows, channels, int(x), int(y)))


def diff(first, second, x, y, width, height):
    left, left_channels = load(first)
    right, right_channels = load(second)
    changed = 0
    for row in range(int(y), int(y) + int(height)):
        for column in range(int(x), int(x) + int(width)):
            a = pixel(left, left_channels, column, row)
            b = pixel(right, right_channels, column, row)
            if max(abs(a[0] - b[0]), abs(a[1] - b[1]), abs(a[2] - b[2])) > 8:
                changed += 1
    print(changed)


def run(path, red, green, blue, distance):
    rows, channels = load(path)
    red, green, blue, distance = int(red), int(green), int(blue), int(distance)
    longest = 0
    for line in rows:
        current = 0
        for column in range(0, len(line), channels):
            near = max(abs(line[column] - red), abs(line[column + 1] - green), abs(line[column + 2] - blue)) <= distance
            current = current + 1 if near else 0
            longest = max(longest, current)
    print(longest)


if __name__ == "__main__":
    command = sys.argv[1]
    if command == "sample":
        sample(*sys.argv[2:])
    elif command == "diff":
        diff(*sys.argv[2:])
    elif command == "run":
        run(*sys.argv[2:])
    else:
        raise SystemExit("usage: limits_frames.py sample|diff|run ...")