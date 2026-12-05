#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
export CHAPMAN_SANDBOX_ID=${CHAPMAN_SANDBOX_ID:-variants-b}
root=${XDG_RUNTIME_DIR:?}/chapman-sandbox-$CHAPMAN_SANDBOX_ID
shots=shots/variants-b-r16
user_modules=$root/home/.local/share/chapman-shell/modules
fixture=$user_modules/variants-b
unit=chapman-sandbox-$CHAPMAN_SANDBOX_ID.service
since=$(date '+%Y-%m-%d %H:%M:%S.%6N')
state_dir=$root/home/.local/state/chapman-shell
sandbox() { bin/chapman-sandbox "$@"; }
ipc() { sandbox ipc variantsB "$@"; }
state() { ipc state; }
fail() { echo "FAIL: $*" >&2; exit 1; }
check() { state | jq -e "$1" >/dev/null || fail "$1: $(state)"; }
shot() { sandbox shot "$shots/$1.png"; }

[[ ! -e $root ]] || fail "sandbox already exists: $root"
cleanup() {
    local result=$?
    if ((result)); then
        journalctl --user -u "$unit" -n 25 --no-pager >&2 || true
    fi
    sandbox stop
}
trap cleanup EXIT
trap 'exit 1' INT TERM
mkdir -p "$shots"
sandbox start --tree --defaults
mkdir -p "$fixture"
for path in modules/{awake,dnd} catalog/{lid,tiling}; do
    ln -s "$PWD/$path" "$fixture/${path##*/}"
done
cp tests/fixtures/variants-b/Fixture.qml "$fixture"
cp -R catalog/{lid,tiling} "$user_modules"
cp tests/fixtures/variants-b/plugin.json "$fixture"

for ((i=0;i<80;i++)); do
    state | jq -e '.sandbox and all(.catalogSizes[]; index("3x3") != null)' >/dev/null 2>&1 && break
    sleep .15
done
check '.sandbox and .mounted and all(.catalogSizes[]; index("3x3") != null)'
msg() { SWAYSOCK=$(echo "$root"/sway-ipc.*.sock) "$root/msg" "$@"; }
msg '[title="^variants-b-contract$"] floating enable, border none, resize set 840 420, move position center' >/dev/null
sleep .4
window_origin() {
    msg -t get_tree | jq -er --arg title "$1" 'first(.. | objects | select(.name == $title and .pid != null)) | [.rect.x + .window_rect.x, .rect.y + .window_rect.y] | @tsv'
}
read -r wx wy < <(window_origin variants-b-contract)
point() {
    local x y
    read -r x y <<< "$(ipc point "$@")"
    [[ $x =~ ^[0-9]+$ && $y =~ ^[0-9]+$ ]] || fail "missing widget control: $* ($x $y)"
    echo "$((wx + x)) $((wy + y))"
}
click() {
    local x y
    read -r x y < <(point "$@" false)
    sandbox click "$x" "$y"
    sleep .15
}

click awake 15
click dnd 30
check '.awake and .awakeMode == "preset" and .awakeLeft > 880 and .dnd and .dndMode == "preset" and .dndLeft > 1780'
sleep .5
jq -e '.keepAwake.timer.expiry > 0 and .notifications.dndTimer.expiry > 0' "$state_dir/config/settings.json" >/dev/null
click awake 'Until time'
click awake 'Set'
check '.awakeMode == "until" and .awakeExpiry > 0'
click dnd $'\u221e'
check '.dnd and .dndMode == "indefinite" and .dndExpiry == 0'
echo 'ok: preset clicks persist deadlines; until-time and indefinite controls work'

ipc configureLid false false >/dev/null
check '.lid == "suspend"'
click lid lock
check '.lid == "suspend" and (.override | not)'
click lid 'Ignore lid'
check '.lid == "ignore" and .inhibit == "active" and .override'
click lid 'Stop ignoring'
check '.lid == "suspend" and .inhibit == "inactive" and (.override | not)'
ipc configureLid false true >/dev/null
check '.lid == "lock"'
read -r lx ly < <(point lid lock true)
ipc setPreset grid >/dev/null
check '.tiling == "grid"'
read -r gx gy < <(point tiling Grid true)
read -r tx ty < <(point tiling Tabs true)
sleep .2
shot policy-lock-layout-grid
ipc configureLid true true >/dev/null
check '.lid == "ignore" and .inhibit == "inactive"'
read -r ix iy < <(point lid ignore true)
ipc setPreset tabs >/dev/null
check '.tiling == "tabs"'
sleep .2
shot policy-docked-layout-tabs

echo 'ok: lid widget clicks toggle simulated inhibitor state; configured tiles stay read-only'
for scenario in 0 1 2; do
    ipc demo "$scenario" >/dev/null
    sleep .2
    shot "demo-$scenario"
done
accent=$(state | jq -er '.accent')
python3 - "$shots" "$wx" "$wy" "$accent" "$lx" "$ly" "$gx" "$gy" "$tx" "$ty" "$ix" "$iy" <<'PY'
import subprocess
import sys

folder, x, y, accent, *anchors = sys.argv[1:]
x, y = int(x), int(y)
points = list(zip(*[iter(map(int, anchors))] * 2))
rgb = bytes.fromhex(accent[-6:])
width = 1920


def frame(name):
    return subprocess.check_output([
        "ffmpeg", "-v", "error", "-i", f"{folder}/{name}.png",
        "-f", "rawvideo", "-pix_fmt", "rgb24", "-threads", "1", "-",
    ])


def pixel(image, point):
    px, py = point
    pos = (py * width + px) * 3
    return image[pos:pos + 3]


lock_grid = frame("policy-lock-layout-grid")
dock_tabs = frame("policy-docked-layout-tabs")
for image, selected in ((lock_grid, {0, 1}), (dock_tabs, {2, 3})):
    for i, point in enumerate(points):
        assert (pixel(image, point) == rgb) == (i in selected), (point, pixel(image, point), rgb, selected)


def region(image, tile):
    left = x + 20 + 200 * tile
    return b"".join(image[(row * width + left) * 3:(row * width + left + 170) * 3]
                    for row in range(y + 142, y + 270))


demos = [frame(f"demo-{i}") for i in range(3)]
for tile in range(4):
    assert len({region(image, tile) for image in demos}) == 3, ("identical demo states", tile)
print("ok: selected lid and tiling tiles match accent anchors; all four demo tiles render distinct states")
PY

ipc shorten 5500 >/dev/null
before=$(state)
shot timer-running
sleep 2
check ".awakeLeft > 0 and .awakeLeft < $(jq '.awakeLeft' <<< "$before") and .dndLeft > 0 and .dndLeft < $(jq '.dndLeft' <<< "$before")"
shot timer-advanced
ipc hide >/dev/null
check '(.mounted | not) and .awake and .dnd'
for ((i=0;i<16;i++)); do
    state | jq -e '(.awake or .dnd) | not' >/dev/null && break
    sleep .5
done
check '(.mounted or .awake or .dnd or .awakeExpiry > 0 or .dndExpiry > 0) | not'
echo 'ok: both countdowns advance and auto-off runs after widget unload'

read -r card body < <(state | jq -er '[.card, .body] | @tsv')
for name in awake dnd lid tiling; do
    sandbox ipc catalog sheet "chapman/$name" 0 >/dev/null
    sleep .3
    msg '[title="^chapman-contact-sheet$"] floating enable, border none, resize set 1180 720, move position center' | jq -e 'all(.[]; .success)' >/dev/null
    sleep .3
    read -r sx sy < <(window_origin chapman-contact-sheet)
    shot "sheet-$name"
    python3 - "$shots/sheet-$name.png" "$sx" "$sy" "$card" "$body" <<'PY'
import subprocess
import sys

path, x, y, card, body = sys.argv[1:]
x, y = int(x), int(y)
alpha, *channels = bytes.fromhex(card[1:])
composited_card = bytes(round((alpha * fg + (255 - alpha) * bg) / 255)
                        for fg, bg in zip(channels, bytes.fromhex(body[-6:])))
frame = subprocess.check_output([
    "ffmpeg", "-v", "error", "-i", path,
    "-f", "rawvideo", "-pix_fmt", "rgb24", "-threads", "1", "-",
])
for offset, expected in ((280, False), (376, True), (580, False)):
    index = ((y + 151) * 1920 + x + offset) * 3
    value = frame[index:index + 3]
    assert (value == composited_card) == expected, (path, offset, value.hex(), card)
PY
    echo "ok: catalog sheet renders $name 3x3 below the 2x2 boundary"
done

journal=$(journalctl --user -u "$unit" --since "$since" --no-pager) || fail 'could not query sandbox journal'
if warnings=$(grep -i 'binding loop' <<< "$journal"); then
    fail "$warnings"
fi
echo 'ok: no binding-loop warnings in sandbox journal'
echo 'PASS: variants B contract'
