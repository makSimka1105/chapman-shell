#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export CHAPMAN_SANDBOX_ID=shape-r1
root=${XDG_RUNTIME_DIR:?}/chapman-sandbox-$CHAPMAN_SANDBOX_ID
state=$root/home/.local/state
sandbox() { bin/chapman-sandbox "$@"; }
trap 'sandbox stop' EXIT
sandbox stop
sandbox start --tree --defaults
mkdir -p "$state/theme" "$state/chapman-shell/config"
printf '{}' > "$state/theme/colors.json"
pid=$(XDG_RUNTIME_DIR="$root" qs list --all | awk '/Process ID:/ {print $NF}')
kill -TERM "$pid"
for attempt in {1..50}; do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
defaults=shell/defaults/island.json
gap=$(python3 -c 'import json; print(json.load(open("shell/defaults/island.json"))["motion"]["detachGap"])')
jq 'del(.shape)' "$defaults" > "$state/chapman-shell/config/island.json"
SWAYSOCK=$(echo "$root"/sway-ipc.*.sock) "$root/msg" "exec qs -p '$root/source/shell'"
for attempt in {1..60}; do sandbox ipc notch state >/dev/null 2>&1 && break; sleep 0.1; done
for theme in dark light; do
    printf '{"variant":"%s","colors":{"surface":"#eeeeee"}}\n' "$theme" > "$state/theme/colors.json"
    sleep 0.5
    SWAYSOCK=$(echo "$root"/sway-ipc.*.sock) "$root/msg" 'output * bg #578399 solid_color'
    sandbox click 20 500 move
    shapes=(notch island)
    if [[ $theme == dark ]]; then shapes=(default "${shapes[@]}"); fi
    for shape in "${shapes[@]}"; do
        if [[ $shape != default ]]; then
            jq --arg shape "$shape" '.shape=$shape' "$defaults" > "$state/chapman-shell/config/island.json"
        fi
        for mode in rest search; do
            if [[ $mode == search ]]; then sandbox ipc spotlight toggle; fi
            sleep 1
            [[ $(sandbox ipc notch state) == "$mode"* ]]
            previous=-1
            for attempt in {1..15}; do
                sandbox shot "$root/$mode.png"
                reading=$(PYTHONPATH=tests/fixtures python3 - "$root/$mode.png" "$theme" "$shape" "$mode" "$gap" "$previous" <<'PY'
import sys
from limits_frames import load, pixel
path, theme, shape, mode, gap, previous = sys.argv[1:]
rows, channels, width, _ = load(path)
color = (0,) * 3 if theme == 'dark' else (238,) * 3
bands = [[x for x in range(width//4, 3*width//4) if pixel(rows, channels, x, y) == color] for y in range(160)]
y = next(i for i, xs in enumerate(bands) if len(xs) > 60)
if mode == 'search' and y != int(previous):
    print(y)
    sys.exit()
detached = shape == 'island' or mode == 'search'
expected_gap = int(gap) if mode == 'search' else int(gap) / 2 if detached else 0
assert y in (expected_gap, 96 + expected_gap), (theme, shape, mode, y)
assert (min(bands[y]) > min(bands[y+6])) == detached, (theme, shape, mode, y)
print('ok:', theme, shape, mode, y)
PY
                )
                if [[ $reading == ok:* ]]; then echo "$reading"; break; fi
                previous=$reading
                sleep 0.2
            done
            [[ $reading == ok:* ]]
        done
        sandbox ipc spotlight toggle
    done
done
