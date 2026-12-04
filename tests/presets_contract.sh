#!/usr/bin/env bash
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
cd "$repo"
export CHAPMAN_SANDBOX_ID=${CHAPMAN_SANDBOX_ID:-presets-r4}
sandbox() { bin/chapman-sandbox "$@"; }
root=${XDG_RUNTIME_DIR:?}/chapman-sandbox-$CHAPMAN_SANDBOX_ID
state=$root/home/.local/state/chapman-shell
cfg=$state/config/island.json
presets=$state/config/presets.json
shots=shots/presets-r4
mkdir -p "$shots"

OK_COUNT=0
SKIP_COUNT=0
SKIP_NAMES=""
fail() { echo "FAIL: $*" >&2; exit 1; }
ok() { echo "ok: $*"; OK_COUNT=$((OK_COUNT+1)); }
skip() { echo "SKIPPED: $*"; SKIP_COUNT=$((SKIP_COUNT+1)); SKIP_NAMES="$SKIP_NAMES ${1%% *}"; }
unit() { echo "chapman-sandbox-$CHAPMAN_SANDBOX_ID.service"; }
qml_errors_since() {
    journalctl --user -u "$(unit)" --since "$1" --no-pager 2>/dev/null \
        | grep -E "ReferenceError|TypeError|is not defined|Cannot read|Cannot assign to non-existent property|Unable to assign|(WARN scene|ERROR).*(IslandConfig|IslandSection|SettingsWindow|presets)" \
        | grep -v "SettingsRow.qml\[174" || true
}

ipc() { sandbox ipc presets "$@"; }
hsh() { sha256sum "$1" | cut -d' ' -f1; }
grid_state() { jq -S -c '{columns: .home.columns, rows: .home.rows, cell: .home.cell, gap: .home.gap, items: [.home.items[] | {id, col, row, span, rowSpan, enabled}]}' "$cfg"; }
rest_state() { jq -S -c '{left: .rest.left, center: .rest.center, right: .rest.right}' "$cfg"; }
bar_state() { jq -S -c '.rest.layout' "$cfg"; }
preset_grid() { jq -S -c --arg name "$1" '.presets[] | select(.name == $name) | {columns: .grid.columns, rows: .grid.rows, cell: .grid.cell, gap: .grid.gap, items: [.grid.items[] | {id, col, row, span, rowSpan, enabled}]}' "$presets"; }
preset_rest() { jq -S -c --arg name "$1" '.presets[] | select(.name == $name) | {left: .rest.left, center: .rest.center, right: .rest.right}' "$presets"; }
result_field() { jq -r "$1" <<<"$2"; }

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

start_fixture() {
    clean_root
    sandbox start --defaults --tree >/dev/null 2>&1 || fail "sandbox start"
    mkdir -p "$(dirname "$cfg")"
    cp tests/fixtures/presets.json "$cfg"
    sleep 1.4
}

mutate_state() {
    local rows=$1 cols=$2 variant=$3 gap=$4
    jq --argjson rows "$rows" --argjson cols "$cols" --arg variant "$variant" --argjson gap "$gap" '
        .home.rows = $rows
        | .home.columns = $cols
        | .home.items = [{"id": "clock", "span": 2, "rowSpan": 1, "col": 0, "row": 0, "enabled": true}]
        | .rest.center.items = [{"id": "clock", "enabled": true, "variant": $variant}]
        | .rest.layout.gap = $gap' "$cfg" > "$cfg.tmp"
    mv "$cfg.tmp" "$cfg"
    sleep 1.2
}

assert_edited_state() {
    [[ "$(grid_state)" == "$(cat /tmp/presets-r4-grid.json)" ]] || fail "grid differs from the edited layout"
    [[ "$(rest_state)" == "$(cat /tmp/presets-r4-rest.json)" ]] || fail "rest zones differ from the edited layout"
}

click() {
    sandbox click "$1" "$2" move
    sleep 0.08
    sandbox click "$1" "$2" press
    sleep 0.08
    sandbox click "$1" "$2" release
    sleep 0.5
}

scroll_settings() {
    sandbox click 1300 950 press
    for y in 850 750 650 550 450 350; do sandbox click 1300 $y move; sleep 0.05; done
    sandbox click 1300 350 release
    sleep 0.4
    sandbox click 1300 950 press
    for y in 850 750 650 550 450 350; do sandbox click 1300 $y move; sleep 0.05; done
    sandbox click 1300 350 release
    sleep 0.4
}

echo "== phase 1: save the fixture layout as a preset"
start_fixture
before_grid=$(grid_state)
before_rest=$(rest_state)
list0=$(ipc list)
[[ "$(result_field '.presets | length' "$list0")" == "0" ]] || fail "fresh state already has presets"
saved=$(ipc save night)
[[ "$(result_field '.ok' "$saved")" == "true" ]] || fail "save refused: $saved"
sleep 1
[[ -f $presets ]] || fail "presets.json was not written"
[[ "$(jq -S -c '.presets[0] | keys' "$presets")" == '["created","grid","name","rest"]' ]] || fail "preset schema changed"
[[ "$(jq -S -c '.presets[0].grid | keys' "$presets")" == '["cell","columns","gap","items","rows"]' ]] || fail "grid schema changed"
[[ "$(jq -S -c '.presets[0].rest | keys' "$presets")" == '["center","left","right"]' ]] || fail "preset stores more than the three rest zones"
[[ "$(preset_grid night)" == "$before_grid" ]] || fail "saved grid differs from the fixture layout"
[[ "$(preset_rest night)" == "$before_rest" ]] || fail "saved rest zones differ from the rest bar"
ok "preset night captured grid and the three rest zones exactly"

[[ "$(jq -r '[.. | objects | keys[]] | map(select(. == "theme" or . == "themes" or . == "awake" or . == "dnd" or . == "modules" or . == "apps" or . == "layout")) | length' "$presets")" == "0" ]] || fail "preset carries bar layout, theme or service state"
grep -Eq '"(awake|dnd|lid-open|power|theme)"' "$presets" && fail "preset json mentions service or theme state"
ok "bar layout, themes and service state excluded from the preset json"

echo "== phase 2: apply refuses without confirm and keeps the edited layout"
mutate_state 3 5 date 21
grid_state > /tmp/presets-r4-grid.json
rest_state > /tmp/presets-r4-rest.json
edited_bar=$(bar_state)
[[ "$(cat /tmp/presets-r4-grid.json)" != "$before_grid" ]] || fail "fixture mutation had no effect"
sha_before=$(hsh "$cfg")
refused=$(ipc apply night false)
[[ "$(result_field '.ok' "$refused")" == "false" ]] || fail "apply without confirm went through"
[[ "$(result_field '.error' "$refused")" == *confirmation* ]] || fail "refusal does not name the confirmation"
[[ "$(result_field '[.plan.changes[]] | join(",")' "$refused")" == *tiles* ]] || fail "refusal plan does not list the tiles"
[[ "$(result_field '[.plan.changes[]] | join(",")' "$refused")" == *"rest zones"* ]] || fail "refusal plan does not list the rest zones"
[[ "$(result_field '.plan.preset.tiles | length' "$refused")" == "3" ]] || fail "refusal plan does not describe the preset layout"
[[ "$(result_field '.plan.current.tiles | length' "$refused")" == "1" ]] || fail "refusal plan does not describe what would be lost"
sleep 0.8
[[ "$(hsh "$cfg")" == "$sha_before" ]] || fail "refused apply rewrote island.json"
assert_edited_state
ok "apply without confirm refused with a plan, island.json byte-identical"

echo "== phase 3: apply with confirm replaces the layout wholesale"
applied=$(ipc apply night true)
[[ "$(result_field '.ok' "$applied")" == "true" ]] || fail "confirmed apply failed: $applied"
sleep 1.2
[[ "$(grid_state)" == "$before_grid" ]] || fail "grid did not come back exactly"
[[ "$(rest_state)" == "$before_rest" ]] || fail "rest zones did not come back exactly"
[[ "$(bar_state)" == "$edited_bar" ]] || fail "apply overwrote rest.layout"
[[ "$(ipc list | jq -r .undo)" == "true" ]] || fail "apply left no undo slot"
ok "confirmed apply restored grid and rest zones, kept rest.layout byte-identical, armed undo"

echo "== phase 4: undo returns the layout the apply replaced"
undone=$(ipc undo)
[[ "$(result_field '.ok' "$undone")" == "true" ]] || fail "undo failed: $undone"
sleep 1.2
assert_edited_state
[[ "$(bar_state)" == "$edited_bar" ]] || fail "undo overwrote rest.layout"
[[ "$(ipc list | jq -r .undo)" == "false" ]] || fail "undo slot survived the undo"
empty=$(ipc undo)
[[ "$(result_field '.ok' "$empty")" == "false" ]] || fail "second undo had something to restore"
ok "undo brought back the edited layout, kept rest.layout, left one empty slot"

echo "== phase 5: UI apply goes through the inline confirmation"
marker=$(date '+%Y-%m-%d %H:%M:%S')
sleep 0.3
sandbox ipc settings open island >/dev/null
sleep 1.2
scroll_settings
scroll_settings
sandbox shot "$shots/01-settings-presets.png"
sha_before=$(hsh "$cfg")
click 1283 1019
sandbox shot "$shots/02-inline-confirm.png"
[[ "$(hsh "$cfg")" == "$sha_before" ]] || fail "UI apply without confirm changed the layout"
assert_edited_state
click 1400 1055
sandbox shot "$shots/03-cancelled.png"
[[ "$(hsh "$cfg")" == "$sha_before" ]] || fail "cancel changed the layout"
assert_edited_state
click 1283 1055
click 1283 1055
sleep 0.8
sandbox shot "$shots/04-applied.png"
[[ "$(grid_state)" == "$before_grid" ]] || fail "UI replace layout did not restore the grid"
[[ "$(rest_state)" == "$before_rest" ]] || fail "UI replace layout did not restore the rest zones"
[[ "$(bar_state)" == "$edited_bar" ]] || fail "UI replace layout overwrote rest.layout"
errs=$(qml_errors_since "$marker")
[[ -z "$errs" ]] || fail "QML errors while rendering the preset UI: $errs"
ok "UI confirm, cancel and replace ran through sandbox clicks, frames 01-04 captured"
sandbox ipc settings toggle >/dev/null
sleep 0.6

echo "== phase 6: delete removes the preset"
removed=$(ipc remove night)
[[ "$(result_field '.ok' "$removed")" == "true" ]] || fail "delete failed: $removed"
sleep 1
[[ "$(ipc list | jq -r '.presets | length')" == "0" ]] || fail "preset stayed in the list"
[[ "$(jq -r '.presets | length' "$presets")" == "0" ]] || fail "preset stayed in presets.json"
missing=$(ipc remove night)
[[ "$(result_field '.ok' "$missing")" == "false" ]] || fail "deleting a missing preset succeeded"
ok "delete dropped the preset from json and the list"

echo "== phase 7: saving the same name twice keeps one entry with the latest content"
added=$(ipc save dup)
[[ "$(result_field '.ok' "$added")" == "true" ]] || fail "save dup failed: $added"
sleep 0.8
mutate_state 4 6 time 9
saved=$(ipc save dup)
[[ "$(result_field '.ok' "$saved")" == "true" ]] || fail "second save dup failed: $saved"
sleep 0.8
[[ "$(jq -r '[.presets[] | select(.name == "dup")] | length' "$presets")" == "1" ]] || fail "duplicate preset entries"
[[ "$(preset_grid dup)" == "$(grid_state)" ]] || fail "deduplicated preset kept the stale grid"
[[ "$(preset_rest dup)" == "$(rest_state)" ]] || fail "deduplicated preset kept the stale rest zones"
removed=$(ipc remove dup)
[[ "$(result_field '.ok' "$removed")" == "true" ]] || fail "delete dup failed: $removed"
sleep 0.8
ok "second save under the same name replaced the entry instead of adding one"

echo "== phase 8: presets survive a restart and still apply"
saved=$(ipc save day)
[[ "$(result_field '.ok' "$saved")" == "true" ]] || fail "save day failed: $saved"
sleep 1
day_grid=$(grid_state)
day_rest=$(rest_state)
mutate_state 3 5 date 21
sleep 0.5
bar_before=$(bar_state)
cp "$cfg" /tmp/presets-r4-island.json
cp "$presets" /tmp/presets-r4-presets.json
clean_root
sandbox start --tree >/dev/null 2>&1 || fail "restart"
mkdir -p "$(dirname "$cfg")"
cp /tmp/presets-r4-island.json "$cfg"
cp /tmp/presets-r4-presets.json "$presets"
sleep 1.6
[[ "$(ipc list | jq -r '.presets[0].name')" == "day" ]] || fail "preset list empty after restart"
applied=$(ipc apply day true)
[[ "$(result_field '.ok' "$applied")" == "true" ]] || fail "apply after restart failed: $applied"
sleep 1.2
[[ "$(grid_state)" == "$day_grid" ]] || fail "grid after restart apply differs"
[[ "$(rest_state)" == "$day_rest" ]] || fail "rest after restart apply differs"
[[ "$(bar_state)" == "$bar_before" ]] || fail "rest.layout after restart apply differs"
ok "preset day persisted through restart and applied exactly"

echo "== teardown"
clean_root
echo "SUMMARY: $OK_COUNT ok, $SKIP_COUNT skipped"
if [[ "$SKIP_COUNT" != "0" ]]; then
    echo "skipped phases:$SKIP_NAMES"
    echo "ALL PRESET CONTRACT ASSERTIONS GREEN ($SKIP_COUNT skipped)"
else
    echo "ALL PRESET CONTRACT ASSERTIONS GREEN"
fi