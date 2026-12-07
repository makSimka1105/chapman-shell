#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export CHAPMAN_SANDBOX_ID=${CHAPMAN_SANDBOX_ID:-panels-r3}
sandbox() { bin/chapman-sandbox "$@"; }
ipc() { sandbox ipc "$@"; }
shots=shots/panels-r3
mkdir -p "$shots"
count=0
check() {
    local route state
    route=$(ipc panel route)
    state=$(ipc notch state)
    if [[ $route != "$1" || ${state%% *} != "$2" ]]; then
        echo "FAIL: expected $1/$2, got $route/$state" >&2
        exit 1
    fi
    echo "ok: ${route:-closed}/$state"
    count=$((count+1))
}
frame() { sleep 0.6; sandbox shot "$shots/$1.png"; }
unit=chapman-sandbox-$CHAPMAN_SANDBOX_ID.service
runtime=$XDG_RUNTIME_DIR/chapman-sandbox-$CHAPMAN_SANDBOX_ID
stop() {
    sandbox stop && return
    umount -l "$runtime/doc" 2>/dev/null || true
    umount -l "$runtime/gvfs" 2>/dev/null || true
    sandbox stop
}
trap stop EXIT
sandbox start --tree --defaults
started=$(date -d "$(systemctl --user show "$unit" -p ExecMainStartTimestamp --value)" +%s)
displays=("$runtime"/wayland-[0-9]*)
keyboard() { XDG_RUNTIME_DIR=$runtime WAYLAND_DISPLAY=${displays[0]##*/} wtype "$@"; }
XDG_RUNTIME_DIR=$runtime WAYLAND_DISPLAY=${displays[0]##*/} wtype -s 60000 &
seat_keyboard=$!
trap 'kill "$seat_keyboard" 2>/dev/null || true; stop' EXIT
ipc panel open home
check home home
frame home
ipc panel open wifi
check wifi control
frame wifi
ipc panel back
check home home
ipc panel close
check '' rest
ipc notch themes
check themes themes
frame themes
ipc panel menu
check menu menu
frame menu
[[ $(ipc panel menuFocused) == true ]]
echo 'ok: menu has active keyboard focus'
count=$((count+1))
keyboard -s 150 -k w -s 100
check wifi control
frame keyboard-wifi
keyboard -s 150 -k Escape -s 100
check menu menu
frame back-menu
sandbox click 960 60
sleep 0.3
check wifi control
frame mouse-wifi
ipc panel back
check menu menu
keyboard -s 150 -k Escape -s 100
check themes themes
ipc panel close
check '' rest
check_focus_released() {
    [[ $(ipc panel menuFocused) == false ]]
    echo 'ok: menu keyboard focus released'
    count=$((count+1))
}
check_focus_released
ipc panel open home
ipc panel open wifi
ipc panel open home
check home home
ipc panel back
check '' rest
ipc panel open home
ipc panel menu
keyboard -s 150 -k Escape -s 100
check home home
check_focus_released
keyboard -s 150 -k Escape -s 100
check '' rest
ipc panel menu
sandbox state | grep 'Last pointer request:'
sandbox click 1900 1000 move
sandbox state | grep 'Last pointer request:'
ipc panel close
sleep 0.8
check '' rest
check_focus_released
journalctl --user -u "$unit" --since "@$started" -o short-unix --no-pager | awk -v started="$started" '
    $1 >= started && $1 <= started + 15 && /\]: +WARN: QQmlExpression: Attempted to evaluate an expression in an invalid context$/ && ++startupWarnings <= 3 { next }
    /invalid context|(WARN|ERROR).*(PanelRegistry|PanelMenu|Notch(Content)?\.qml|ControlView|ThemesView|shell\.qml)/ { print; failed = 1 }
    END { exit failed }
'
echo "SUMMARY ok=$((count+1)) skipped=0"
