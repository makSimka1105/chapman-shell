import json
import struct
import subprocess
import sys
from pathlib import Path


class Frame:
    def __init__(self, path):
        self.width, self.height = struct.unpack('>II', path.read_bytes()[16:24])
        self.rgb = subprocess.check_output([
            'ffmpeg', '-v', 'error', '-threads', '1', '-i', str(path),
            '-pix_fmt', 'rgb24', '-threads', '1', '-f', 'rawvideo', '-'
        ])

    def crop(self, region):
        x, y, w, h = map(round, region)
        assert 0 <= x < x + w <= self.width and 0 <= y < y + h <= self.height, region
        return b''.join(self.rgb[(r * self.width + x) * 3:(r * self.width + x + w) * 3]
                        for r in range(y, y + h))

    def ink(self, region, minimum=85):
        return sum(max(rgb) >= minimum for rgb in zip(*[iter(self.crop(region))] * 3))

    def bands(self, region, minimum=85):
        x, y, w, h = map(round, region)
        found = []
        for row in range(y, y + h):
            columns = [col for col in range(x, x + w) if max(self.rgb[(row * self.width + col) * 3:(row * self.width + col) * 3 + 3]) >= minimum]
            if not columns:
                continue
            if found and row - found[-1][1] <= 2:
                found[-1][1] = row
                found[-1][2] = min(found[-1][2], min(columns))
                found[-1][3] = max(found[-1][3], max(columns))
            else:
                found.append([row, row, min(columns), max(columns)])
        return found


shots = Path(sys.argv[1])


def frame(name):
    return Frame(shots / (name + '.png'))


def rect(name):
    return json.loads((shots / (name + '.json')).read_text())


def tiles(name, sizes):
    x, y, _, _ = rect(name)
    x += 16
    y += 35
    dimensions = [(66 * int(s[0]) - 8, 54 * int(s[2]) - 8) for s in sizes.split()]
    tallest = max(h for _, h in dimensions)
    for w, h in dimensions:
        yield x, y + (tallest - h) // 2, w, h
        x += w + 12


if sys.argv[2] == 'live':
    empty, notified = frame('live-empty'), frame('live-notified')
    sheet = rect('notifications-control')
    assert empty.ink(sheet) > 400, 'catalog control is blank'
    assert empty.crop(sheet) == notified.crop(sheet), 'notification leaked into catalog demo'
    board = (636, 55, 116, 95)
    assert empty.ink(board) > 25, 'live board has no empty state'
    changes = sum(a != b for a, b in zip(empty.crop(board), notified.crop(board)))
    assert changes > 200, f'live notification did not change its widget: {changes}'
    print(f'ok: live notification changed {changes} color channels; fixture sheet stayed identical')
    sys.exit()

calendar = frame('calendar')
_, _, _, week, agenda, year = tiles('calendar', '1x1 2x1 2x2 2x1 2x2 3x3')
x, y, w, h = week
if sys.argv[2] == 'palette':
    recolored = frame('calendar-palette')
    cell = x + 4 + 5.5 * (w - 8) / 7
    today = (cell - 5, y + 8, 10, 4)
    accent = bytes.fromhex('20c090')
    assert calendar.crop(today).count(accent) == 0
    assert recolored.crop(today).count(accent) > 20, 'today accent did not follow palette'
    for index in (0, 1, 2, 3, 4, 6):
        center = x + 4 + (index + 0.5) * (w - 8) / 7
        unchanged = (center - 6, y + 9, 12, 27)
        assert recolored.crop(unchanged) == calendar.crop(unchanged), f'unaccented week cell {index} changed'
    print('ok: sandbox palette recolored the demo today accent without changing other week cells')
    sys.exit()
for index in range(7):
    cell = x + 4 + (index + 0.5) * (w - 8) / 7
    assert calendar.ink((cell - 7, y + 11, 14, 24)) >= 15, f'week cell {index + 1}'
    fill = calendar.ink((cell - 5, y + 8, 10, 4), 170)
    assert (fill > 20) == (index == 5), f'week today fill {index}: {fill}'
x, y, w, h = agenda
for index in range(3):
    row = y + 8 + (index + 0.5) * (h - 16) / 3
    assert calendar.ink((x + 8, row - 6, 34, 12)) > 18, f'agenda date {index}'
    assert calendar.ink((x + 48, row - 6, 66, 12)) > 36, f'agenda event {index}'
x, y, w, h = year
for index in range(12):
    cx = x + 8 + (index % 4 + 0.5) * (w - 16) / 4
    cy = y + 8 + (index // 4 + 0.5) * (h - 16) / 3
    mark = (cx - 4, cy - 13, 8, 9)
    assert calendar.ink(mark) >= 24, f'year dot {index + 1}'
    assert (calendar.ink(mark, 185) > 10) == (index == 11), f'year accent {index + 1}'
print('ok: seven week cells, three agenda date/event rows and 12 month dots')

clock = frame('clock')
compact, _, digital, analog, bare_digital, bare_analog = tiles('clock', '1x1 1x2 2x1 2x2 2x1 2x2')
x, y, w, h = compact
assert len(clock.bands((x, y, w, h))) == 1, 'the compact clock is stacked again'
assert clock.ink((x + 5, y + 17, 50, 15)) > 30, 'compact clock digits'
for x, y, w, h in (digital, bare_digital):
    assert clock.ink((x + 22, y + 7, 80, 31), 170) > 200, 'missing digital digits'
x, y, w, h = digital
with_date = clock.ink((x + 27, y + 39, 70, 7))
x, y, w, h = bare_digital
without_date = clock.ink((x + 27, y + 39, 70, 7))
assert with_date >= without_date + 18, (with_date, without_date)
for x, y, w, h in (analog, bare_analog):
    cx, cy = x + w // 2, y + h // 2
    assert clock.ink((cx + 9, cy - 7, 11, 9), 170) >= 10, 'missing hour hand'
    assert clock.ink((cx - 16, cy + 14, 10, 12), 170) >= 10, 'missing minute hand'
    assert clock.ink((cx - 3, cy - 40, 6, 9)) >= 5, 'missing top tick'
x, y, w, h = analog
assert clock.ink((x + w // 2 - 4, y + h // 2 + 17, 8, 10)) >= 20, 'missing analog date subdial'
x, y, w, h = bare_analog
assert clock.ink((x + w // 2 - 4, y + h // 2 + 17, 8, 10)) == 0, 'extra analog date subdial'
rx, ry, _, _ = rect('clock')
rest_y = ry + 37 + 100 + 6
rest_row = (rx + 16, rest_y, 380, 36)
assert clock.ink(rest_row, 170) > 100, 'rest clock row lost its time labels'
assert len(clock.bands(rest_row)) == 1, 'rest clock row is not one line'
print('ok: compact digits, digital date line, analog hands and subdial, rest clock row')

notifications = frame('notifications')
settings = frame('settings')
for which in ('notifications', 'settings'):
    _, _, square, large = tiles(which, '1x1 2x1 2x2 3x3')
    for count, (x, y, w, h) in enumerate((square, large), 2):
        if which == 'notifications':
            for index in range(count):
                cy = y + 8 + (index + 0.5) * (h - 16) / count
                assert notifications.ink((x + 12, cy - 9, 15, 18)) >= 14, f'notification icon {count}:{index}'
                assert notifications.ink((x + 37, cy - (18 if count == 3 else 13), w - 45, 13), 170) > 28, f'notification title {count}:{index}'
                assert notifications.ink((x + 37, cy + (0 if count == 3 else 7), w - 45, 7)) > 23, f'notification body {count}:{index}'
                tail = notifications.ink((x + 37, cy + 17, w - 45, 5))
                assert (tail > 26) == (count == 3), f'notification second body line {count}:{index}: {tail}'
        else:
            for index in range(count * 2):
                cw = (w - 16) / 2
                ch = (h - 12 - (count - 1) * 4) / count
                cx = x + 6 + (index % 2 + 0.5) * cw + (index % 2) * 4
                cy = y + 6 + (index // 2 + 0.5) * ch + (index // 2) * 4
                assert settings.ink((cx - 9, cy - 15, 18, 15)) >= 22, f'settings glyph {count}:{index}'
                assert settings.ink((cx - cw / 2 + 2, cy + 1, cw - 4, 13)) >= 32, f'settings label {count}:{index}'
print('ok: two and three notification icon/title/body clusters; four and six Settings labels and icons')
