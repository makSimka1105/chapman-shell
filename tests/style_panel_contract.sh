#!/usr/bin/env bash
set -euo pipefail

# Everything the appearance path touches lives inside the sandbox home: the
# schema, the rendered targets, the configured target templates and the reload
# log. The live niri config is never written.
cd "$(dirname "$0")/.."
export CHAPMAN_SANDBOX_ID=${CHAPMAN_SANDBOX_ID:-settings-style-r31}
root=${XDG_RUNTIME_DIR:?}/chapman-sandbox-$CHAPMAN_SANDBOX_ID
home=$root/home
state=$home/.local/state/chapman-shell
theme_state=$home/.local/state/theme
config_dir=$home/.config/chapman-shell
targets=$config_dir/targets.json
templates=$config_dir/templates
appearance=$state/appearance.json
niri=$theme_state/niri.kdl
ghostty=$theme_state/ghostty
colors=$theme_state/colors.json
current=$theme_state/current.json
reload_log=$home/reload.log
pixels=tests/fixtures/style_panel_pixels.py
shots=shots/settings-style-r31
mkdir -p "$shots"
sandbox() { bin/chapman-sandbox "$@"; }
ipc() { sandbox ipc "$@"; }
sway() { SWAYSOCK=$(echo "$root"/sway-ipc.*.sock) "$root/msg" "$@" >/dev/null 2>&1 || true; }
themed() {
    env HOME="$home" XDG_DATA_HOME= XDG_CONFIG_HOME= XDG_STATE_HOME= XDG_CACHE_HOME= \
        CHAPMAN_STATE="$state" CHAPMAN_THEME_STATE="$theme_state" bin/chapman-shell "$@"
}
count=0
fail() { echo "FAIL: $*" >&2; exit 1; }
ok() { echo "ok: $*"; count=$((count + 1)); }
stop() { sandbox stop >/dev/null 2>&1 || true; }
trap stop EXIT
hash() { sha256sum "$1" 2>/dev/null | cut -d' ' -f1; }
reloads() { wc -l < "$reload_log" 2>/dev/null || echo 0; }
state_json() { ipc style state | jq -r "$1"; }
write_targets() {
    cat > "$targets" <<JSON
{
  "niri.kdl": { "template": "$templates/niri.kdl", "path": "$niri", "reload": "printf 'niri\\n' >> '$reload_log'" },
  "ghostty": { "template": "$templates/ghostty", "path": "$ghostty", "reload": "printf 'ghostty\\n' >> '$reload_log'" }
}
JSON
}
rewrite_targets() {
    jq "$1" "$targets" > "$home/targets.tmp"
    mv "$home/targets.tmp" "$targets"
}
wait_appearance() {
    local filter=$1 attempt
    for attempt in {1..60}; do
        if jq -e "$filter" "$appearance" >/dev/null 2>&1; then
            return 0
        fi
        sleep 0.1
    done
    fail "appearance.json never matched $filter: $(cat "$appearance" 2>/dev/null)"
}
wait_render() {
    local pattern=$1 file=${2:-$niri} attempt
    for attempt in {1..60}; do
        if grep -qE "$pattern" "$file" 2>/dev/null; then
            return 0
        fi
        sleep 0.1
    done
    fail "the rendered $file never matched $pattern: $(grep -E 'corner-radius|gaps|opacity|blur' "$file" 2>/dev/null)"
}
wait_reload() {
    local least=$1 attempt
    for attempt in {1..60}; do
        if (( $(reloads) >= least )); then
            return 0
        fi
        sleep 0.1
    done
    fail "the target reloads stopped at $(reloads) of $least"
}
wait_tokens() {
    local filter=$1 attempt
    for attempt in {1..60}; do
        if jq -e "$filter" <<<"$(state_json .tokens)" >/dev/null 2>&1; then
            return 0
        fi
        sleep 0.1
    done
    fail "the shell tokens never matched $filter: $(state_json .tokens)"
}
add_broken_target() {
    jq --arg template "$PWD/tests/fixtures/style-broken.kdl" --arg path "$theme_state/later.kdl" \
        '. + {"later.kdl": {"template": $template, "path": $path}}' "$targets" > "$home/targets.tmp"
    mv "$home/targets.tmp" "$targets"
}
origin() {
    sandbox state | awk '/^Last pointer request:/ {exit} {print}' | jq -er '
        first(.. | objects | select(.name == "chapman-settings")) | "\(.rect.x + .window_rect.x) \(.rect.y + .window_rect.y)"'
}
box() {
    local raw ox oy
    raw=$(ipc style box "$1")
    [[ $(jq -r '.found' <<<"$raw") == true ]] || fail "no $1 on screen: $raw"
    read -r ox oy <<<"$(origin)"
    jq -r --argjson ox "$ox" --argjson oy "$oy" '"\(.x + $ox) \(.y + $oy) \(.width) \(.height)"' <<<"$raw"
}
frame() {
    sleep 0.6
    sandbox shot "$shots/$1"
}
click_at() {
    sandbox click "$1" "$2" move
    sleep 0.05
    sandbox click "$1" "$2"
}
corner_run() {
    python3 "$pixels" corner "$shots/$1" "$2" "$3" "$4" "$5"
}
open_tab() {
    local attempt width
    ipc settings open "$1" >/dev/null
    for attempt in {1..25}; do
        sway '[title="^chapman-settings$"] floating disable'
        width=$(sandbox state | awk '/^Last pointer request:/ {exit} {print}' | jq -r 'first(.. | objects | select(.name == "chapman-settings")) | .rect.width')
        if [[ $width == 1920 ]]; then
            sleep 0.6
            return 0
        fi
        sleep 0.2
    done
    fail "the settings window kept the width $width"
}
scroll_by() {
    local delta=$1 ox oy x y0 step
    read -r ox oy <<<"$(origin)"
    x=$((ox + 900))
    y0=$((oy + 850))
    (( y0 - delta > oy + 10 )) || delta=$((y0 - oy - 10))
    sandbox click "$x" "$y0" press
    sleep 0.1
    for step in 1 2 3 4 5 6; do
        sandbox click "$x" $((y0 - delta * step / 6)) move
        sleep 0.05
    done
    sandbox click "$x" $((y0 - delta)) release
    sleep 0.6
}
click_action_in_view() {
    local label=$1 attempt raw y target delta ox oy
    for attempt in {1..8}; do
        raw=$(ipc presets buttonBox "$label")
        [[ $(jq -r '.ok' <<<"$raw") == true ]] || fail "no action button $label: $raw"
        y=$(jq -r .y <<<"$raw")
        if (( y > 90 && y < 900 )); then
            read -r ox oy <<<"$(origin)"
            click_at $((ox + $(jq -r .x <<<"$raw"))) $((oy + y))
            sleep 0.6
            return 0
        fi
        target=$((y - 500))
        delta=$target
        (( delta > 400 )) && delta=400
        (( delta < -400 )) && delta=-400
        scroll_by "$delta"
    done
    fail "could not bring the action $label into view"
}

stop
sandbox start --tree --defaults
since=$(date '+%Y-%m-%d %H:%M:%S')
mkdir -p "$theme_state" "$templates" "$home/.local/share/chapman-shell/themes/soft/wallpapers"
jq '.name = "Soft" | .glass.opacity = 0.55' themes/glass/theme.json > "$home/.local/share/chapman-shell/themes/soft/theme.json"
cp nix/templates/niri.kdl "$templates/niri.kdl"
cp nix/templates/ghostty "$templates/ghostty"
printf '\n// configured niri target\n' >> "$templates/niri.kdl"
printf '\n# configured ghostty target\n' >> "$templates/ghostty"
write_targets

themed theme soft >/dev/null 2>"$home/apply.err" || fail "the first theme apply failed: $(cat "$home/apply.err")"
grep -q "configured niri target" "$niri" || fail "the niri target did not render the configured template: $(head -3 "$niri")"
grep -q "configured ghostty target" "$ghostty" || fail "the ghostty target did not render the configured template"
jq -e '.schema_version == 1 and .geometry.corner_radius == 22 and .geometry.gap == 20
    and .geometry.struts.top == 3 and .geometry.struts.left == 0 and .geometry.struts.right == 0
    and .geometry.struts.bottom == 0 and .geometry.border_width == 0 and .geometry.focus_ring_width == 1
    and .glass.blur == true and .glass.blur_radius == 20' "$appearance" >/dev/null \
    || fail "the fresh schema is not the effective live geometry: $(cat "$appearance")"
jq -e '.glass.opacity == 0.55' "$appearance" >/dev/null || fail "the schema did not take the glass opacity of the theme"
grep -qE '^    gaps 20$' "$niri" || fail "the configured niri template did not render the schema gaps"
grep -qE 'geometry-corner-radius 22' "$niri" || fail "the configured niri template did not render the schema corner radius"
grep -qE '^background-opacity = 0.55$' "$ghostty" || fail "the configured ghostty template did not render the schema opacity"
grep -qE '^background-blur = 20$' "$ghostty" || fail "the configured ghostty template did not render the blur intensity: $(grep background-blur "$ghostty")"
ok "a configured target template wins over the shipped one and every appearance value renders through it"

mv "$appearance" "$home/appearance.previous"
themed appearance >/dev/null
jq -e '.schema_version == 1 and .geometry.corner_radius == 22 and .geometry.gap == 20 and .glass.opacity == 0.55' "$appearance" >/dev/null \
    || fail "an absent schema did not come back as the theme defaults: $(cat "$appearance")"
ok "an absent schema is rebuilt from the defaults without a manual step"

cat > "$appearance" <<'JSON'
{"schema_version": 0, "geometry": {"corner_radius": 24, "gap": "34", "focus_ring_width": "wide", "border_width": "2"}, "glass": {"opacity": "0.5"}}
JSON
themed appearance >/dev/null || fail "the migration threw on a value it should only ignore"
jq -e '.schema_version == 1 and .geometry.corner_radius == 24 and .geometry.gap == 34
    and .geometry.focus_ring_width == 1 and .geometry.border_width == 2
    and .geometry.struts.top == 3 and .glass.opacity == 0.5 and .glass.blur == true' "$appearance" >/dev/null \
    || fail "the old schema was not migrated: $(cat "$appearance")"
ok "an older schema keeps its numbers, coerces the parseable ones and falls back on the rest without throwing"

cp "$appearance" "$home/schema.good"
printf '{"schema_version": 99, "geometry": {"corner_radius": 40}}\n' > "$appearance"
future_hash=$(hash "$appearance")
before_reloads=$(reloads)
if themed appearance >/dev/null 2>"$home/future.err"; then
    fail "a schema from a newer version was rewritten"
fi
grep -q "newer than" "$home/future.err" || fail "the newer schema was refused without a notice: $(cat "$home/future.err")"
[[ $(hash "$appearance") == "$future_hash" ]] || fail "the refused read rewrote the newer schema"
if themed appearance set geometry.gap 40 >/dev/null 2>"$home/future-set.err"; then
    fail "a newer schema was written through"
fi
grep -q "newer than" "$home/future-set.err" || fail "the refused write printed no notice"
[[ $(hash "$appearance") == "$future_hash" ]] || fail "the refused write touched the newer schema"
(( $(reloads) == before_reloads )) || fail "the refused write reloaded the targets"
cp "$home/schema.good" "$appearance"
ok "a schema from a newer version is refused with a notice, left byte identical and never reloaded"

themed appearance reset >/dev/null
jq -e '.schema_version == 1 and .geometry.corner_radius == 22 and .geometry.gap == 20 and .geometry.border_width == 0 and .glass.opacity == 0.55' "$appearance" >/dev/null \
    || fail "reset did not restore the shipped schema: $(cat "$appearance")"
wait_render 'geometry-corner-radius 22'
grep -qE '^    gaps 20$' "$niri" || fail "reset did not render the shipped gaps"
ok "reset returns the schema to the shipped geometry and renders it again"

add_broken_target
schema_hash=$(hash "$appearance")
niri_hash=$(hash "$niri")
ghostty_hash=$(hash "$ghostty")
before_reloads=$(reloads)
if themed appearance set geometry.gap 42 2>"$home/rollback.err"; then
    fail "a template that does not render did not fail the apply"
fi
grep -q "rolled back" "$home/rollback.err" || fail "the apply failed without a rollback notice: $(cat "$home/rollback.err")"
[[ $(hash "$appearance") == "$schema_hash" ]] || fail "the failed apply kept the new schema: $(cat "$appearance")"
[[ $(hash "$niri") == "$niri_hash" ]] || fail "the failed apply left niri.kdl on the new schema"
[[ $(hash "$ghostty") == "$ghostty_hash" ]] || fail "the failed apply left ghostty on the new schema"
[[ ! -e $theme_state/later.kdl ]] || fail "the failed apply created the broken target"
(( $(reloads) == before_reloads )) || fail "the failed apply reloaded the targets anyway"
ok "a target that does not render writes nothing: schema, niri, ghostty and the new target all untouched, no reload"

write_targets
chmod 444 "$ghostty"
schema_hash=$(hash "$appearance")
niri_hash=$(hash "$niri")
ghostty_hash=$(hash "$ghostty")
before_reloads=$(reloads)
if themed appearance set geometry.gap 42 2>"$home/partial.err"; then
    fail "a read only target did not fail the apply"
fi
grep -q "rolled back" "$home/partial.err" || fail "the partial write failed without a rollback notice: $(cat "$home/partial.err")"
[[ $(hash "$appearance") == "$schema_hash" ]] || fail "the partial write kept the new schema: $(cat "$appearance")"
[[ $(hash "$niri") == "$niri_hash" ]] || fail "the target written before the failure was not restored"
[[ $(hash "$ghostty") == "$ghostty_hash" ]] || fail "the read only target changed"
(( $(reloads) == before_reloads )) || fail "the partial write reloaded the targets"
chmod 644 "$ghostty"
ok "a target that cannot be written restores the target already written and the schema, with no reload"

add_broken_target
theme_before=$(jq -r .theme "$current")
schema_hash=$(hash "$appearance")
niri_hash=$(hash "$niri")
ghostty_hash=$(hash "$ghostty")
colors_hash=$(hash "$colors")
current_hash=$(hash "$current")
before_reloads=$(reloads)
if themed theme glass 2>"$home/theme.err"; then
    fail "a theme apply went through the broken target"
fi
grep -q "the theme was not applied" "$home/theme.err" || fail "the theme apply failed without a notice: $(cat "$home/theme.err")"
[[ $(jq -r .theme "$current") == "$theme_before" ]] || fail "the failed theme apply switched the current theme"
[[ $(hash "$appearance") == "$schema_hash" ]] || fail "the failed theme apply rewrote the schema"
[[ $(hash "$niri") == "$niri_hash" ]] || fail "the failed theme apply rewrote niri.kdl"
[[ $(hash "$ghostty") == "$ghostty_hash" ]] || fail "the failed theme apply rewrote ghostty"
[[ $(hash "$colors") == "$colors_hash" ]] || fail "the failed theme apply rewrote colors.json"
[[ $(hash "$current") == "$current_hash" ]] || fail "the failed theme apply rewrote current.json"
(( $(reloads) == before_reloads )) || fail "the failed theme apply reloaded the targets"
ok "a theme apply with a failing target restores everything and reloads nothing"

write_targets
rewrite_targets '."niri.kdl".reload = "exit 3"'
before_reloads=$(reloads)
themed appearance set geometry.gap 30 >/dev/null 2>"$home/reload.err" || fail "a failing reload command failed the apply"
grep -q "did not reload: niri.kdl" "$home/reload.err" || fail "the failing reload was not reported: $(cat "$home/reload.err")"
jq -e '.geometry.gap == 30' "$appearance" >/dev/null || fail "the rendered schema was rolled back for a reload failure"
wait_render '^    gaps 30$'
(( $(reloads) == before_reloads + 1 )) || fail "the reload pass logged $(( $(reloads) - before_reloads )) commands instead of the one healthy target"
[[ $(tail -1 "$reload_log") == ghostty ]] || fail "the failing niri reload logged or the healthy ghostty reload did not run"
write_targets
themed appearance set geometry.gap 20 >/dev/null
ok "a reload command that exits non zero is reported on stderr and the rendered config still stands"

open_tab style/geometry
[[ $(state_json .section) == style && $(state_json .page) == geometry ]] || fail "the geometry page did not open"
read -r card_x card_y card_w card_h <<<"$(box card-geometry)"
frame geometry-before.png
before_run=$(corner_run geometry-before.png "$card_x" "$card_y" $((card_x + card_w / 2)) $((card_y + card_h - 12)))
(( before_run >= 2 && before_run <= 12 )) || fail "the card corner does not measure like a ${before_run}px rounded card"
for key in corner-radius window-gap strut-top strut-left strut-right strut-bottom border-width focus-ring-width; do
    read -r row_x row_y row_w row_h <<<"$(box $key-slider)"
    (( row_y > card_y + 20 && row_y + row_h <= card_y + card_h )) || fail "the $key row sits outside the geometry card: $row_y against $card_y..$((card_y + card_h))"
    (( row_x >= card_x && row_x + row_w <= card_x + card_w )) || fail "the $key control sits outside the card width: $row_x+$row_w against $card_x+$card_w"
done
ok "all eight geometry rows sit inside one card and the card corner measures $before_run px"

read -r slider_x slider_y slider_w slider_h <<<"$(box corner-radius-slider)"
before_reloads=$(reloads)
click_at $((slider_x + slider_w - 1)) $((slider_y + slider_h / 2))
wait_appearance '.geometry.corner_radius >= 30'
radius=$(jq -r .geometry.corner_radius "$appearance")
wait_render "geometry-corner-radius $radius"
wait_reload $((before_reloads + 2))
grep -q '^niri$' "$reload_log" || fail "the niri reload command never ran: $(cat "$reload_log")"
grep -q '^ghostty$' "$reload_log" || fail "the ghostty reload command never ran: $(cat "$reload_log")"
wait_tokens '.radiusCard > 20'
ok "the corner radius slider writes $radius px to the schema, renders it into niri.kdl and reloads both targets"

tokens=$(state_json .tokens.radiusCard)
frame geometry-after.png
after_run=$(corner_run geometry-after.png "$card_x" "$card_y" $((card_x + card_w / 2)) $((card_y + card_h - 12)))
(( after_run >= before_run + 2 )) || fail "the card corner kept its $before_run px run at radius $radius: $after_run"
ok "the shell tokens follow the schema: $tokens px card radius and the corner run grew $before_run -> $after_run px"

read -r slider_x slider_y slider_w slider_h <<<"$(box window-gap-slider)"
click_at $((slider_x + slider_w / 5)) $((slider_y + slider_h / 2))
wait_appearance '.geometry.gap != 20'
gap=$(jq -r .geometry.gap "$appearance")
wait_render "^    gaps $gap$"
ok "the gaps slider writes $gap px to the schema and the rendered niri config follows"

open_tab style/glass
[[ $(state_json .page) == glass ]] || fail "the glass page did not open"
read -r slider_x slider_y slider_w slider_h <<<"$(box glass-opacity-slider)"
read -r card_x card_y card_w card_h <<<"$(box card-glass)"
frame glass-solid.png
solid=$(python3 "$pixels" distance "$shots/glass-solid.png" $((card_x + card_w - 30)) $((card_y + 10)) $((card_x + card_w - 30)) $((card_y - 8)))
click_at $((slider_x + slider_w / 20)) $((slider_y + slider_h / 2))
wait_appearance '.glass.opacity < 0.3'
opacity=$(jq -r .glass.opacity "$appearance")
wait_render "^background-opacity = ${opacity}0?$" "$ghostty"
frame glass-faint.png
faint=$(python3 "$pixels" distance "$shots/glass-faint.png" $((card_x + card_w - 30)) $((card_y + 10)) $((card_x + card_w - 30)) $((card_y - 8)))
(( faint + 4 <= solid )) || fail "the settings card kept its $solid contrast at opacity $opacity: $faint"
ok "the glass opacity slider fades the painted cards from $solid to $faint and reaches the rendered terminal config"

click_action_in_view 'Reset appearance'
wait_appearance '.geometry.corner_radius == 22 and .geometry.gap == 20 and .glass.opacity == 0.55'
wait_render 'geometry-corner-radius 22'
wait_tokens '.radiusCard == 18'
open_tab style/geometry
read -r card_x card_y card_w card_h <<<"$(box card-geometry)"
frame geometry-reset.png
reset_run=$(corner_run geometry-reset.png "$card_x" "$card_y" $((card_x + card_w / 2)) $((card_y + card_h - 12)))
(( reset_run <= before_run )) || fail "the reset card corner kept the bigger radius: $reset_run against $before_run"
ok "the reset button returns the schema, the rendered config, the tokens and the card corner to the defaults"

log=$(journalctl --user -u "chapman-sandbox-$CHAPMAN_SANDBOX_ID.service" --since "$since" --no-pager)
if grep -aE "ReferenceError|TypeError|Cannot read|Unable to assign|binding loop|Cannot assign to non-existent property" <<<"$log"; then
    fail "qml errors in the journal"
fi
ok "no qml errors or warnings from the appearance service and the style pane"

stop
trap - EXIT
if qs list --all 2>/dev/null | grep -q "chapman-sandbox-$CHAPMAN_SANDBOX_ID"; then
    fail "the sandbox shell outlived the test"
fi
echo
echo "$count appearance assertions green: schema defaults and migration, configured target precedence, atomic apply and rollback, reload notices, panel sliders and pixels"
echo 'ALL APPEARANCE CONTRACT ASSERTIONS GREEN'
