import sys
from pathlib import Path

from limits_frames import load, pixel

shots = Path(sys.argv[1])


def anchors(name, points):
    rows, channels, _, _ = load(shots / f"{name}.png")
    return tuple(pixel(rows, channels, x, y) for x, y in points)


left = (1920 - (4 * 58 + 3 * 8)) // 2
board = [(left + x, y) for y in (50, 60) for x in (9, 75, 61)]
before = anchors("live-before", board)
card, bare, body = before[:3]
assert card != body and bare == body and before[3:] == before[:3], before
print(f"ok: live card {card}; transparent tile matches the notch body {body}")

for name in ("live-toggled", "live-restarted"):
    actual = anchors(name, board)
    assert actual == (body,) * len(board), (name, actual)
print("ok: settings toggle removed the card fill and the shell restart kept it off")


def demo(name):
    x, y = map(int, (shots / f"{name}.origin").read_text().split())
    return anchors(name, [(x + dx, y + dy) for dy in (102, 110) for dx in (25, 95, 78)])


before = demo("demo-before")
body = before[2]
# the catalog previews are uniformly transparent now, so every example anchor matches the body
assert all(sample == body for sample in before), before
assert demo("demo-after") == before
print("ok: catalog previews carry no card fill, unchanged by the live widget-background setting")
