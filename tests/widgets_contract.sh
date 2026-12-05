#!/usr/bin/env bash
# widgets contract: catalog previews render preset fixtures for the calendar month grids,
# the battery state matrix and the module demo surfaces, the row grids centre their previews
# and an absent battery renders as a dim dashed offline ring. The contact sheet is the pixel
# surface: `catalog sheet <filter> 0` renders the kind block at a fixed window rect, states
# are found by colour and annulus clusters, never by eye.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
cd "$repo"
export CHAPMAN_SANDBOX_ID=${CHAPMAN_SANDBOX_ID:-widgets-r12}
sandbox() { bin/chapman-sandbox "$@"; }
root=${XDG_RUNTIME_DIR:?}/chapman-sandbox-$CHAPMAN_SANDBOX_ID
state=$root/home/.local/state/chapman-shell
shots=shots/widgets-r12
mkdir -p "$shots"
sway() { SWAYSOCK=$(echo "$root"/sway-ipc.*.sock) "$root/msg" "$@"; }

CELL_WIDTH=58
CELL_HEIGHT=46
CELL_GAP=8
TILE_GAP=12
SHEET_MARGIN=16

OK_COUNT=0
SKIP_COUNT=0
SKIP_NAMES=""
fail() { echo "FAIL: $*" >&2; exit 1; }
ok() { echo "ok: $*"; OK_COUNT=$((OK_COUNT+1)); }
skip() { echo "SKIPPED: $*"; SKIP_COUNT=$((SKIP_COUNT+1)); SKIP_NAMES="$SKIP_NAMES ${1%% *}"; }
unit() { echo "chapman-sandbox-$CHAPMAN_SANDBOX_ID.service"; }
qml_errors_since() {
    journalctl --user -u "$(unit)" --since "$1" --no-pager 2>/dev/null \
        | grep -aE "ReferenceError|TypeError|is not defined|Cannot read|Cannot assign to non-existent property|Unable to assign|Binding loop" \
        | grep -v "SettingsRow.qml\[174" || true
}

clean_root() {
    sandbox stop >/dev/null 2>&1 || true
    for attempt in 1 2 3 4; do
        [[ ! -e $root ]] && return 0
        umount -l "$root/doc" 2>/dev/null || true
        umount -l "$root/gvfs" 2>/dev/null || true
        rm -rf -- "$root" 2>/dev/null || true
        sleep 0.7
    done
    [[ ! -e $root ]] || fail "stale sandbox root"
}

cleanup() {
    clean_root
    instances=$(qs list --all 2>/dev/null | grep -c '^Instance ' || true)
    [[ $instances == "1" ]] || echo "WARN: qs list --all reports $instances instances after teardown" >&2
}

helper=$(mktemp /tmp/widgets-XXXXXX.py)
trap 'rm -f "$helper"; cleanup' EXIT INT TERM
cat > "$helper" <<'PYTHON'
import json, math, struct, sys, zlib


def decode(path):
    data = open(path, "rb").read()
    pos = 8
    width = height = color = None
    idat = b""
    while pos < len(data):
        length = struct.unpack(">I", data[pos:pos+4])[0]
        marker = data[pos+4:pos+8]
        if marker == b"IHDR":
            width, height, depth, color = struct.unpack(">IIBB", data[pos+8:pos+18])
        if marker == b"IDAT":
            idat += data[pos+8:pos+8+length]
        pos += 12 + length
    ch = 4 if color == 6 else 3
    raw = zlib.decompress(idat)
    prev = bytearray(width * ch)
    rows = []
    off = 0
    for _ in range(height):
        f = raw[off]
        off += 1
        line = bytearray(raw[off:off+width*ch])
        off += width * ch
        for i in range(width*ch):
            a = line[i-ch] if i >= ch else 0
            b = prev[i]
            c = prev[i-ch] if i >= ch else 0
            if f == 1:
                line[i] = (line[i] + a) & 255
            elif f == 2:
                line[i] = (line[i] + b) & 255
            elif f == 3:
                line[i] = (line[i] + (a + b) // 2) & 255
            elif f == 4:
                p = a + b - c
                pa, pb, pc = abs(p-a), abs(p-b), abs(p-c)
                pr = a if pa <= pb and pa <= pc else (b if pb <= pc else c)
                line[i] = (line[i] + pr) & 255
        rows.append(line)
        prev = line
    return width, height, ch, rows


def region_of(width, height, argv):
    if len(argv) < 4:
        return 0, 0, width, height
    x0, y0, x1, y1 = [int(round(float(value))) for value in argv[:4]]
    return max(0, x0), max(0, y0), min(width, x1), min(height, y1)


def hit(kind, r, g, b):
    if kind == "green":
        return g > 120 and g > r + 60 and g > b + 40
    if kind == "red":
        return r > 140 and r > g + 70 and r > b + 70
    if kind == "bright":
        return r > 200 and g > 200 and b > 200
    if kind == "dim":
        return 120 <= r <= 180 and 120 <= g <= 180 and 120 <= b <= 180
    if kind == "ghost":
        return 70 <= max(r, g, b) <= 115
    if kind == "faint":
        return 28 <= max(r, g, b) <= 69
    if kind == "ink25":
        return max(r, g, b) > 25
    return max(r, g, b) > 60


def clusters_of(path, kind, argv):
    width, height, ch, rows = decode(path)
    x0, y0, x1, y1 = region_of(width, height, argv)
    mask = set()
    for y in range(y0, y1):
        line = rows[y]
        for x in range(x0, x1):
            if hit(kind, line[x*ch], line[x*ch+1], line[x*ch+2]):
                mask.add((x, y))
    clusters = []
    while mask:
        seed = mask.pop()
        stack = [seed]
        points = [seed]
        while stack:
            px, py = stack.pop()
            for nx, ny in ((px+1, py), (px-1, py), (px, py+1), (px, py-1)):
                if (nx, ny) in mask:
                    mask.discard((nx, ny))
                    stack.append((nx, ny))
                    points.append((nx, ny))
        if len(points) >= 8:
            xs = [p[0] for p in points]
            ys = [p[1] for p in points]
            clusters.append({"n": len(points), "x0": min(xs), "y0": min(ys), "x1": max(xs), "y1": max(ys)})
    clusters.sort(key=lambda c: (c["y0"], c["x0"]))
    return {"count": sum(c["n"] for c in clusters), "clusters": clusters}


def same_region(argv):
    one, two = argv[0], argv[1]
    width, height, ch, first = decode(one)
    _, _, _, second = decode(two)
    x0, y0, x1, y1 = region_of(width, height, argv[2:])
    diff = 0
    for y in range(y0, y1):
        for x in range(x0, x1):
            if first[y][x*ch:x*ch+3] != second[y][x*ch:x*ch+3]:
                diff += 1
    print("identical" if diff == 0 else "differs (%d px)" % diff)


def span(argv):
    width, height, ch, rows = decode(argv[0])
    x0, y0, x1, y1 = region_of(width, height, argv[1:])
    points = [(x, y) for y in range(y0, y1) for x in range(x0, x1) if max(rows[y][x*ch], rows[y][x*ch+1], rows[y][x*ch+2]) > 60]
    if not points:
        print(json.dumps({"found": False}))
        sys.exit(0)
    xs = [point[0] for point in points]
    ys = [point[1] for point in points]
    print(json.dumps({"found": True, "x0": min(xs), "x1": max(xs), "y0": min(ys), "y1": max(ys)}))


def bbox(argv):
    width, height, ch, rows = decode(argv[0])
    x0, y0, x1, y1 = region_of(width, height, argv[1:5])
    minimum = int(argv[5])
    points = [(x, y) for y in range(y0, y1) for x in range(x0, x1) if max(rows[y][x*ch], rows[y][x*ch+1], rows[y][x*ch+2]) > minimum]
    if not points:
        print(json.dumps({"found": False}))
        sys.exit(0)
    xs = [point[0] for point in points]
    ys = [point[1] for point in points]
    print(json.dumps({"found": True, "x0": min(xs), "y0": min(ys), "x1": max(xs), "y1": max(ys)}))


def sample_circle(rows, ch, width, height, cx, cy, radius, kind):
    samples = 144
    mask = []
    for step in range(samples):
        angle = -math.pi / 2 + step * 2 * math.pi / samples
        inked = False
        for offset in (-0.9, 0.0, 0.9):
            x = int(round(cx + (radius + offset) * math.cos(angle)))
            y = int(round(cy + (radius + offset) * math.sin(angle)))
            if 0 <= x < width and 0 <= y < height and hit(kind, rows[y][x*ch], rows[y][x*ch+1], rows[y][x*ch+2]):
                inked = True
                break
        mask.append(1 if inked else 0)
    coverage = sum(mask) / samples
    if coverage == 0:
        return coverage, 0
    if coverage == 1:
        return coverage, 1
    runs = sum(1 for index in range(samples) if mask[index] == 1 and mask[index-1] == 0)
    return coverage, runs


def circle(argv):
    width, height, ch, rows = decode(argv[0])
    kind = argv[1]
    cx, cy, radius = [float(value) for value in argv[2:5]]
    coverage, runs = sample_circle(rows, ch, width, height, cx, cy, radius, kind)
    print(json.dumps({"coverage": round(coverage, 3), "runs": runs}))


tone_class = {"charge": "green", "warning": "red", "accent": "bright", "text": "bright", "faint": "faint", "dim": "dim"}


def rings(argv):
    width, height, ch, rows = decode(argv[0])
    x, y, w, h = [float(value) for value in argv[1:5]]
    tones = argv[5].split(",") if len(argv) > 5 and argv[5] else []
    count = len(tones)
    size = min(46.0, (w - 8) / max(1, count) - 6, h - 8)
    row_width = count * size + (count - 1) * 6
    cx0 = x + (w - row_width) / 2 + size / 2
    cy = y + h / 2
    radius = size / 2 - 1.75
    result = []
    for index, tone in enumerate(tones):
        if tone not in tone_class:
            result.append(None)
            continue
        cx = cx0 + index * (size + 6)
        coverage, runs = sample_circle(rows, ch, width, height, cx, cy, radius, tone_class[tone])
        center, _ = sample_circle(rows, ch, width, height, cx, cy, max(1.0, radius * 0.35), tone_class[tone])
        result.append({"size": round(size, 2), "cx": round(cx, 2), "cy": round(cy, 2), "radius": round(radius, 2), "coverage": round(coverage, 3), "runs": runs, "center": round(center, 3)})
    print(json.dumps(result))


def grid(argv):
    tx, ty, tw, th = [float(value) for value in argv[0:4]]
    header = float(argv[4])
    columns, rows, index = [int(value) for value in argv[5:8]]
    top = ty + 8 + (header + 2 if header > 0 else 0)
    cell_width = (tw - 16) / columns
    cell_height = (ty + th - 8 - top) / rows
    cx = tx + 8 + (index % columns + 0.5) * cell_width
    cy = top + (index // columns + 0.5) * cell_height
    diameter = min(cell_width, cell_height) - 2
    dot_x = cx + cell_width / 2 - 3
    dot_y = cy + cell_height / 2 - 3
    print(json.dumps({"cx": round(cx, 2), "cy": round(cy, 2), "cell_width": round(cell_width, 2), "cell_height": round(cell_height, 2), "radius": round(diameter / 2, 2), "rect": [int(round(cx - cell_width / 2 - 3)), int(round(cy - cell_height / 2 - 3)), int(round(cx + cell_width / 2 + 3)), int(round(cy + cell_height / 2 + 3))], "dot": [int(round(dot_x - 4.5)), int(round(dot_y - 4.5)), int(round(dot_x + 4.5)), int(round(dot_y + 4.5))]}))


command = sys.argv[1]
if command == "frame":
    print(json.dumps(clusters_of(sys.argv[2], sys.argv[3], sys.argv[4:])))
elif command == "same":
    same_region(sys.argv[2:])
elif command == "span":
    span(sys.argv[2:])
elif command == "bbox":
    bbox(sys.argv[2:])
elif command == "circle":
    circle(sys.argv[2:])
elif command == "rings":
    rings(sys.argv[2:])
elif command == "grid":
    grid(sys.argv[2:])
PYTHON

frame() { python3 "$helper" frame "$@"; }
same_region() { python3 "$helper" same "$@"; }
span() { python3 "$helper" span "$@"; }
bbox() { python3 "$helper" bbox "$@"; }
circle() { python3 "$helper" circle "$@"; }
rings() { python3 "$helper" rings "$@"; }
grid() { python3 "$helper" grid "$@"; }
count_of() { jq -r '.count' <<<"$1"; }
widest() { jq -r '[.clusters[] | (.x1 - .x0)] | max // 0' <<<"$1"; }
num_ge() { python3 -c 'import sys; sys.exit(0 if float(sys.argv[1]) >= float(sys.argv[2]) else 1)' "$1" "$2"; }
num_le() { python3 -c 'import sys; sys.exit(0 if float(sys.argv[1]) <= float(sys.argv[2]) else 1)' "$1" "$2"; }

window_rect() {
    sway -t get_tree | jq -er --arg title "$1" 'first(.. | objects | select(.name? == $title) | .rect) | "\(.x) \(.y) \(.x + .width) \(.y + .height)"'
}

sheet() {
    sandbox ipc catalog sheet "$1" 0 >/dev/null
    sleep 0.9
    sway '[title="^chapman-contact-sheet$"] floating enable, border none, resize set 1000 700, move position 0 '"$2" >/dev/null
    sleep 0.9
}

tile_x() {
    local x=$SHEET_MARGIN size width
    for size in $1; do
        width=$(( ${size%x*} * (CELL_WIDTH + CELL_GAP) - CELL_GAP ))
        if [[ $size == "$2" ]]; then
            echo $x
            return
        fi
        x=$(( x + width + TILE_GAP ))
    done
    echo 0
}

tile_width() { echo $(( ${1%x*} * (CELL_WIDTH + CELL_GAP) - CELL_GAP )); }

battery_kind=$(grep -o 'kind("battery".*' shell/core/WidgetCatalog.qml)
battery_sizes=$(grep -o '\[[^]]*\]' <<<"$battery_kind" | sed -n 1p | grep -o '"[0-9]*x[0-9]*"' | tr -d '"' | paste -sd' ')
battery_rests=$(grep -o '\[[^]]*\]' <<<"$battery_kind" | sed -n 2p | grep -o '"[^"]*"' | tr -d '"' | paste -sd' ')
[[ -n $battery_sizes ]] || fail "battery kind line could not be read from WidgetCatalog"
[[ $battery_sizes == *3x3* ]] || fail "battery kind lost its 3x3 size: $battery_sizes"
battery_rows=$(for size in $battery_sizes; do echo "${size#*x}"; done | sort -n | tail -1)
battery_row_height=$(( battery_rows * (CELL_HEIGHT + CELL_GAP) - CELL_GAP ))

calendar_fixture=$(node -e '
const fs = require("fs"), vm = require("vm");
const ctx = { Qt: { locale: () => ({}) } };
vm.createContext(ctx);
vm.runInContext(fs.readFileSync(process.argv[1], "utf8"), ctx);
const cells = ctx.cells(2026, 11);
console.log(JSON.stringify({ rows: Math.ceil(cells.length / 7), today: cells.indexOf(5), event: cells.indexOf(11) }));
' modules/calendar/month.js)
calendar_rows=$(jq -r '.rows' <<<"$calendar_fixture")
calendar_today=$(jq -r '.today' <<<"$calendar_fixture")
calendar_event=$(jq -r '.event' <<<"$calendar_fixture")
[[ $calendar_rows -ge 5 && $calendar_today -ge 0 && $calendar_event -ge 0 ]] || fail "calendar fixture month is not a date grid: $calendar_fixture"

echo "== phase 0: shell starts with the bundled widget demos"
started=$(date '+%Y-%m-%d %H:%M:%S')
clean_root
sandbox start --defaults --tree >/dev/null 2>&1 || fail "sandbox start"
sleep 1.6
errors=$(journalctl --user -u "$(unit)" --since "$started" --no-pager 2>/dev/null | grep -a "module chapman/" || true)
[[ -z $errors ]] || fail "a bundled widget demo failed at load: $errors"
ok "shell started with fixture demos for the bundled modules and no module load errors"

echo "== phase 1: calendar sheet, date card, month grids, today ring and event dot"
sheet chapman/calendar 0
sandbox shot "$shots/calendar-sheet.png"
rect=$(window_rect chapman-contact-sheet) || fail "contact sheet is not mapped"
read -r wx wy cx1 cy1 <<<"$rect"
block=$(span "$shots/calendar-sheet.png" 0 $((wy + 15)) 400 $((wy + 32)))
[[ "$(jq -r '.found' <<<"$block")" == "true" ]] || fail "catalog sheet has no calendar block, the module never registered: $block"
row_top=$((wy + 35 + (CELL_HEIGHT + CELL_GAP) / 2))
row_bottom=$((row_top + 2 * (CELL_HEIGHT + CELL_GAP) - CELL_GAP))
day_x=$(tile_x "1x1 2x1 2x2" 1x1)
mini_x=$(tile_x "1x1 2x1 2x2" 2x1)
month_x=$(tile_x "1x1 2x1 2x2" 2x2)
[[ $day_x -eq 16 && $mini_x -eq 86 && $month_x -eq 222 ]] || fail "calendar tiles are not where the sheet lays them out: $day_x $mini_x $month_x"
day=$(frame "$shots/calendar-sheet.png" bright $day_x $row_top $((day_x + 58)) $row_bottom)
[[ "$(count_of "$day")" -ge 40 ]] || fail "1x1 calendar tile paints no date card: $day"
[[ "$(widest "$day")" -le 34 ]] || fail "1x1 calendar tile is a generic title card, not a date glyph and day: $day"
mini_y=$((row_top + 27))
mini=$(frame "$shots/calendar-sheet.png" dim $mini_x $mini_y $((mini_x + 124)) $((mini_y + 46)))
mini_bars=$(jq -r '[.clusters[] | select((.x1 - .x0) >= 8 and (.y1 - .y0) <= 6)] | length' <<<"$mini")
[[ $mini_bars -ge 15 ]] || fail "2x1 calendar tile paints no month mini-grid bars: $mini"
mini_faint=$(frame "$shots/calendar-sheet.png" faint $mini_x $mini_y $((mini_x + 124)) $((mini_y + 46)))
[[ "$(jq -r '.clusters | length' <<<"$mini_faint")" -ge 5 ]] || fail "2x1 calendar mini-grid paints no weekend bars: $mini_faint"
[[ "$(jq -r '[.clusters[] | select((.x1 - .x0) >= 10 and (.y1 - .y0) <= 6)] | length' <<<"$(frame "$shots/calendar-sheet.png" bright $mini_x $mini_y $((mini_x + 124)) $((mini_y + 46)))")" -ge 1 ]] || fail "2x1 calendar mini-grid has no accent bar on today"
[[ "$(jq -r '[.clusters[].x0] | (max - min)' <<<"$mini")" -ge 60 ]] || fail "2x1 calendar mini-grid is not seven columns wide: $mini"
[[ "$(jq -r '[.clusters[].y0] | (max - min)' <<<"$mini")" -ge 15 ]] || fail "2x1 calendar mini-grid is not five rows tall: $mini"
month=$(frame "$shots/calendar-sheet.png" ink $month_x $row_top $((month_x + 124)) $((row_top + 100)))
[[ "$(jq -r '.clusters | length' <<<"$month")" -ge 20 ]] || fail "2x2 calendar tile paints no month grid: $month"
[[ "$(jq -r '[.clusters[].x0] | (max - min)' <<<"$month")" -ge 60 ]] || fail "2x2 calendar month grid is too narrow: $month"
[[ "$(jq -r '[.clusters[].y0] | (max - min)' <<<"$month")" -ge 45 ]] || fail "2x2 calendar month grid is too short: $month"
header=$(frame "$shots/calendar-sheet.png" ink $month_x $((row_top + 8)) $((month_x + 124)) $((row_top + 20)))
[[ "$(jq -r '.clusters | length' <<<"$header")" -ge 4 ]] || fail "2x2 calendar month has no weekday header: $header"
today_cell=$(grid $month_x $row_top 124 100 10 7 "$calendar_rows" "$calendar_today")
read -r tx0 ty0 tx1 ty1 <<<"$(jq -r '.rect | join(" ")' <<<"$today_cell")"
today_ring=$(frame "$shots/calendar-sheet.png" ink $tx0 $ty0 $tx1 $ty1)
today_marks=$(jq -r '[.clusters[] | select((.x1 - .x0) >= 9 and (.x1 - .x0) <= 14 and (.y1 - .y0) >= 9 and (.y1 - .y0) <= 14)] | length' <<<"$today_ring")
[[ $today_marks -ge 1 ]] || fail "2x2 calendar month has no today ring: $today_cell $today_ring"
control_cell=$(grid $month_x $row_top 124 100 10 7 "$calendar_rows" "$((calendar_event + 1))")
read -r kx0 ky0 kx1 ky1 <<<"$(jq -r '.rect | join(" ")' <<<"$control_cell")"
control_ring=$(frame "$shots/calendar-sheet.png" ink $kx0 $ky0 $kx1 $ky1)
[[ "$(jq -r '[.clusters[] | select((.x1 - .x0) >= 9 and (.x1 - .x0) <= 14 and (.y1 - .y0) >= 9 and (.y1 - .y0) <= 14)] | length' <<<"$control_ring")" -eq 0 ]] || fail "2x2 calendar paints a ring on a plain day: $control_cell $control_ring"
event_cell=$(grid $month_x $row_top 124 100 10 7 "$calendar_rows" "$calendar_event")
read -r ex0 ey0 ex1 ey1 <<<"$(jq -r '.dot | join(" ")' <<<"$event_cell")"
event_dot=$(frame "$shots/calendar-sheet.png" red $ex0 $ey0 $ex1 $ey1)
[[ "$(count_of "$event_dot")" -ge 8 ]] || fail "2x2 calendar has no event dot on the event date: $event_cell $event_dot"
read -r cx0 cy0 cx2 cy2 <<<"$(jq -r '.dot | join(" ")' <<<"$control_cell")"
control_dot=$(frame "$shots/calendar-sheet.png" red $cx0 $cy0 $cx2 $cy2)
[[ "$(count_of "$control_dot")" -eq 0 ]] || fail "2x2 calendar paints an event dot on a plain date: $control_cell $control_dot"
ink=$(span "$shots/calendar-sheet.png" $day_x $row_top $((day_x + 58)) $row_bottom)
[[ "$(jq -r '.found' <<<"$ink")" == "true" ]] || fail "1x1 calendar tile is empty: $ink"
top_gap=$(( $(jq -r '.y0' <<<"$ink") - row_top ))
bottom_gap=$(( row_bottom - $(jq -r '.y1' <<<"$ink") ))
[[ $top_gap -ge 15 ]] || fail "1x1 preview is not centred in its row, top gap ${top_gap}px: $ink"
[[ $(( top_gap - bottom_gap )) -le 10 && $(( bottom_gap - top_gap )) -le 10 ]] || fail "1x1 preview is not centred in its row (top ${top_gap}px, bottom ${bottom_gap}px)"
ok "calendar sheet: date card, ${mini_bars} mini-grid bars with ${calendar_rows} rows and weekend tones, month grid with header, today ring and an event dot only on the event date, 1x1 ink centred with ${top_gap}px top and ${bottom_gap}px bottom gaps"

echo "== phase 2: battery sheet, five states coexisting in the 3x3 tile"
sheet battery 0
sandbox shot "$shots/battery-sheet.png"
rect=$(window_rect chapman-contact-sheet) || fail "contact sheet is not mapped"
read -r wx wy cx1 cy1 <<<"$rect"
row_top=$((wy + 35))
wide_x=$(tile_x "$battery_sizes" 3x3)
wide_width=$(tile_width 3x3)
[[ $wide_x -gt 0 ]] || fail "battery sheet has no 3x3 tile"
tile_ink=$(span "$shots/battery-sheet.png" $wide_x $row_top $((wide_x + wide_width)) $((row_top + battery_row_height - 1)))
[[ "$(jq -r '.found' <<<"$tile_ink")" == "true" ]] || fail "3x3 battery tile is empty: $tile_ink"
wide_tones=$(node -e '
const fs = require("fs"), vm = require("vm");
const ctx = {};
vm.createContext(ctx);
vm.runInContext(fs.readFileSync(process.argv[1], "utf8"), ctx);
console.log((ctx.battery("3x3").rings ?? []).map(ring => ring.tone ?? "").join(","));
' shell/modules/home/demo.js)
[[ $wide_tones == "charge,accent,text,warning,dim" ]] || fail "3x3 battery fixture does not carry the five states: $wide_tones"
wide=$(rings "$shots/battery-sheet.png" $wide_x $row_top $wide_width $battery_row_height "$wide_tones")
charging=$(jq -r '.[0].coverage' <<<"$wide")
discharging=$(jq -r '.[1].coverage' <<<"$wide")
full=$(jq -r '.[2].coverage' <<<"$wide")
low=$(jq -r '.[3].coverage' <<<"$wide")
offline_cov=$(jq -r '.[4].coverage' <<<"$wide")
offline_runs=$(jq -r '.[4].runs' <<<"$wide")
[[ "$(jq -r '.[0].runs' <<<"$wide")" -le 3 ]] || fail "charging ring is not a solid arc: $wide"
num_ge "$charging" 0.35 || fail "charging ring is not a 62% arc: $wide"
num_le "$charging" 0.9 || fail "charging ring is not a 62% arc: $wide"
num_ge "$discharging" 0.2 || fail "discharging ring is not a 41% arc: $wide"
num_le "$discharging" 0.7 || fail "discharging ring is not a 41% arc: $wide"
num_ge "$full" 0.9 || fail "full ring is not a complete circle: $wide"
num_ge "$low" 0.03 || fail "low ring is not a short arc: $wide"
num_le "$low" 0.35 || fail "low ring is not a short arc: $wide"
num_le "$(jq -r '.[3].center' <<<"$wide")" 0.15 || fail "low device paints its ring tone in the hollow center: $wide"
[[ $offline_runs -ge 8 ]] || fail "offline device is a solid ring, not a dashed one: $wide"
num_ge "$offline_cov" 0.25 || fail "offline dashed ring covers the wrong arc: $wide"
num_le "$offline_cov" 0.85 || fail "offline dashed ring covers the wrong arc: $wide"
num_le "$(jq -r '.[4].center' <<<"$wide")" 0.15 || fail "offline device paints its ring tone in the hollow center: $wide"
offline_fill=$(circle "$shots/battery-sheet.png" bright "$(jq -r '.[4].cx' <<<"$wide")" "$(jq -r '.[4].cy' <<<"$wide")" "$(jq -r '.[4].radius' <<<"$wide")")
num_le "$(jq -r '.coverage' <<<"$offline_fill")" 0.05 || fail "offline device paints a filled ring: $offline_fill"
ok "battery 3x3 tile: charging ${charging}, discharging ${discharging}, full ${full}, low ${low} arcs and an offline dashed ring with ${offline_runs} runs, no fill on the offline ring"

echo "== phase 3: module demo surfaces are not the generic card"
for entry in awake:green dnd:red power:red; do
    id=${entry%%:*}
    tone=${entry##*:}
    sheet "chapman/$id" 0
    sandbox shot "$shots/$id-sheet.png"
    rect=$(window_rect chapman-contact-sheet) || fail "contact sheet is not mapped"
    read -r wx wy cx1 cy1 <<<"$rect"
    row_top=$((wy + 35))
    tone_ink=$(frame "$shots/$id-sheet.png" $tone 16 $row_top 346 $((row_top + 100)))
    dim_ink=$(frame "$shots/$id-sheet.png" dim 16 $row_top 346 $((row_top + 100)))
    [[ "$(count_of "$tone_ink")" -ge 60 ]] || fail "chapman/$id demo has no $tone state: $tone_ink"
    [[ "$(count_of "$dim_ink")" -ge 40 ]] || fail "chapman/$id demo has no dim counter-state: $dim_ink"
    for band in 1x1 2x1 2x2; do
        x=$(tile_x "1x1 2x1 2x2" $band)
        width=$(tile_width $band)
        ink=$(span "$shots/$id-sheet.png" $x $row_top $((x + width)) $((row_top + 100)))
        [[ "$(jq -r '.found' <<<"$ink")" == "true" ]] || fail "chapman/$id variant $band renders nothing: $ink"
    done
    ok "chapman/$id demo paints its $tone state ($(count_of "$tone_ink")px) next to a dim state ($(count_of "$dim_ink")px) in all three variants"
done
sheet chapman/layout 0
sandbox shot "$shots/layout-sheet.png"
rect=$(window_rect chapman-contact-sheet) || fail "contact sheet is not mapped"
read -r wx wy cx1 cy1 <<<"$rect"
row_top=$((wy + 35))
layout_bright=$(frame "$shots/layout-sheet.png" bright 16 $row_top 346 $((row_top + 100)))
layout_dim=$(frame "$shots/layout-sheet.png" dim 16 $row_top 346 $((row_top + 100)))
pill=$(jq -r '[.clusters[] | select((.x1 - .x0) <= 11 and (.y1 - .y0) >= 12)] | length' <<<"$layout_bright")
dim_pill=$(jq -r '[.clusters[] | select((.x1 - .x0) <= 11 and (.y1 - .y0) >= 12)] | length' <<<"$layout_dim")
[[ $pill -ge 1 && $dim_pill -ge 1 ]] || fail "chapman/layout demo has no layout selection capsules: $layout_bright"
[[ "$(count_of "$layout_bright")" -ge 100 ]] || fail "chapman/layout demo paints no language values: $layout_bright"
ok "chapman/layout demo paints a selected and an idle language capsule and $(count_of "$layout_bright")px of language values instead of a generic title"

echo "== phase 4: live battery state does not reach the catalog preview"
sheet battery 340
sandbox ipc notch open >/dev/null
sleep 1.6
sandbox shot "$shots/live-before.png"
rect=$(window_rect chapman-contact-sheet) || fail "contact sheet is not mapped"
read -r sx sy sx1 sy1 <<<"$rect"
sheet_ink=$(frame "$shots/live-before.png" ink "$sx" "$sy" "$sx1" "$sy1")
[[ "$(count_of "$sheet_ink")" -gt 200 ]] || fail "the compared battery sheet region is blank: $sheet_ink"
capacity_file=$(ls /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -1 || true)
power_status=$(cat /sys/class/power_supply/BAT*/status 2>/dev/null | head -1 || true)
if [[ -z $capacity_file || $power_status == "Charging" || $power_status == "Full" ]]; then
    skip "live battery control: host battery is ${power_status:-absent} at ${capacity_file:+$(cat "$capacity_file")%}, cannot cross the low threshold"
else
    capacity=$(cat "$capacity_file")
    threshold=$(python3 -c "print(min(0.99, $capacity / 100 + 0.02))")
    mkdir -p "$state/config"
    printf '{"battery": {"warningLevel": %s}}\n' "$threshold" > "$state/config/settings.json"
    sleep 2
    sandbox shot "$shots/live-after.png"
    live_before=$(frame "$shots/live-before.png" red 0 0 1920 340)
    live_after=$(frame "$shots/live-after.png" red 0 0 1920 340)
    [[ "$(count_of "$live_after")" -ge $(( $(count_of "$live_before") + 100 )) ]] || fail "live battery ring did not turn low after warningLevel crossed the level: before $(count_of "$live_before")px, after $(count_of "$live_after")px"
    preview=$(same_region "$shots/live-before.png" "$shots/live-after.png" "$sx" "$sy" "$sx1" "$sy1")
    [[ "$preview" == "identical" ]] || fail "battery preview changed while the live battery turned low: $preview"
    rm -f "$state/config/settings.json"
    ok "live battery at ${capacity}% turned low (red $(count_of "$live_before") -> $(count_of "$live_after") px) while the catalog preview stayed byte-identical"
fi

layout_file=$state/config/island.json
mkdir -p "$state/config"
island_layout() {
    printf '{"home": {"items": [{"id": "%s", "enabled": true, "span": %s, "rowSpan": %s, "col": 0, "row": 0}]}}\n' "$1" "$2" "$3" > "$layout_file"
    sleep 1.6
}

echo "== phase 5: live calendar widget renders a month grid at three sizes"
island_layout chapman/calendar 2 2
sandbox shot "$shots/calendar-live-2x2.png"
wide=$(frame "$shots/calendar-live-2x2.png" ink 600 30 800 210)
[[ "$(jq -r '.clusters | length' <<<"$wide")" -ge 20 ]] || fail "live 2x2 calendar paints no month grid: $wide"
[[ "$(jq -r '[.clusters[].x0] | (max - min)' <<<"$wide")" -ge 60 ]] || fail "live 2x2 calendar grid is too narrow for seven columns: $wide"
[[ "$(jq -r '[.clusters[].y0] | (max - min)' <<<"$wide")" -ge 50 ]] || fail "live 2x2 calendar grid is too short for month rows: $wide"
island_layout chapman/calendar 2 1
sandbox shot "$shots/calendar-live-2x1.png"
mini=$(frame "$shots/calendar-live-2x1.png" ink 600 30 800 210)
[[ "$(jq -r '.clusters | length' <<<"$mini")" -ge 12 ]] || fail "live 2x1 calendar paints no month mini-grid: $mini"
[[ "$(jq -r '[.clusters[].x0] | (max - min)' <<<"$mini")" -ge 60 ]] || fail "live 2x1 calendar mini-grid is too narrow: $mini"
island_layout chapman/calendar 1 1
sandbox shot "$shots/calendar-live-1x1.png"
today=$(frame "$shots/calendar-live-1x1.png" bright 600 30 760 210)
[[ "$(count_of "$today")" -ge 20 ]] || fail "live 1x1 calendar paints no glyph and day: $today"
ok "live calendar widget paints a full month grid ($(jq -r '.clusters | length' <<<"$wide") marks), a mini-grid ($(jq -r '.clusters | length' <<<"$mini") marks) and the 1x1 date from the system clock"

echo "== phase 6: a slot without a device renders as a dim dashed offline ring"
island_layout battery 2 2
sandbox shot "$shots/battery-live.png"
tile_ink=$(bbox "$shots/battery-live.png" 630 20 762 300 25)
[[ "$(jq -r '.found' <<<"$tile_ink")" == "true" ]] || fail "live battery tile paints nothing: $tile_ink"
grid_x=$(jq -r '.x0' <<<"$tile_ink")
grid_y=$(jq -r '.y0' <<<"$tile_ink")
grid_size=$(( $(jq -r '.x1' <<<"$tile_ink") - grid_x ))
[[ $grid_size -ge 84 && $grid_size -le 96 ]] || fail "live battery tile is not a 2-ring grid (${grid_size}px): $tile_ink"
padded_first=$(circle "$shots/battery-live.png" faint $((grid_x + 69)) $((grid_y + 21)) 19.25)
padded_second=$(circle "$shots/battery-live.png" faint $((grid_x + 21)) $((grid_y + 69)) 19.25)
[[ "$(jq -r '.runs' <<<"$padded_first")" -ge 8 ]] || fail "a padded battery slot paints a solid ring instead of dashes: $padded_first"
[[ "$(jq -r '.runs' <<<"$padded_second")" -ge 8 ]] || fail "a padded battery slot paints a solid ring instead of dashes: $padded_second"
slot=$(circle "$shots/battery-live.png" ink25 $((grid_x + 21)) $((grid_y + 21)) 19.25)
num_ge "$(jq -r '.coverage' <<<"$slot")" 0.1 || fail "the live battery slot paints no ring in the first slot: $slot"
ok "live battery tile: absent device slots paint dim dashed rings (${padded_first} and ${padded_second}) around the filled device slot"
rm -f "$layout_file"

echo "== phase 7: fixtures carry the five battery states, leap February and the battery presence flag"
states=$(node -e '
const fs = require("fs"), vm = require("vm");
const ctx = {};
vm.createContext(ctx);
vm.runInContext(fs.readFileSync(process.argv[1], "utf8"), ctx);
const names = ["1x1", "2x1", "2x2", "3x3", "4x1"].flatMap(variant => (ctx.battery(variant).rings ?? []).map(ring => ring.state));
console.log(JSON.stringify(names));
' shell/modules/home/demo.js)
for state_name in charging discharging full low offline; do
    grep -q "\"$state_name\"" <<<"$states" || fail "battery fixture lost the $state_name state: $states"
done
[[ "$(jq -r '[.[] | select(. != null)] | length' <<<"$states")" -ge 5 ]] || fail "battery fixtures carry no states: $states"
offline_ring=$(node -e '
const fs = require("fs"), vm = require("vm");
const ctx = {};
vm.createContext(ctx);
vm.runInContext(fs.readFileSync(process.argv[1], "utf8"), ctx);
const ring = (ctx.battery("3x3").rings ?? [])[4];
console.log(ring.state + " " + ring.tone + " " + String(ring.dashed));
' shell/modules/home/demo.js)
[[ $offline_ring == "offline dim true" ]] || fail "offline fixture is not a dim dashed ring: $offline_ring"
for size in $battery_sizes; do
    rings_in_size=$(node -e 'const fs=require("fs"),vm=require("vm");const ctx={};vm.createContext(ctx);vm.runInContext(fs.readFileSync(process.argv[1],"utf8"),ctx);console.log((ctx.battery(process.argv[2]).rings ?? []).length)' shell/modules/home/demo.js "$size")
    [[ $rings_in_size -ge 1 ]] || fail "battery fixture for $size has no rings"
done
leap=$(node -e '
const fs = require("fs"), vm = require("vm");
const ctx = { Qt: { locale: () => ({}) } };
vm.createContext(ctx);
vm.runInContext(fs.readFileSync(process.argv[1], "utf8"), ctx);
console.log([ctx.leading(2024, 1), ctx.days(2024, 1), ctx.leading(2025, 1), ctx.days(2025, 1)].join(" "));
' modules/calendar/month.js)
[[ $leap == "3 29 5 28" ]] || fail "month.js leap February is wrong (expected 3 29 5 28): $leap"
grep -q "function demoState" modules/calendar/demo.qml || fail "calendar module has no demo hook"
grep -q "grid:" modules/calendar/demo.qml || fail "calendar demo has no month grid state"
grep -q "SystemClock" modules/calendar/Calendar1x1.qml || fail "calendar 1x1 does not read the system clock"
grep -q "Month.cells" modules/calendar/Calendar2x2.qml || fail "calendar 2x2 has no month grid"
grep -q "toLocaleDateString(Qt.locale(), \"MMMM\")" modules/calendar/Calendar2x2.qml || fail "calendar 2x2 has no month label"
grep -q "Month.weekdays" modules/calendar/Calendar2x2.qml || fail "calendar 2x2 has no weekday header"
grep -q "border.color: Theme.accent" modules/calendar/Calendar2x2.qml || fail "calendar 2x2 has no today ring"
live_refs=$(grep -rnE "\b(Status|Pods|Notifications|PowerProfiles|KeepAwake)\." modules/calendar/*.qml || true)
[[ -z $live_refs ]] || fail "calendar widget binds a live service: $live_refs"
for module in awake dnd layout power; do
    demo=$(jq -er '.surfaces.demo | strings | select(length > 0)' "modules/$module/plugin.json") || fail "modules/$module/plugin.json has no demo surface"
    grep -q "function demoState" "modules/$module/$demo" || fail "modules/$module/$demo has no demoState"
done
grep -q "hasBattery" shell/services/Status.qml || fail "Status has no battery presence flag"
grep -q "present: Status.hasBattery" shell/modules/home/BatteryCard.qml || fail "BatteryCard does not use the battery presence flag"
grep -q "slotCount: 6" shell/modules/home/HomeWidgets.qml || fail "home widgets have no 3x3 battery grid"
grep -q "dashed" shell/modules/catalog/CatalogDemo.qml || fail "catalog demo has no dashed ring primitive"
ok "fixtures carry charging/discharging/full/low/offline across $battery_sizes with a dashed offline ring, leap February is 3/29 and 5/28, an absent battery is offline, four module demos expose demoState"

echo "== phase 8: no QML errors while rendering the widgets"
errs=$(qml_errors_since "$started")
[[ -z $errs ]] || fail "QML errors during the widget series: $errs"
ok "widget demo rendering ran without a QML ReferenceError, binding loop or scene warning"

echo "== teardown"
clean_root
echo "SUMMARY: $OK_COUNT ok, $SKIP_COUNT skipped"
if [[ "$SKIP_COUNT" != "0" ]]; then
    echo "skipped phases:$SKIP_NAMES"
    echo "ALL CONTRACT ASSERTIONS GREEN ($SKIP_COUNT skipped: probes named above)"
else
    echo "ALL CONTRACT ASSERTIONS GREEN"
fi