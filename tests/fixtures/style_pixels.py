import sys

from limits_frames import load, pixel

mode, path, *rest = sys.argv[1:]
rows, channels, _, _ = load(path)


def sample(x, y):
    return pixel(rows, channels, int(x), int(y))


def rgb(text):
    text = text.lstrip("#")
    return tuple(int(text[index:index + 2], 16) for index in (0, 2, 4))


def distance(first, second):
    return max(abs(left - right) for left, right in zip(first, second))


if mode == "fill":
    x, y, want = rest
    got = sample(x, y)
    assert distance(got, rgb(want)) <= 8, f"({x},{y}) paints {got}, expected {want}"
    print(f"ok: ({x},{y}) paints {want}")

elif mode == "differ":
    x1, y1, x2, y2 = rest
    first, second = sample(x1, y1), sample(x2, y2)
    assert distance(first, second) > 6, f"({x1},{y1}) and ({x2},{y2}) both paint {first}"
    print(f"ok: ({x1},{y1}) paints {first} against {second} at ({x2},{y2})")

elif mode == "brighter":
    x, top, base = map(int, rest)
    bottom = sample(x, base)
    line = max((sample(x, y) for y in range(top, base + 1)), key=sum)
    assert sum(line) > sum(bottom) + 12, f"no hairline above y={base} at x={x}: {bottom}"
    print(f"ok: the hairline at x={x}, y={top}..{base} paints {line} over the card {bottom}")

elif mode == "band":
    x, y, width, height, want = rest
    x, y, width, height = map(int, (x, y, width, height))
    target = rgb(want)
    hits = 0
    for step in range(5):
        point = sample(x + width * (85 + step * 3) // 100, y + height // 2)
        hits += distance(point, target) <= 8
    assert hits >= 4, f"{hits}/5 points of the row at {x},{y} carry {want}"
    print(f"ok: {hits}/5 points along {x},{y} {width}x{height} carry {want}")

elif mode == "ink":
    x, y, width, height, least = map(int, rest)
    total = 0
    for row in range(y, y + height):
        for column in range(x, x + width):
            if min(sample(column, row)) > 90:
                total += 1
    assert total >= least, f"({x},{y}) {width}x{height} paints {total} text pixels, expected {least}"
    print(f"ok: ({x},{y}) {width}x{height} paints {total} text pixels")

else:
    sys.exit(f"unknown mode {mode}")
