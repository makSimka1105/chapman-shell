import json
import struct
import subprocess
import sys


class Frame:
    def __init__(self, path):
        data = open(path, 'rb').read()
        self.path = path
        self.width, self.height = struct.unpack('>II', data[16:24])
        self.rgb = subprocess.check_output([
            'ffmpeg', '-v', 'error', '-threads', '1', '-i', str(path),
            '-pix_fmt', 'rgb24', '-f', 'rawvideo', '-'
        ])

    def pixel(self, x, y):
        pos = (y * self.width + x) * 3
        return tuple(self.rgb[pos:pos + 3])

    def region(self, box):
        x0, y0, x1, y1 = box
        for y in range(max(0, y0), min(self.height, y1)):
            for x in range(max(0, x0), min(self.width, x1)):
                yield x, y, self.pixel(x, y)

    def ink(self, box, minimum=60):
        return sum(1 for _, _, rgb in self.region(box) if max(rgb) >= minimum)

    def clusters(self, box, minimum=60, size=5):
        mask = set()
        for x, y, rgb in self.region(box):
            if max(rgb) >= minimum:
                mask.add((x, y))
        found = []
        while mask:
            seed = mask.pop()
            stack = [seed]
            points = [seed]
            while stack:
                px, py = stack.pop()
                for nx, ny in ((px + 1, py), (px - 1, py), (px, py + 1), (px, py - 1)):
                    if (nx, ny) in mask:
                        mask.discard((nx, ny))
                        stack.append((nx, ny))
                        points.append((nx, ny))
            if len(points) >= size:
                xs = [p[0] for p in points]
                ys = [p[1] for p in points]
                found.append({'x0': min(xs), 'y0': min(ys), 'x1': max(xs), 'y1': max(ys), 'n': len(points)})
        return found

    def bands(self, box, minimum=60, gap=2):
        rows = {}
        for x, y, rgb in self.region(box):
            if max(rgb) >= minimum:
                rows.setdefault(y, []).append(x)
        bands = []
        for y in sorted(rows):
            if bands and y - bands[-1]['y1'] <= gap:
                bands[-1]['y1'] = y
                bands[-1]['xs'].extend(rows[y])
            else:
                bands.append({'y0': y, 'y1': y, 'xs': list(rows[y])})
        return [{'y0': band['y0'], 'y1': band['y1'], 'x0': min(band['xs']), 'x1': max(band['xs'])} for band in bands]


def box_colour(frame, cluster):
    picks = ((cluster['x0'] + 3, cluster['y0'] + 3),
             (cluster['x1'] - 3, cluster['y0'] + 3),
             (cluster['x0'] + 3, cluster['y1'] - 3),
             (cluster['x1'] - 3, cluster['y1'] - 3))
    return tuple(sorted(frame.pixel(x, y) for x, y in picks)[1])


def card_peak(frame, box):
    # Theme.card is the theme text at 5 percent over the black sheet, about 12..14 of 255, so a
    # card fill is a strip that is mostly that tone. Widget ink and the 16 percent faint tint of
    # a track sit outside that window and must not be read as a fill.
    x0, y0, x1, y1 = box
    middle = lambda start, end: (start + (end - start) // 5, end - (end - start) // 5)
    m0, m1 = middle(x0, x1)
    n0, n1 = middle(y0, y1)
    strips = [
        (m0, y0 + 6, m1, y0 + 8),
        (m0, y1 - 8, m1, y1 - 6),
        (x0 + 6, n0, x0 + 8, n1),
        (x1 - 8, n0, x1 - 6, n1),
    ]
    shares = []
    for strip in strips:
        values = [max(rgb) for _, _, rgb in frame.region(strip)]
        card = sum(1 for value in values if 8 <= value <= 24)
        shares.append(round(card / len(values), 3) if values else 0.0)
    return {'strips': shares, 'fill': max(shares) if shares else 0.0}


def ring_boxes(frame, box):
    # charge rings are open arcs: the bright part covers the charge level, so the ring is
    # read from its faint track instead (Theme.faint over the dark sheet is about 41 of 255)
    rows = {}
    for y in range(box[1], box[3]):
        columns = [x for x in range(box[0], box[2]) if max(frame.pixel(x, y)) >= 34]
        if columns:
            rows[y] = columns
    bands = []
    for y in sorted(rows):
        if bands and y - bands[-1][-1] <= 2:
            bands[-1].append(y)
        else:
            bands.append([y])
    rings = []
    for band in bands:
        lobes = []
        for x in sorted({x for y in band for x in rows[y]}):
            if lobes and x - lobes[-1][-1] <= 6:
                lobes[-1].append(x)
            else:
                lobes.append([x])
        for lobe in lobes:
            ys = [y for y in band for x in lobe if x in rows[y]]
            rings.append({'x0': lobe[0], 'y0': min(ys), 'x1': lobe[-1], 'y1': max(ys),
                          'width': lobe[-1] - lobe[0] + 1, 'height': max(ys) - min(ys) + 1})
    rings.sort(key=lambda entry: (entry['y0'], entry['x0']))
    return rings


command = sys.argv[1]
frame = None if command in ('diff',) else Frame(sys.argv[2])
if command == 'ink':
    box = [int(value) for value in sys.argv[3:7]]
    print(json.dumps({'count': frame.ink(box), 'bands': frame.bands(box)}))
elif command == 'bands':
    box = [int(value) for value in sys.argv[3:7]]
    print(json.dumps(frame.bands(box)))
elif command == 'peak':
    print(max(frame.pixel(int(sys.argv[3]), int(sys.argv[4]))))
elif command == 'cardfill':
    box = [int(value) for value in sys.argv[3:7]]
    print(json.dumps(card_peak(frame, box)))
elif command == 'rings':
    box = [int(value) for value in sys.argv[3:7]]
    print(json.dumps(ring_boxes(frame, box)))
elif command == 'boxes':
    box = [int(value) for value in sys.argv[3:7]]
    tiles = [entry for entry in frame.clusters(box, minimum=24, size=80)
             if entry['x1'] - entry['x0'] >= 20 and entry['y1'] - entry['y0'] >= 14]
    tiles.sort(key=lambda entry: (entry['y0'], entry['x0']))
    colours = [box_colour(frame, entry) for entry in tiles]
    majority = max(set(colours), key=colours.count) if colours else None
    accent = [entry for entry, colour in zip(tiles, colours) if colour != majority]
    faint = [entry for entry, colour in zip(tiles, colours) if colour == majority]
    widths = [entry['x1'] - entry['x0'] + 1 for entry in tiles]
    heights = [entry['y1'] - entry['y0'] + 1 for entry in tiles]
    uniform = bool(tiles) and max(widths) - min(widths) <= 2 and max(heights) - min(heights) <= 2
    print(json.dumps({'accent': accent, 'faint': faint, 'count': len(tiles),
                      'widths': widths, 'heights': heights, 'uniform': uniform}))
elif command == 'diff':
    first, second = Frame(sys.argv[2]), Frame(sys.argv[3])
    box = [int(value) for value in sys.argv[4:8]]
    diff = 0
    for x, y, rgb in first.region(box):
        if rgb != second.pixel(x, y):
            diff += 1
    print(diff)