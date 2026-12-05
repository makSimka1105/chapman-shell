#!/usr/bin/env python3
import struct
import sys
import zlib

CHANNELS = {2: 3, 6: 4}


def read(path):
    data = open(path, "rb").read()
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        raise SystemExit(path + ": not a png")
    pos, idat, width, height, channels = 8, b"", 0, 0, 0
    while pos < len(data):
        length = struct.unpack(">I", data[pos:pos + 4])[0]
        kind = data[pos + 4:pos + 8]
        chunk = data[pos + 8:pos + 8 + length]
        if kind == b"IHDR":
            width, height, depth, ctype, _, _, interlace = struct.unpack(">IIBBBBB", chunk)
            if depth != 8 or interlace != 0 or ctype not in CHANNELS:
                raise SystemExit("%s: unsupported png %d bit colour type %d interlace %d" % (path, depth, ctype, interlace))
            channels = CHANNELS[ctype]
        elif kind == b"IDAT":
            idat += chunk
        elif kind == b"IEND":
            break
        pos += 12 + length
    raw = zlib.decompress(idat)
    stride = width * channels
    rows, previous, pos = [], bytearray(stride), 0
    for _ in range(height):
        filter = raw[pos]
        line = bytearray(raw[pos + 1:pos + 1 + stride])
        pos += 1 + stride
        if filter == 1:
            for i in range(channels, stride):
                line[i] = (line[i] + line[i - channels]) & 255
        elif filter == 2:
            for i in range(stride):
                line[i] = (line[i] + previous[i]) & 255
        elif filter == 3:
            for i in range(stride):
                left = line[i - channels] if i >= channels else 0
                line[i] = (line[i] + ((left + previous[i]) >> 1)) & 255
        elif filter == 4:
            for i in range(stride):
                left = line[i - channels] if i >= channels else 0
                above = previous[i]
                corner = previous[i - channels] if i >= channels else 0
                estimate = left + above - corner
                dl, da, dc = abs(estimate - left), abs(estimate - above), abs(estimate - corner)
                predicted = left if dl <= da and dl <= dc else above if da <= dc else corner
                line[i] = (line[i] + predicted) & 255
        rows.append(bytes(line))
        previous = line
    return width, height, channels, rows


def differing(left, right):
    width, height, channels, a = left
    b = right[3]
    for y in range(height):
        if a[y] == b[y]:
            continue
        for x in range(width):
            i = x * channels
            if a[y][i:i + channels] != b[y][i:i + channels]:
                yield x, y


def main():
    if len(sys.argv) < 4:
        raise SystemExit("usage: vpnbon-frame-diff.py same|anim FIRST SECOND [x0,y0,x1,y1 ...]")
    mode, first, second, *raw_rects = sys.argv[1:]
    left, right = read(first), read(second)
    if left[:3] != right[:3]:
        raise SystemExit("%s and %s: different frame size" % (first, second))
    rects = [tuple(int(value) for value in rect.split(",")) for rect in raw_rects]
    points = list(differing(left, right))
    if mode == "same":
        if points:
            raise SystemExit("%s and %s: %d px differ, first at %s" % (first, second, len(points), points[0]))
        print("%s and %s: identical, 0 px differ" % (first, second))
        return
    if mode != "anim":
        raise SystemExit("unknown mode " + mode)
    if not rects:
        raise SystemExit("anim needs at least one slot rect")
    if not points:
        raise SystemExit("%s and %s: identical, nothing animates" % (first, second))
    inside = lambda box, x, y: box[0] <= x <= box[2] and box[1] <= y <= box[3]
    stray = [point for point in points if not any(inside(box, *point) for box in rects)]
    if stray:
        raise SystemExit("%s and %s: %d px differ outside the slots, first at %s" % (first, second, len(stray), stray[0]))
    empty = [box for box in rects if not any(inside(box, *point) for point in points)]
    if empty:
        raise SystemExit("%s and %s: nothing animates inside slot %s" % (first, second, empty[0]))
    print("%s and %s: %d px differ, all inside %d slots" % (first, second, len(points), len(rects)))


main()