"""Pixel helpers for the catalog fit contract.

The same raw-frame reader as catalog-fix-pixels.py, plus a slide matcher: the catalog
window scrolls, so a section of packed tile boxes is searched over a vertical range and
the offset with the most ink inside the boxes wins. Ink means any channel at 60 or more,
the same threshold the fix contract uses.

usage:
    catalog-fit-pixels.py bands FRAME X0 Y0 X1 Y1
    catalog-fit-pixels.py ink FRAME X0 Y0 X1 Y1
    catalog-fit-pixels.py bbox FRAME X0 Y0 X1 Y1
    catalog-fit-pixels.py slide FRAME ORIGIN_X BOXES_JSON Y_MIN Y_MAX
    catalog-fit-pixels.py find FRAME ORIGIN_X BOXES_JSON WANTED_JSON Y_MIN Y_MAX
    catalog-fit-pixels.py refine FRAME ORIGIN_X BOXES_JSON WANTED_JSON Y_CENTER RADIUS TOLERANCE
"""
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

    def ink(self, box, minimum=60):
        return sum(1 for y in range(max(0, box[1]), min(self.height, box[3]))
                   for x in range(max(0, box[0]), min(self.width, box[2]))
                   if max(self.pixel(x, y)) >= minimum)

    def bands(self, box, minimum=60, gap=2):
        rows = {}
        for y in range(max(0, box[1]), min(self.height, box[3])):
            for x in range(max(0, box[0]), min(self.width, box[2])):
                if max(self.pixel(x, y)) >= minimum:
                    rows.setdefault(y, []).append(x)
        bands = []
        for y in sorted(rows):
            if bands and y - bands[-1]['y1'] <= gap:
                bands[-1]['y1'] = y
                bands[-1]['xs'].extend(rows[y])
            else:
                bands.append({'y0': y, 'y1': y, 'xs': list(rows[y])})
        return [{'y0': band['y0'], 'y1': band['y1'], 'x0': min(band['xs']), 'x1': max(band['xs'])} for band in bands]


def row_ink(frame, x0, x1, y):
    base = y * frame.width
    count = 0
    for x in range(x0, x1):
        pos = (base + x) * 3
        if max(frame.rgb[pos:pos + 3]) >= 60:
            count += 1
    return count


def slide(frame, origin_x, boxes, y_min, y_max):
    per_box = []
    for box in boxes:
        x0, x1 = origin_x + box[0], origin_x + box[2]
        row_sums = [row_ink(frame, x0, x1, y)
                    for y in range(max(0, y_min + box[1]), min(frame.height, y_max + box[3]))]
        prefix = [0]
        for value in row_sums:
            prefix.append(prefix[-1] + value)
        per_box.append((box, prefix))
    best = None
    for y in range(y_min, y_max):
        total = 0
        counts = []
        for box, prefix in per_box:
            start = y - y_min
            height = box[3] - box[1]
            stop = min(start + height, len(prefix) - 1)
            start = min(start, stop)
            count = prefix[stop] - prefix[start]
            counts.append(count)
            total += count
        if best is None or total > best['total']:
            best = {'y': y, 'total': total, 'boxes': counts}
    return best


def bbox(frame, box, minimum=60):
    x0 = y0 = None
    x1 = y1 = None
    for y in range(max(0, box[1]), min(frame.height, box[3])):
        for x in range(max(0, box[0]), min(frame.width, box[2])):
            if max(frame.pixel(x, y)) >= minimum:
                if x0 is None or x < x0:
                    x0 = x
                if x1 is None or x > x1:
                    x1 = x
                if y0 is None or y < y0:
                    y0 = y
                if y1 is None or y > y1:
                    y1 = y
    if x0 is None:
        return {'found': False}
    return {'found': True, 'x0': x0, 'y0': y0, 'x1': x1, 'y1': y1}


def find(frame, origin_x, boxes, wanted, y_min, y_max):
    per_box = []
    for box in boxes:
        x0, x1 = origin_x + box[0], origin_x + box[2]
        row_sums = [row_ink(frame, x0, x1, y)
                    for y in range(max(0, y_min + box[1]), min(frame.height, y_max + box[3]))]
        prefix = [0]
        for value in row_sums:
            prefix.append(prefix[-1] + value)
        per_box.append((box, prefix))
    best = None
    for y in range(y_min, y_max):
        counts = []
        score = 0
        for box, prefix in per_box:
            start = y - y_min
            height = box[3] - box[1]
            stop = min(start + height, len(prefix) - 1)
            start = min(start, stop)
            count = prefix[stop] - prefix[start]
            counts.append(count)
            score += abs(count - wanted[len(counts) - 1])
        if best is None or score < best['score']:
            best = {'y': y, 'score': score, 'boxes': counts}
    return best


def bboxes(frame, origin_x, boxes, y):
    rels = []
    for box in boxes:
        sx, sy = origin_x + box[0], y + box[1]
        bb = bbox(frame, [sx, sy, origin_x + box[2], y + box[3]])
        if not bb.get('found'):
            return None
        rels.append([bb['x0'] - sx, bb['y0'] - sy, bb['x1'] - sx, bb['y1'] - sy])
    return rels


def refine(frame, origin_x, boxes, wanted, y_center, radius, tolerance):
    for y in range(y_center - radius, y_center + radius + 1):
        rels = bboxes(frame, origin_x, boxes, y)
        if rels is None:
            continue
        if all(max(abs(got - want) for got, want in zip(tile, expect)) <= tolerance
               for tile, expect in zip(rels, wanted)):
            return {'y': y, 'rels': rels}
    return None


command = sys.argv[1]
frame = Frame(sys.argv[2])
if command == 'bands':
    print(json.dumps(frame.bands([int(value) for value in sys.argv[3:7]])))
elif command == 'ink':
    print(json.dumps({'count': frame.ink([int(value) for value in sys.argv[3:7]])}))
elif command == 'bbox':
    print(json.dumps(bbox(frame, [int(value) for value in sys.argv[3:7]])))
elif command == 'slide':
    print(json.dumps(slide(frame, int(sys.argv[3]), json.loads(sys.argv[4]), int(sys.argv[5]), int(sys.argv[6]))))
elif command == 'find':
    print(json.dumps(find(frame, int(sys.argv[3]), json.loads(sys.argv[4]), json.loads(sys.argv[5]), int(sys.argv[6]), int(sys.argv[7]))))
elif command == 'refine':
    result = refine(frame, int(sys.argv[3]), json.loads(sys.argv[4]), json.loads(sys.argv[5]), int(sys.argv[6]), int(sys.argv[7]), int(sys.argv[8]))
    print(json.dumps(result))
else:
    raise SystemExit(__doc__)
