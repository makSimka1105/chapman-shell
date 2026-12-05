#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
export CHAPMAN_SANDBOX_ID=${CHAPMAN_SANDBOX_ID:-widget-bg}
root=${XDG_RUNTIME_DIR:?}/chapman-sandbox-$CHAPMAN_SANDBOX_ID
config=$root/home/.local/state/chapman-shell/config/island.json
shots=shots/widget-bg-r18
mkdir -p "$shots"
sandbox() { bin/chapman-sandbox "$@"; }
sway() { SWAYSOCK=$(echo "$root"/sway-ipc.*.sock) "$root/msg" "$@" >/dev/null; }
stop() {
    sandbox stop >/dev/null 2>&1 && return
    fusermount3 -uz "$root/doc"
    sandbox stop >/dev/null
}
trap stop EXIT
stop
sandbox start --tree --defaults

mkdir -p "$(dirname "$config")"
cp tests/fixtures/widget-bg.json "$config"
for _ in {1..30}; do
    if sandbox ipc island state | jq -e '[.tiles[].bg] == [null, false]' >/dev/null; then break; fi
    sleep 0.2
done
sandbox ipc island state | jq -e '[.tiles[].bg] == [null, false]' >/dev/null

origin() {
    sandbox state | awk '/^Last pointer request:/ {exit} {print}' | jq -er --arg title "$1" '
        first(.. | objects | select(.name == $title)) | "\(.rect.x + .window_rect.x) \(.rect.y + .window_rect.y)"'
}

board() {
    sandbox click 50 700 move
    sandbox ipc notch open >/dev/null
    sleep 0.8
    sandbox shot "$shots/$1.png"
}

sheet() {
    sandbox ipc catalog sheet settings 0 >/dev/null
    sleep 0.5
    sway '[title="^chapman-contact-sheet$"] floating enable, border none, resize set 1000 500, move position 80 350'
    sleep 0.5
    origin chapman-contact-sheet > "$shots/$1.origin"
    sandbox shot "$shots/$1.png"
    sway '[title="^chapman-contact-sheet$"] kill'
}

click_action() {
    local label=$1 x y ox oy attempt step
    read -r ox oy <<< "$(origin chapman-settings)"
    for attempt in {1..3}; do
        read -r x y <<< "$(sandbox ipc presets buttonBox "$label" | jq -er 'select(.ok) | "\(.x) \(.y)"')"
        if (( oy + y < 1020 )); then
            sandbox click "$((ox + x))" "$((oy + y))"
            sleep 0.5
            return
        fi
        sandbox click 1160 900 press
        for step in {1..6}; do
            sandbox click 1160 "$((900 - 100 * step))" move
            sleep 0.05
        done
        sandbox click 1160 300 release
        sleep 0.5
    done
    echo "FAIL: $label stayed outside the settings viewport at $((oy + y))" >&2
    return 1
}

board live-before
sheet demo-before
sandbox ipc settings open island >/dev/null
sleep 0.7
sway '[title="^chapman-settings$"] floating enable, border none, resize set 1100 1040, move position 400 20'
sleep 0.5
click_action 'Hide background'
jq -e '[.home.items[].bg] == [false, false]' "$config" >/dev/null
click_action 'Show background'
jq -e '[.home.items[].bg] == [true, false]' "$config" >/dev/null
click_action 'Hide background'
jq -e '[.home.items[].bg] == [false, false]' "$config" >/dev/null
jq -e --slurpfile fixture tests/fixtures/widget-bg.json '
    [.home.items[] | del(.bg)] == [$fixture[0].home.items[] | del(.bg)]' "$config" >/dev/null
sandbox ipc settings toggle >/dev/null
board live-toggled
sheet demo-after

pid=$(XDG_RUNTIME_DIR="$root" qs list --all | awk -v config="$root/source/shell/shell.qml" '/Process ID:/ {pid=$NF} /Config path:/ && $NF==config {print pid}')
[[ $pid =~ ^[0-9]+$ ]]
kill -TERM "$pid"
for _ in {1..50}; do
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
done
! kill -0 "$pid" 2>/dev/null
sway "exec qs -p '$root/source/shell'"
for _ in {1..50}; do
    if sandbox ipc island __probe__ 2>/dev/null | grep -q '^Function not found'; then break; fi
    sleep 0.1
done
sandbox ipc island state | jq -e '[.tiles[].bg] == [false, false]' >/dev/null
board live-restarted
python3 -B tests/fixtures/widget-bg-pixels.py "$shots"
stop
trap - EXIT
echo 'ALL WIDGET BACKGROUND CONTRACT ASSERTIONS GREEN'
