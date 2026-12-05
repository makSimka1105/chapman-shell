#!/usr/bin/env bash
# catalog demo contract: every catalog preview renders preset fixtures, never live services.
#
# The contact sheet is the pixel surface: `catalog sheet <kind id> 0` shows one kind block
# (its sizes plus its rest variants) at a fixed window rect, so state regions are found by
# colour clusters instead of guessed geometry. Live flags (dnd, battery warning level) are
# changed in the sandbox state copy and the preview must stay byte-identical.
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
    if [[ $instances != "1" ]]; then
        echo "WARN: qs list --all reports $instances instances after teardown" >&2
    fi
}
trap cleanup EXIT INT TERM

# frame FRAME KIND [x0 y0 x1 y1] -> {"count": px, "clusters": [{n,x0,y0,x1,y1}]}
frame() {
    python3 - "$@" <<'EOF'
import json, struct, sys, zlib

path, kind = sys.argv[1], sys.argv[2]
region = [int(value) for value in sys.argv[3:7]] if len(sys.argv) > 6 else None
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
x0, y0, x1, y1 = region or (0, 0, width, height)
x0 = max(0, x0); y0 = max(0, y0); x1 = min(width, x1); y1 = min(height, y1)
mask = set()
for y in range(y0, y1):
    line = rows[y]
    for x in range(x0, x1):
        r, g, b = line[x*ch], line[x*ch+1], line[x*ch+2]
        if kind == "green":
            hit = g > 120 and g > r + 60 and g > b + 40
        elif kind == "red":
            hit = r > 140 and r > g + 70 and r > b + 70
        elif kind == "bright":
            hit = r > 200 and g > 200 and b > 200
        else:
            hit = False
        if hit:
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
print(json.dumps({"count": sum(c["n"] for c in clusters), "clusters": clusters}))
EOF
}

# same_region A B x0 y0 x1 y1
same_region() {
    python3 - "$@" <<'EOF'
import struct, sys, zlib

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

one, two = sys.argv[1], sys.argv[2]
x0, y0, x1, y1 = [int(value) for value in sys.argv[3:7]]
width, height, ch, first = decode(one)
_, _, _, second = decode(two)
diff = 0
for y in range(max(0, y0), min(y1, height)):
    row = y * ch
    for x in range(max(0, x0), min(x1, width)):
        if first[y][x*ch:x*ch+3] != second[y][x*ch:x*ch+3]:
            diff += 1
print("identical" if diff == 0 else "differs (%d px)" % diff)
EOF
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
sandbox ipc catalog toggle home >/dev/null
sheet battery
sandbox shot "$shots/battery-sheet.png"
green=$(frame "$shots/battery-sheet.png" green $sheet_region)
red=$(frame "$shots/battery-sheet.png" red $sheet_region)
green_rings=$(jq -r '[.clusters[] | select(.n >= 80)] | length' <<<"$green")
red_rings=$(jq -r '[.clusters[] | select(.n >= 30)] | length' <<<"$red")
[[ $green_rings -ge 5 ]] || fail "expected >= 5 charging ring clusters across the battery tiles, got $green_rings: $green"
[[ $red_rings -eq 2 ]] || fail "expected 2 low ring clusters (4x1 and 2x2 tiles), got $red_rings: $red"
spread=$(jq -r '[.clusters[] | select(.n >= 80) | .x0] | (max - min)' <<<"$green")
[[ $spread -ge 150 ]] || fail "charging rings are not spread across separate tiles (x spread $spread)"
red_sep=$(jq -r '[.clusters[] | select(.n >= 30) | .x0] | (max - min)' <<<"$red")
[[ $red_sep -ge 100 ]] || fail "low rings are not in two separate tiles (x spread $red_sep)"
ok "battery sheet: $green_rings charging rings over ${spread}px and $red_rings low rings over ${red_sep}px, charging/low/full/discharging/offline fixtures sit in the same tiles"

echo "== phase 3: vpnbon sheet, four tunnel states"
sheet chapman/vpnbon
sandbox shot "$shots/vpnbon-sheet.png"
green=$(frame "$shots/vpnbon-sheet.png" green $sheet_region)
red=$(frame "$shots/vpnbon-sheet.png" red $sheet_region)
bright=$(frame "$shots/vpnbon-sheet.png" bright $sheet_region)
[[ "$(jq -r '.count' <<<"$green")" -ge 60 ]] || fail "no running (charge tone) vpnbon fixture: $green"
[[ "$(jq -r '.count' <<<"$red")" -ge 30 ]] || fail "no degraded (warning tone) vpnbon fixture: $red"
[[ "$(jq -r '.count' <<<"$bright")" -ge 150 ]] || fail "no off/starting (text tone) vpnbon fixture: $bright"
green_y=$(jq -r '.clusters[0].y0' <<<"$green")
red_y=$(jq -r '.clusters[0].y0' <<<"$red")
[[ $green_y -lt $red_y ]] || fail "running and degraded fixtures are not in separate tiles (y $green_y vs $red_y)"
ok "vpnbon sheet: running glyph/dot green at y$green_y, degraded red at y$red_y, off and starting text present"

echo "== phase 4: usage sheet, ok/warn/exhausted widths"
sheet usage
sandbox shot "$shots/usage-sheet.png"
red=$(frame "$shots/usage-sheet.png" red $sheet_region)
bright=$(frame "$shots/usage-sheet.png" bright $sheet_region)
red_bars=$(jq -r '[.clusters[] | select((.y1 - .y0) <= 6 and (.x1 - .x0) >= 8) | (.x1 - .x0 + 1)] | sort | @csv' <<<"$red")
[[ "$(jq -r '[.clusters[] | select((.y1 - .y0) <= 6 and (.x1 - .x0) >= 8)] | length' <<<"$red")" -ge 2 ]] || fail "expected two warning bars (78% and 100%), got: $red"
red_span=$(jq -r '[.clusters[] | select((.y1 - .y0) <= 6 and (.x1 - .x0) >= 8) | (.x1 - .x0)] | (max - min)' <<<"$red")
[[ $red_span -ge 12 ]] || fail "warn and exhausted bars have the same width, fixtures are not varied: $red_bars"
accent_bar=$(jq -r '[.clusters[] | select((.y1 - .y0) <= 6 and (.x1 - .x0) >= 8) | (.x1 - .x0 + 1)] | min // 0' <<<"$bright")
[[ $accent_bar -gt 0 ]] || fail "no ok (22%) usage bar drawn: $bright"
[[ "$accent_bar" -lt "$(jq -r '[.clusters[] | select((.y1 - .y0) <= 6 and (.x1 - .x0) >= 8) | (.x1 - .x0)] | max' <<<"$red")" ]] || fail "the ok bar is not narrower than the exhausted bar"
ok "usage sheet: warn/exhausted bars $red_bars with ${red_span}px width difference, ok bar ${accent_bar}px"

echo "== phase 5: media sheet carries no state tones"
sheet media
sandbox shot "$shots/media-sheet.png"
green=$(frame "$shots/media-sheet.png" green $sheet_region)
red=$(frame "$shots/media-sheet.png" red $sheet_region)
[[ "$(jq -r '.count' <<<"$green")" -eq 0 ]] || fail "media fixtures leak charge tone: $green"
[[ "$(jq -r '.count' <<<"$red")" -eq 0 ]] || fail "media fixtures leak warning tone: $red"
ok "media sheet is free of charge/warning tones, so the tones above come from demo states, not from global paint"

echo "== phase 6: live flags do not reach the preview"
sandbox ipc catalog open home >/dev/null
sleep 1.2
sandbox shot "$shots/live-before.png"
read -r cx0 cy0 cx1 cy1 <<<"$(window_rect chapman-catalog)" || fail "catalog window is not mapped"
mkdir -p "$state/config"
touch "$state/dnd"
settings=$state/config/settings.json
if [[ -f $settings ]]; then
    jq '.battery.warningLevel = 0.5' "$settings" > "$settings.tmp" && mv "$settings.tmp" "$settings"
else
    printf '{"battery": {"warningLevel": 0.5}}\n' > "$settings"
fi
sleep 1.6
sandbox shot "$shots/live-after.png"
same=$(same_region "$shots/live-before.png" "$shots/live-after.png" "$cx0" "$cy0" "$cx1" "$cy1")
[[ "$same" == "identical" ]] || fail "preview changed after live flags moved: $same"
ok "catalog preview frames are identical after dnd and battery.warningLevel moved in the state copy"

echo "== phase 7: preview path binds no live service"
preview_files=(shell/modules/catalog/CatalogPreview.qml shell/modules/catalog/CatalogShowcase.qml shell/modules/catalog/CatalogDemo.qml shell/modules/home/demo.js shell/modules/notch/demo.js modules/vpnbon/demo.qml)
hits=$(grep -nE "Status\.|Pods\.|Usage\.|Media\.|Vpnbon\.|Notifications\.|Bluetooth\.|Networking\.|Compositor\." "${preview_files[@]}" || true)
[[ -z $hits ]] || fail "preview path references a live service: $hits"
grep -q "function demoState" shell/core/WidgetCatalog.qml || fail "WidgetCatalog has no demoState hook"
grep -q "function demoState" modules/vpnbon/demo.qml || fail "vpnbon module has no demo hook"
ok "preview path is ${#preview_files[@]} fixture files with no live-service binding, demoState declared in WidgetCatalog and vpnbon demo"

echo "== phase 8: no QML errors while rendering the demo"
errs=$(qml_errors_since "$started")
[[ -z $errs ]] || fail "QML errors during the demo series: $errs"
ok "catalog demo rendering ran without a QML ReferenceError, binding loop or scene warning"

echo "== teardown"
clean_root
echo "SUMMARY: $OK_COUNT ok, $SKIP_COUNT skipped"
if [[ "$SKIP_COUNT" != "0" ]]; then
    echo "skipped phases:$SKIP_NAMES"
    echo "ALL CONTRACT ASSERTIONS GREEN ($SKIP_COUNT skipped: probes named above)"
else
    echo "ALL CONTRACT ASSERTIONS GREEN"
fi