#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
export CHAPMAN_SANDBOX_ID=${CHAPMAN_SANDBOX_ID:-variants-a}
root=${XDG_RUNTIME_DIR:?}/chapman-sandbox-$CHAPMAN_SANDBOX_ID
unit=chapman-sandbox-$CHAPMAN_SANDBOX_ID.service
state=$root/home/.local/state/chapman-shell/config
shots=shots/variants-a-r15
mkdir -p "$shots"
sandbox() { bin/chapman-sandbox "$@"; }
sway() { SWAYSOCK=$(echo "$root"/sway-ipc.*.sock) "$root/msg" "$@"; }
stop() { sandbox stop >/dev/null; }
trap stop EXIT
stop
preview_files=(
    shell/modules/catalog/{CatalogPreview,CatalogDemo}.qml
    shell/modules/home/{HomeDemo,ClockFace}.qml shell/modules/home/demo.js
    shell/modules/home/system/{NotificationsTile,SettingsLinksTile}.qml
    shell/modules/notch/demo.js modules/calendar/{CalendarExtra,demo}.qml modules/calendar/month.js
)
services=$(printf '%s\n' shell/services/*.qml | sed -E 's|.*/(.*)\.qml$|\1|' | grep -vx Theme | paste -sd '|')
forbidden="\\b($services|Settings|Compositor|SystemClock)[[:space:]]*(\\.|\\{)|^[[:space:]]*import[[:space:]]+Quickshell\\.(Services|Io)\\b"
if grep -nE "$forbidden" "${preview_files[@]}"; then
    echo 'FAIL: catalog fixtures may use Theme for palette only, not live data services' >&2
    exit 1
fi
echo 'ok: demo components use Theme for palette only; no live data services'
started=$(date '+%Y-%m-%d %H:%M:%S')
sandbox start --tree --defaults

shot() { sandbox shot "$shots/$1.png"; }
sheet() {
    sandbox ipc catalog sheet "$1" "$2" >/dev/null
    sleep 0.6
    sway '[title="^chapman-contact-sheet$"] floating enable, border none, resize set 1000 680, move position 0 '"$2" >/dev/null
    sleep 0.5
}
rect() {
    sway -t get_tree | jq -cer 'first(.. | objects | select(.name? == "chapman-contact-sheet") | .rect) | [.x,.y,.width,.height]'
}

for kind in chapman/calendar clock notifications settings; do
    name=${kind##*/}
    sheet "$kind" 0
    shot "$name"
    rect > "$shots/$name.json"
done
python3 tests/fixtures/variants-a-pixels.py "$shots" sheet

mkdir -p "$state"
printf '%s\n' '{"home":{"items":[{"id":"notifications","enabled":true,"span":2,"rowSpan":2,"col":0,"row":0}]}}' > "$state/island.json"
printf '%s\n' '{"notifications":{"dnd":true}}' > "$state/settings.json"
sheet notifications 340
rect > "$shots/notifications-control.json"
sandbox ipc notch open >/dev/null
sleep 1.6
shot live-empty
socket=$(echo "$root"/sway-ipc.*.sock)
pid=${socket%.sock}
pid=${pid##*.}
address=$(tr '\0' '\n' < "/proc/$pid/environ" | grep '^DBUS_SESSION_BUS_ADDRESS=' | cut -d= -f2-)
[[ -n $address && $address != "${DBUS_SESSION_BUS_ADDRESS:-}" ]]
DBUS_SESSION_BUS_ADDRESS=$address notify-send -a 'Fixture App' -t 0 'Live control' 'Only on the live board'
sleep 1
shot live-notified
python3 tests/fixtures/variants-a-pixels.py "$shots" live

printf '%s\n' '{"home":{"items":[]}}' > "$state/island.json"
sleep 1
sandbox ipc catalog add home chapman/calendar 2x2:agenda >/dev/null
sandbox ipc catalog add home chapman/calendar 2x1:week >/dev/null
sleep 0.8
placed='[.tiles[] | select(.id == "chapman/calendar") | [.variant, .span, .rowSpan]]'
[[ $(sandbox ipc island state | jq -c "$placed") == '[["agenda",2,2],["week",2,1]]' ]]
pid=$(XDG_RUNTIME_DIR="$root" qs list --all | awk -v config="$root/source/shell/shell.qml" '/Process ID:/ {pid=$NF} /Config path:/ && $NF==config {print pid}')
[[ $pid =~ ^[0-9]+$ ]]
palette=$root/home/.local/state/theme/colors.json
mkdir -p "$(dirname "$palette")"
printf '%s\n' '{"colors":{"primary":"#20c090"}}' > "$palette"
kill -TERM "$pid"
for _ in {1..50}; do
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
done
! kill -0 "$pid" 2>/dev/null
sway "exec qs -p '$root/source/shell'" >/dev/null
for _ in {1..50}; do
    if sandbox ipc island __probe__ 2>/dev/null | grep -q '^Function not found'; then break; fi
    sleep 0.1
done
[[ $(sandbox ipc island state | jq -c "$placed") == '[["agenda",2,2],["week",2,1]]' ]]
sandbox ipc settings open island >/dev/null
sleep 0.8
sandbox ipc island edit true >/dev/null
sandbox ipc island resize 0 2 3 >/dev/null
sandbox ipc island resize 1 3 1 >/dev/null
sleep 0.8
[[ $(sandbox ipc island state | jq -c "$placed") == '[["agenda",2,3],["week",3,1]]' ]]
jq -e '[.home.items[].variant] == ["agenda", "week"]' "$state/island.json" >/dev/null
echo 'ok: placed week and agenda survived a shell restart and re-edit'

sheet chapman/calendar 0
shot calendar-palette
python3 tests/fixtures/variants-a-pixels.py "$shots" palette

errors=$(journalctl --user -u "$unit" --since "$started" -o cat --no-pager \
    | grep -aE 'ReferenceError|TypeError|Binding loop|Cannot assign|Unable to assign|module chapman/' \
    | grep -aFv 'SettingsRow.qml[174:21]: Unable to assign [undefined] to QString' || true)
[[ -z $errors ]] || { printf '%s\n' "$errors" >&2; exit 1; }
echo 'ALL VARIANTS A CONTRACT ASSERTIONS GREEN'
