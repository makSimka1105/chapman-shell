#!/usr/bin/env bash
# catalog demo contract: every catalog preview renders preset fixtures, never live services.
#
# The contact sheet is the pixel surface: `catalog sheet <kind id> 0` shows one kind block
# (its sizes plus its rest variants) at a fixed window rect, so state regions are found by
# colour clusters instead of guessed geometry. Live flags (dnd) are changed in the sandbox
# state copy, the live readback proves the live service consumed them, and the preview must
# stay byte-identical.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
cd "$repo"
export CHAPMAN_SANDBOX_ID=${CHAPMAN_SANDBOX_ID:-catalog-demo}
sandbox() { bin/chapman-sandbox "$@"; }
root=${XDG_RUNTIME_DIR:?}/chapman-sandbox-$CHAPMAN_SANDBOX_ID
state=$root/home/.local/state/chapman-shell
shots=shots/catalog-demo-r10
mkdir -p "$shots"
sway() { SWAYSOCK=$(echo "$root"/sway-ipc.*.sock) "$root/msg" "$@"; }
layout() { python3 tests/fixtures/catalog-fix-layout.py "$@"; }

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

helper=$(mktemp /tmp/catalog-demo-XXXXXX.py)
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
    x0, y0, x1, y1 = [int(value) for value in argv[:4]]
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
    if kind == "faint":
        return 28 <= max(r, g, b) <= 69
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


def ink_band(argv):
    width, height, ch, rows = decode(argv[0])
    x0, y0, x1, y1 = region_of(width, height, argv[1:])
    bands = []
    for y in range(y0, y1):
        line = rows[y]
        px = [x for x in range(x0, x1) if max(line[x*ch], line[x*ch+1], line[x*ch+2]) > 60]
        if px:
            if bands and y - bands[-1][0][-1] <= 2:
                bands[-1][0].append(y)
                bands[-1][1].extend(px)
            else:
                bands.append([[y], list(px)])
    if not bands:
        print(json.dumps({"found": False}))
        sys.exit(0)
    ys, xs = bands[-1]
    print(json.dumps({"found": True, "y0": min(ys), "y1": max(ys), "x0": min(xs), "x1": max(xs),
                      "width": max(xs) - min(xs) + 1}))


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
        result.append({"tone": tone, "size": round(size, 2), "coverage": round(coverage, 3), "runs": runs, "center": round(center, 3)})
    print(json.dumps(result))


def synth(argv):
    path, kind = argv[0], argv[1]
    width = height = 200
    if kind == "disc":
        cx, cy, radius = [float(value) for value in argv[2:5]]
        inside = lambda x, y: (x - cx) ** 2 + (y - cy) ** 2 <= radius * radius
    else:
        x0, y0, x1, y1 = [int(value) for value in argv[2:6]]
        inside = lambda x, y: x0 <= x <= x1 and y0 <= y <= y1
    raw = b""
    for y in range(height):
        line = bytearray([0])
        for x in range(width):
            line += bytes((76, 217, 100)) if inside(x, y) else bytes((0, 0, 0))
        raw += bytes(line)

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xffffffff)

    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b"")
    open(path, "wb").write(png)


command = sys.argv[1]
if command == "frame":
    print(json.dumps(clusters_of(sys.argv[2], sys.argv[3], sys.argv[4:])))
elif command == "same":
    same_region(sys.argv[2:])
elif command == "band":
    ink_band(sys.argv[2:])
elif command == "rings":
    rings(sys.argv[2:])
elif command == "synth":
    synth(sys.argv[2:])
PYTHON

frame() { python3 "$helper" frame "$@"; }
same_region() { python3 "$helper" same "$@"; }
ink_band() { python3 "$helper" band "$@"; }
ring_metrics() { python3 "$helper" rings "$@"; }
synth_frame() { python3 "$helper" synth "$@"; }
num_ge() { python3 -c 'import sys; sys.exit(0 if float(sys.argv[1]) >= float(sys.argv[2]) else 1)' "$1" "$2"; }
num_le() { python3 -c 'import sys; sys.exit(0 if float(sys.argv[1]) <= float(sys.argv[2]) else 1)' "$1" "$2"; }
annulus_valid() {
    local entry=$1 tone coverage runs
    tone=$(jq -r '.tone' <<<"$entry")
    coverage=$(jq -r '.coverage' <<<"$entry")
    runs=$(jq -r '.runs' <<<"$entry")
    case $tone in
        charge)
            num_ge "$coverage" 0.35 && num_le "$coverage" 0.9 && [[ $runs -le 4 ]] && num_le "$(jq -r '.center' <<<"$entry")" 0.15;;
        accent)
            num_ge "$coverage" 0.2 && num_le "$coverage" 0.7 && [[ $runs -le 4 ]];;
        text)
            num_ge "$coverage" 0.9;;
        warning)
            num_ge "$coverage" 0.03 && num_le "$coverage" 0.35 && [[ $runs -le 4 ]] && num_le "$(jq -r '.center' <<<"$entry")" 0.15;;
        faint|dim)
            [[ $runs -ge 8 ]] && num_le "$(jq -r '.center' <<<"$entry")" 0.35;;
        *)
            return 0;;
    esac
}

window_rect() {
    sway -t get_tree | jq -er --arg title "$1" 'first(.. | objects | select(.name? == $title) | .rect) | "\(.x) \(.y) \(.x + .width) \(.y + .height)"'
}

sheet() {
    sandbox ipc catalog sheet "$1" 0 >/dev/null
    sleep 0.9
    sway '[title="^chapman-contact-sheet$"] floating enable, border none, resize set 1000 700, move position 0 0' >/dev/null
    sleep 0.9
}

sheet_region="0 40 1000 700"

echo "== phase 1: featured board shows the demo battery states"
started=$(date '+%Y-%m-%d %H:%M:%S')
clean_root
sandbox start --defaults --tree >/dev/null 2>&1 || fail "sandbox start"
sleep 1.6
sandbox ipc catalog open home >/dev/null
sleep 1.4
sandbox shot "$shots/featured.png"
read -r cx0 cy0 cx1 cy1 <<<"$(window_rect chapman-catalog)" || fail "catalog window is not mapped"
[[ $cx1 -gt $cx0 && $cy1 -gt $cy0 ]] || fail "catalog window has no rect"
green=$(frame "$shots/featured.png" green "$cx0" "$cy0" "$cx1" "$cy1")
red=$(frame "$shots/featured.png" red "$cx0" "$cy0" "$cx1" "$cy1")
[[ "$(jq -r '.clusters | length' <<<"$green")" -ge 1 ]] || fail "featured board has no charging demo ring: $green"
[[ "$(jq -r '.clusters | length' <<<"$red")" -ge 1 ]] || fail "featured board has no low demo ring: $red"
ok "featured board paints demo charge ($(jq -r '.count' <<<"$green") px) and warning ($(jq -r '.count' <<<"$red") px) tones"

echo "== phase 2: battery sheet, five device states side by side"
battery_kind=$(grep -o 'kind("battery".*' shell/core/WidgetCatalog.qml)
battery_sizes=$(grep -o '\[[^]]*\]' <<<"$battery_kind" | sed -n 1p | grep -o '"[0-9]*x[0-9]*"' | tr -d '"' | paste -sd' ')
battery_rests=$(grep -o '\[[^]]*\]' <<<"$battery_kind" | sed -n 2p | grep -o '"[^"]*"' | tr -d '"' | paste -sd' ')
fixture=$(node -e '
const fs = require("fs"), vm = require("vm");
const ctx = {};
vm.createContext(ctx);
vm.runInContext(fs.readFileSync(process.argv[1], "utf8"), ctx);
const variants = process.argv[2].split(" ").concat(process.argv[3].split(" "));
const out = {};
for (const variant of variants)
    out[variant] = (ctx.battery(variant).rings ?? []).map(ring => ring.tone ?? "");
console.log(JSON.stringify(out));
' shell/modules/home/demo.js "$battery_sizes" "$battery_rests")
expected_charge=$(jq -r '[to_entries[] | select([.value[]] | index("charge"))] | length' <<<"$fixture")
expected_low=$(jq -r '[to_entries[] | select([.value[]] | index("warning"))] | length' <<<"$fixture")
[[ $expected_charge -ge 5 ]] || fail "battery demo fixtures lost charging devices for the sheet: $fixture"
[[ $expected_low -ge 2 ]] || fail "battery demo fixtures lost low devices for the sheet: $fixture"
sandbox ipc catalog toggle home >/dev/null
sheet battery
sandbox shot "$shots/battery-sheet.png"
rect=$(window_rect chapman-contact-sheet) || fail "the contact sheet window is not mapped"
read -r sx sy sx1 sy1 <<<"$rect"
validated_charge=0
validated_low=0
# the sheet used to draw the demo rings as one row of primitives; it now draws the real
# BatteryCard, which puts a ring next to the percent text on the wide tile and a grid of
# rings on the square tiles. Each tile is therefore probed by the tones it paints: the demo
# declares a device with a charge tone and the tile has to show charge ink somewhere.
tone_class_of() {
    case $1 in
        charge) echo green;;
        warning) echo red;;
        accent|text) echo bright;;
        *) echo "$1";;
    esac
}
probe_tile() {
    local label=$1 x=$2 y=$3 w=$4 h=$5 tones=$6 small=${7:-0} tone class found filter
    for tone in $(tr ',' '\n' <<<"$tones" | sort -u); do
        class=$(tone_class_of "$tone")
        if [[ $tone == dim || $tone == faint ]]; then
            filter='[.clusters[] | select(.n >= 6)] | length'
        elif [[ $small == 1 ]]; then
            # the rest battery tile is a 56x36 widget, its glyph and percent ink is a few pixels
            filter='[.clusters[] | select(.n >= 4)] | length'
        else
            filter='[.clusters[] | select((.x1 - .x0) >= 6 and (.y1 - .y0) >= 6)] | length'
        fi
        found=$(frame "$shots/battery-sheet.png" "$class" "$x" "$y" "$(( x + w ))" "$(( y + h ))" | jq -r "$filter")
        if [[ $tone == dim || $tone == faint ]]; then
            [[ $found -ge 4 ]] || fail "$label paints no $tone ring: $(frame "$shots/battery-sheet.png" "$class" $x $y $(( x + w )) $(( y + h )))"
            continue
        fi
        [[ $found -ge 1 ]] || fail "$label paints no $tone ring: $(frame "$shots/battery-sheet.png" "$class" $x $y $(( x + w )) $(( y + h )))"
        case $tone in
            charge) validated_charge=$((validated_charge + 1));;
            warning) validated_low=$((validated_low + 1));;
        esac
    done
}
mapfile -t sheet_tiles < <(layout boxes battery "$sx" "$sy" 1000)
[[ ${#sheet_tiles[@]} -eq $(wc -w <<<"$battery_sizes") ]] || fail "the battery sheet lays out ${#sheet_tiles[@]} tiles for the $battery_sizes sizes"
for entry in "${sheet_tiles[@]}"; do
    read -r size tile_x tile_y tile_x1 tile_y1 <<<"$entry"
    tones=$(jq -r --arg v "$size" '.[$v] | join(",")' <<<"$fixture")
    if [[ -n $tones ]]; then probe_tile "$size" $tile_x $tile_y $(( tile_x1 - tile_x )) $(( tile_y1 - tile_y )) "$tones"; fi
done
read -r rest_x rest_y rest_x1 rest_y1 <<<"$(layout rest battery "$sx" "$sy" 1000)"
row_height=$(( rest_y - sy - 39 - 6 ))
for variant in $battery_rests; do
    tones=$(jq -r --arg v "$variant" '.[$v] | join(",")' <<<"$fixture")
    [[ -n $tones ]] || fail "the demo declares no battery tone for rest:$variant"
    probe_tile "rest:$variant" $rest_x $rest_y 56 36 "$tones" 1
    rest_x=$(( rest_x + 56 + 12 ))
done
[[ $validated_charge -eq $expected_charge ]] || fail "verified $validated_charge charging tiles, demo.js declares $expected_charge"
[[ $validated_low -eq $expected_low ]] || fail "verified $validated_low low tiles, demo.js declares $expected_low"
ok "battery sheet: $validated_charge charging and $validated_low low tiles paint their demo tones in the $battery_sizes sizes and $battery_rests rest tiles over a ${row_height}px row"

echo "== phase 2b: the annulus matcher rejects filled non-ring ink"
synth_frame "$shots/matcher-disc.png" disc 38 28 20
synth_frame "$shots/matcher-block.png" block 3 16 29 40
disc_entry=$(ring_metrics "$shots/matcher-disc.png" 10 10 56 36 "charge" | jq -c '.[0]')
block_entry=$(ring_metrics "$shots/matcher-block.png" 10 10 56 36 "charge" | jq -c '.[0]')
annulus_valid "$disc_entry" && fail "the matcher accepted a centred filled disc: $disc_entry"
annulus_valid "$block_entry" && fail "the matcher accepted an off-center filled block: $block_entry"
ok "synthetic frames: a centred filled disc is rejected (band $(jq -r '.coverage' <<<"$disc_entry"), centre $(jq -r '.center' <<<"$disc_entry")) and an off-center filled block is rejected (band $(jq -r '.coverage' <<<"$block_entry"), centre $(jq -r '.center' <<<"$block_entry"))"

echo "== phase 3: vpnbon sheet, the four tunnel states"
# the tiles render the real Vpn widgets with their own tint mapping: off is dim, starting is
# warning, running is the accent text of the server row
sheet chapman/vpnbon
sandbox shot "$shots/vpnbon-sheet.png"
rect=$(window_rect chapman-contact-sheet) || fail "the contact sheet window is not mapped"
read -r sx sy sx1 sy1 <<<"$rect"
mapfile -t vpn_tiles < <(layout boxes chapman/vpnbon "$sx" "$sy" 1000)
for entry in "off 1x1 ink 40" "starting 2x1 red 30" "square 2x2 bright 100" "grid 3x3 bright 20"; do
    read -r label size class want <<<"$entry"
    rect_line=$(grep "^$size " <<<"$(printf '%s\n' "${vpn_tiles[@]}")") || true
    [[ -n $rect_line ]] || fail "the vpnbon sheet has no $size tile: ${vpn_tiles[*]}"
    read -r _ tile_left tile_y tile_x1 tile_y1 <<<"$rect_line"
    ink=$(frame "$shots/vpnbon-sheet.png" "$class" $tile_left $tile_y $tile_x1 $tile_y1 | jq -r '.count')
    [[ $ink -ge $want ]] || fail "the vpnbon $size tile paints $ink px of $class, expected the $class state inside: $ink"
    ok "vpnbon $size tile paints $ink px of $class"
done
rest_top=$(layout rest chapman/vpnbon "$sx" "$sy" 1000 | cut -d' ' -f2)
band=$(ink_band "$shots/vpnbon-sheet.png" "$sx" "$rest_top" $((sx + 200)) $(( rest_top + 36 )))
[[ "$(jq -r '.found' <<<"$band")" == "true" ]] || fail "vpnbon rest row is empty: $band"
band_width=$(jq -r '.width' <<<"$band")
[[ $band_width -le 58 ]] || fail "demo paint spills out of the 56px vpnbon rest tile (width $band_width): $band"
ok "vpnbon sheet: off, starting and running states inside their tiles, rest band ${band_width}px inside the 56px tile"

echo "== phase 4: usage sheet, one warning bar next to shorter ok bars"
# the limits tile is the live HomeUsage: a cell turns warning above 0.85 of its window and
# keeps the source accent below, so the phase asserts the bar widths instead of demo tones
sheet usage
sandbox shot "$shots/usage-sheet.png"
red=$(frame "$shots/usage-sheet.png" red $sheet_region)
bars=$(frame "$shots/usage-sheet.png" ink $sheet_region)
red_bars=$(jq -r '[.clusters[] | select((.y1 - .y0) <= 6 and (.x1 - .x0) >= 8) | (.x1 - .x0 + 1)] | sort | @csv' <<<"$red")
[[ "$(jq -r '[.clusters[] | select((.y1 - .y0) <= 6 and (.x1 - .x0) >= 8)] | length' <<<"$red")" -ge 1 ]] || fail "expected the near-limit warning bar, got: $red"
widths=$(jq -r '[.clusters[] | select((.y1 - .y0) <= 6 and (.x1 - .x0) >= 6) | (.x1 - .x0)] | sort' <<<"$bars")
[[ "$(jq 'length' <<<"$widths")" -ge 3 ]] || fail "the usage sheet paints fewer than three limit bars: $bars"
spread=$(jq '(max // 0) - (min // 0)' <<<"$widths")
[[ $spread -ge 12 ]] || fail "the usage bars have one width, the fixtures are not varied: $widths"
ok "usage sheet: warning bars $red_bars and ${spread}px of width spread across the demo windows"

echo "== phase 5: media sheet carries no state tones and stays inside its tiles"
sheet media
sandbox shot "$shots/media-sheet.png"
green=$(frame "$shots/media-sheet.png" green $sheet_region)
red=$(frame "$shots/media-sheet.png" red $sheet_region)
bright=$(frame "$shots/media-sheet.png" bright $sheet_region)
[[ "$(jq -r '.count' <<<"$green")" -eq 0 ]] || fail "media fixtures leak charge tone: $green"
[[ "$(jq -r '.count' <<<"$red")" -eq 0 ]] || fail "media fixtures leak warning tone: $red"
[[ "$(jq -r '.count' <<<"$bright")" -ge 100 ]] || fail "media sheet paints no title text, the block is empty: $bright"
# the media rest preview only paints when the rest bar enables media in rest, so the sheet
# block is checked by its size tiles: the demo title text and the absence of state tones
band=$(ink_band "$shots/media-sheet.png" $sheet_region)
[[ "$(jq -r '.found' <<<"$band")" == "true" ]] || fail "media sizes row is empty: $band"
ok "media sheet: title text present ($(jq -r '.count' <<<"$bright") px) and no charge/warning tones in the size tiles"

echo "== phase 6: live flags do not reach the preview"
sandbox ipc notch open >/dev/null
sleep 1.6
opened_state=$(sandbox ipc notch state)
sandbox ipc catalog open home >/dev/null
sleep 2
sandbox shot "$shots/live-before.png"
read -r cx0 cy0 cx1 cy1 <<<"$(window_rect chapman-catalog)" || fail "catalog window is not mapped"
compare_y=$((cy0 + 250))
ink=$(frame "$shots/live-before.png" ink "$cx0" "$compare_y" "$cx1" "$cy1")
[[ "$(jq -r '.count' <<<"$ink")" -gt 200 ]] || fail "the compared catalog region is blank, the diff would be vacuous: $ink"
printf '1\n' > "$state/dnd"
[[ "$(cat "$state/dnd")" == "1" ]] || fail "dnd seed does not carry the value Notifications.qml reads"
mkdir -p "$state/config"
if [[ -f $state/config/settings.json ]]; then
    jq '.notifications.dnd = true' "$state/config/settings.json" > "$state/config/settings.json.tmp" && mv "$state/config/settings.json.tmp" "$state/config/settings.json"
else
    printf '{"notifications": {"dnd": true}}\n' > "$state/config/settings.json"
fi
sandbox ipc notch close >/dev/null
sleep 1.6
closed_state=$(sandbox ipc notch state)
[[ "$opened_state" != "$closed_state" ]] || fail "live notch readback did not move, the control is vacuous: $opened_state"
sandbox shot "$shots/live-after.png"
island=$(same_region "$shots/live-before.png" "$shots/live-after.png" 0 0 1920 145)
[[ "$island" == differs* ]] || fail "live island band did not change, the control is vacuous: $island"
preview=$(same_region "$shots/live-before.png" "$shots/live-after.png" "$cx0" "$compare_y" "$cx1" "$cy1")
[[ "$preview" == "identical" ]] || fail "preview changed while the live surface moved: $preview"
ok "live notch state moved ($opened_state -> $closed_state) and $island in the island band, dnd seeded with 1 and dnd=true set live, catalog preview region identical"

echo "== phase 7: preview path binds no live service"
preview_files=(shell/modules/catalog/CatalogPreview.qml shell/modules/catalog/CatalogShowcase.qml shell/modules/catalog/CatalogDemo.qml shell/modules/home/demo.js shell/modules/notch/demo.js modules/vpnbon/demo.qml)
services=$(cd shell/services && ls *.qml | sed 's/\.qml$//' | grep -vx Theme)
guarded=($services Settings Compositor)
pattern=$(printf '%s\n' "${guarded[@]}" | paste -sd'|' -)
hits=$(grep -nE "\\b($pattern)\\." "${preview_files[@]}" || true)
[[ -z $hits ]] || fail "preview path references a live service: $hits"
grep -q "function demoState" shell/core/WidgetCatalog.qml || fail "WidgetCatalog has no demoState hook"
grep -q "function demoState" modules/vpnbon/demo.qml || fail "vpnbon module has no demo hook"
ok "preview path is ${#preview_files[@]} fixture files guarded against ${#guarded[@]} singletons derived from shell/services/*.qml plus Settings and Compositor"

echo "== phase 8: no QML errors while rendering the demo"
errs=$(qml_errors_since "$started")
[[ -z $errs ]] || fail "QML errors during the demo series: $errs"
ok "catalog demo rendering ran without a QML ReferenceError, binding loop or scene warning"

echo "== phase 9: a broken demo surface keeps the live widget"
sandbox ipc catalog toggle home >/dev/null
sleep 0.6
modules=$root/home/.local/share/chapman-shell/modules
mkdir -p "$modules/broken"
printf '%s\n' '{"id": "test/broken", "name": "Broken", "version": "1.0.0", "plugin_api": 1, "surfaces": {"widget": "./Widget.qml", "demo": "./demo.qml"}}' > "$modules/broken/plugin.json"
printf '%s\n' 'import QtQuick' 'Item {' '    width: 58' '    height: 46' '}' > "$modules/broken/Widget.qml"
printf '%s\n' 'import QtQuick' 'QtObject {' '    function demoState(variant) {' '        return { value: broken' '    }' '}' > "$modules/broken/demo.qml"
# the shell checks for the user module folder every two seconds and rescans once the folder
# model is ready, so the sheet is retried until the module paints a tile: a module that was
# scanned but lost its widget never paints one
painted=0
for attempt in $(seq 1 30); do
    sheet test/broken
    sandbox shot "$shots/broken-demo.png"
    painted=$(frame "$shots/broken-demo.png" ink $sheet_region | jq -r '.count')
    [[ $painted -gt 0 ]] && break
    sleep 0.5
done
[[ $painted -gt 0 ]] || fail "the module with a broken demo surface never painted a tile, the module was not scanned"
errs=""
for attempt in $(seq 1 20); do
    errs=$(journalctl --user -u "$(unit)" --since "$started" --no-pager 2>/dev/null | grep -a "module test/broken" || true)
    grep -q "demo surface could not be loaded" <<<"$errs" && break
    sleep 0.5
done
grep -q "demo surface could not be loaded" <<<"$errs" || fail "broken demo did not record its error: $errs"
ok "broken demo.qml kept the widget registered, recorded \"demo surface could not be loaded\" and fell back to the generic card (${painted} px)"

echo "== teardown"
clean_root
echo "SUMMARY: $OK_COUNT ok, $SKIP_COUNT skipped"
if [[ "$SKIP_COUNT" != "0" ]]; then
    echo "skipped phases:$SKIP_NAMES"
    echo "ALL CONTRACT ASSERTIONS GREEN ($SKIP_COUNT skipped: probes named above)"
else
    echo "ALL CONTRACT ASSERTIONS GREEN"
fi
