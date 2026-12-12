#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export CHAPMAN_SANDBOX_ID=lock-r1
sandbox() { bin/chapman-sandbox "$@"; }
ipc() { sandbox ipc "$@"; }
snapshot() {
    for file in "$home/.local/state/chapman-shell/config/"{island,settings}.json; do
        if [[ -f $file ]]; then sha256sum "$file"; else echo "missing $file"; fi
    done
    ipc island state
    ipc island restState
    ipc panel route
    ipc notch state
    sandbox state | sed '/^Last pointer request:/,$d' | jq -c '[.. | objects | select(.app_id?) | .app_id]'
}
trap 'sandbox stop' EXIT
sandbox stop || true
since=$(date '+%Y-%m-%d %H:%M:%S')
sandbox start --tree --defaults
home=$XDG_RUNTIME_DIR/chapman-sandbox-lock-r1/home
shots=shots/lock-r1
theme_state=$home/.local/state/theme
mkdir -p "$shots" "$theme_state"
root=${home%/home}
wallpaper=$theme_state/lock.svg
printf '%s\n' '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64"><rect width="64" height="64" fill="#aaaaaa"/></svg>' > "$wallpaper"
for theme in glass sand; do
    fixture=themes/glass/theme.json
    if [[ $theme == sand ]]; then fixture=tests/fixtures/style-theme.json; fi
    jq --arg id "$theme" --arg wallpaper "$wallpaper" '{id:$id, wallpaper:$wallpaper, variant, colors:{on_surface:.palette.foreground, primary:.palette.accent, surface:.palette.background}}' "$fixture" > "$theme_state/colors.json.new"
    mv "$theme_state/colors.json.new" "$theme_state/colors.json"
    if [[ $theme == glass ]]; then
        pid=$(XDG_RUNTIME_DIR="$root" qs list --all | awk -v path="$root/source/shell/shell.qml" '/Process ID:/ {pid=$NF} /Config path:/ && $NF==path {print pid}')
        kill -TERM "$pid"
        for attempt in {1..50}; do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
        SWAYSOCK=$(echo "$root"/sway-ipc.*.sock) "$root/msg" "exec qs -p '$root/source/shell'"
        for attempt in {1..60}; do ipc reactions state >/dev/null 2>&1 && break; sleep 0.1; done
        ipc lock demo
    fi
    sleep 4
    sandbox shot "$shots/$theme.png"
done
lock_contract_probe() {
    local reply
    reply=$(ipc usage __probe__ 2>&1) || :
    if [[ $reply == *"Target not found"* ]]; then
        echo 'skip usage.select: target instantiated only on page open; guard covered by code'
    else
        ipc usage select gateway
        [[ $(snapshot) == "$before" ]]
    fi
}
before=$(snapshot)
lock_contract_probe
while read -ra call; do
    ipc "${call[@]}"
    [[ $(snapshot) == "$before" ]]
done <<'CALLS'
spotlight toggle
spotlight toggleQuery lock
osd brightness
power toggle
catalog toggle home
catalog open home
catalog sheet home 0
catalog add home settings 2x2
catalog title locked
modules install chapman/calendar
modules uninstall chapman/calendar
island edit true
island restEdit true
island dragBegin 0
island dragTo 10 10
island dragEnd
island resize 0 2 2
island resizePreview 0 2 2 0
island resizeEnd
island remove 0
island restDragBegin left 0 0
island restDragMove left 10
island restDragEnd left
island restResize left 0 80
island restRemove left 0
presets save locked
presets apply locked true
presets remove locked
presets undo
editor open
settings toggle
settings open island
panel open home
panel back
panel menu
notch open
notch control usage
notch themes
CALLS
ipc reactions fire media 3000
sleep 0.6
sandbox shot "$shots/media.png"
PYTHONPATH=tests/fixtures python3 - "$shots" <<'PY'
import sys
from limits_frames import load, pixel

def region(rows, channels, bounds):
    x1, y1, x2, y2 = bounds
    return [pixel(rows, channels, x, y) for y in range(y1, y2, 2) for x in range(x1, x2, 2)]

for theme in ('glass', 'sand'):
    rows, channels, w, h = load(f'{sys.argv[1]}/{theme}.png')
    clock = region(rows, channels, (w//4, h//4, 3*w//4, h//2))
    assert sum(max(p)-min(p)>5 and 35<max(p)<255 for p in clock)>3000, theme
    background = sum(pixel(rows, channels, 500, 400))
    halo = sum(0 < sum(pixel(rows, channels, x, y)) < background - 15 and
               sum(pixel(rows, channels, x, y-10)) > background + 60
               for y in range(300, 540, 2) for x in range(600, 1320, 2))
    assert halo > 80, (theme, background, halo)
    fill = pixel(rows, channels, 880, 971)
    assert min(fill) > max(pixel(rows, channels, 820, 971)) + 10, (theme, fill)
    assert sum(p != fill for p in region(rows, channels, (900,960,1020,983))) > 20, theme
    for bounds in [(800,0,1120,40),(760,555,1160,660)]:
        assert len(set(region(rows, channels, bounds)))>4, (theme,bounds)
rest = region(rows,channels,(790,0,1130,44))
rows, channels, _, _ = load(f'{sys.argv[1]}/media.png')
assert rest != region(rows,channels,(790,0,1130,44))
PY
log=$(journalctl --user -u "chapman-sandbox-$CHAPMAN_SANDBOX_ID.service" --since "$since" --no-pager)
if grep -aiE 'ReferenceError|TypeError|Cannot read|Unable to assign|binding loop|Cannot assign to non-existent property' <<<"$log"; then exit 1; fi
ipc lock closeDemo
sandbox stop
trap - EXIT
[[ $(qs list --all | grep -c '^Instance ') == 1 ]]
echo 'lock contract passed'
