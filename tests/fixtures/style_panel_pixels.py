import sys

from limits_frames import load, pixel

mode, path, *rest = sys.argv[1:]
rows, channels, _, _ = load(path)


def sample(x, y):
    return pixel(rows, channels, int(x), int(y))


def distance(first, second):
    return max(abs(left - right) for left, right in zip(first, second))


if mode == "corner":
    x, y, inner_x, inner_y = map(int, rest)
    fill = sample(inner_x, inner_y)
    run = 0
    for step in range(64):
        if distance(sample(x + step, y + step), fill) <= 8:
            break
        run = step + 1
    print(run)

elif mode == "distance":
    x1, y1, x2, y2 = map(int, rest)
    print(distance(sample(x1, y1), sample(x2, y2)))

else:
    sys.exit(f"unknown mode {mode}")
