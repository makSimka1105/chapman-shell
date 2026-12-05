#!/usr/bin/env python3
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from limits_frames import load, pixel

TONES = ("green", "band", "blue", "bright", "text")
BARS = ("green", "blue")


def near(kind, red, green, blue):
    if kind == "green":
        return green > 150 and green > red + 60 and green > blue + 60
    if kind == "band":
        return 34 <= green <= 68 and green > red + 12 and green > blue + 8
    if kind == "blue":
        return blue > 150 and blue > red + 50 and blue > green + 30
    if kind == "bright":
        return min(red, green, blue) > 150
    return min(red, green, blue) > 80


def region(width, height, argv):
    if len(argv) < 4:
        return 0, 0, width, height
    x0, y0, x1, y1 = [int(value) for value in argv[:4]]
    return max(0, x0), max(0, y0), min(width, x1), min(height, y1)


def correlation(heights, levels):
    if len(heights) != len(levels) or len(levels) < 3:
        return 0.0
    mean_height = sum(heights) / len(heights)
    mean_level = sum(levels) / len(levels)
    top = sum((height - mean_height) * (level - mean_level) for height, level in zip(heights, levels))
    left = sum((height - mean_height) ** 2 for height in heights) ** 0.5
    right = sum((level - mean_level) ** 2 for level in levels) ** 0.5
    return 0.0 if left == 0 or right == 0 else top / (left * right)


def chart(path, argv):
    rows, channels, width, height = load(path)
    x0, y0, x1, y1 = region(width, height, argv)
    tally = dict.fromkeys(TONES, 0)
    spans = {kind: [] for kind in BARS}
    current = {kind: None for kind in BARS}
    for x in range(x0, x1):
        counts = dict.fromkeys(TONES, 0)
        for y in range(y0, y1):
            red, green, blue = pixel(rows, channels, x, y)
            for kind in ("green", "blue", "bright", "text"):
                if near(kind, red, green, blue):
                    counts[kind] += 1
            if x0 + 4 <= x < x1 - 4 and near("band", red, green, blue) and near("band", *pixel(rows, channels, x - 4, y)) and near("band", *pixel(rows, channels, x + 4, y)):
                counts["band"] += 1
        for kind, value in counts.items():
            tally[kind] += value
        for kind in BARS:
            if counts[kind] >= 6:
                current[kind] = current[kind] or [x, x, counts[kind]]
                current[kind][1] = x
                current[kind][2] = max(current[kind][2], counts[kind])
            elif current[kind] is not None:
                spans[kind].append(current[kind])
                current[kind] = None
    for kind in BARS:
        if current[kind] is not None:
            spans[kind].append(current[kind])
    levels = json.loads(argv[4]) if len(argv) > 4 else []
    print(json.dumps(tally | {
        "columns": len(spans["green"]),
        "heights": [column[2] for column in spans["green"]],
        "usageColumns": len(spans["blue"]),
        "correlation": round(correlation([column[2] for column in spans["green"]], levels), 3),
    }))


def count(path, argv):
    rows, channels, width, height = load(path)
    x0, y0, x1, y1 = region(width, height, argv[1:])
    kind = argv[0]
    total = sum(1 for y in range(y0, y1) for x in range(x0, x1) if near(kind, *pixel(rows, channels, x, y)))
    print(total)


if __name__ == "__main__":
    if sys.argv[1] == "chart":
        chart(sys.argv[2], sys.argv[3:])
    elif sys.argv[1] == "count":
        count(sys.argv[2], sys.argv[3:])
    else:
        raise SystemExit("usage: battery_frames.py chart|count ...")