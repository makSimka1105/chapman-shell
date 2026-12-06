#!/usr/bin/env bash
set -euo pipefail

# Every appearance write lives inside the sandbox home: the schema, the rendered
# theme targets and the reload log never touch ~/.local/state of the session.
cd "$(dirname "$0")/.."
export CHAPMAN_SANDBOX_ID=${CHAPMAN_SANDBOX_ID:-settings-style-r31}
root=${XDG_RUNTIME_DIR:?}/chapman-sandbox-$CHAPMAN_SANDBOX_ID
home=$root/home
state=$home/.local/state/chapman-shell
theme_state=$home/.local/state/theme
appearance=$state/appearance.json
niri=$theme_state/niri.kdl
ghostty=$theme_state/ghostty
reload_log=$home/reload.log
targets=$home/.config/chapman-shell/targets.json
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
stop
sandbox start --tree --defaults
since=$(date '+%Y-%m-%d %H:%M:%S')
state_json() { ipc style state | jq -r "$1"; }
wait_appearance() {
    local filter=$1 attempt
    for attempt in {1..60}; do
        if jq -e "$filter" "$appearance" >/dev/null 2>&1; then
            sleep 0.5
            return 0
        fi
        sleep 0.1
    done
    fail "appearance.json never matched $filter: $(cat "$appearance" 2>/dev/null)"
}
wait_render() {
    local pattern=$1 attempt
    for attempt in {1..60}; do
        if grep -qE "$pattern" "$niri" 2>/dev/null; then
            return 0
        fi
        sleep 0.1
    done
    fail "the rendered niri.kdl never matched $pattern: $(grep -E 'corner-radius|gaps' "$niri" 2>/dev/null)"
}
wait_reload() {
    local least=$1 attempt lines
    for attempt in {1..60}; do
        lines=$(wc -l < "$reload_log" 2>/dev/null || echo 0)
        if (( lines >= least )); then
            return 0
        fi
        sleep 0.1
    done
    fail "the target reloads stopped at $(wc -l < "$reload_log" 2>/dev/null || echo 0) of $least"
}
reloads() { wc -l < "$reload_log" 2>/dev/null || echo 0; }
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
    sleep 0.8
    sandbox shot "$shots/$1"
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
            sleep 0.8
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
            sandbox click $((ox + $(jq -r .x <<<"$raw"))) $((oy + y))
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

mkdir -p "$theme_state" "$home/.local/share/chapman-shell/themes/soft/wallpapers"
jq '.name = "Soft" | .glass.opacity = 0.55' themes/glass/theme.json > "$home/.local/share/chapman-shell/themes/soft/theme.json"
mkdir -p "$(dirname "$targets")"
cat > "$targets" <<JSON
{
  "niri.kdl": { "path": "$niri", "reload": "printf 'niri\\n' >> '$reload_log'" },
  "ghostty": { "path": "$ghostty", "reload": "printf 'ghostty\\n' >> '$reload_log'" }
}
JSON

[[ ! -e $appearance ]] || fail "the fresh sandbox already carries an appearance schema"
themed theme soft >/dev/null
jq -e '.schema_version == 1 and .geometry.corner_radius == 16 and .geometry.gap == 20
    and .geometry.struts.top == 3 and .geometry.struts.left == 0 and .geometry.struts.right == 0
    and .geometry.struts.bottom == 0 and .geometry.border_width == 0 and .geometry.focus_ring_width == 1
    and .glass.blur == true and .glass.blur_radius == 20' "$appearance" >/dev/null \
    || fail "the fresh schema is not the shipped geometry: $(cat "$appearance")"
jq -e '.glass.opacity == 0.55' "$appearance" >/dev/null || fail "the schema did not take the glass opacity of the theme: $(cat "$appearance")"
ok "a theme apply writes the schema with the shipped geometry and the theme glass opacity"

mv "$appearance" "$home/appearance.previous"
themed appearance >/dev/null
jq -e '.schema_version == 1 and .glass.opacity == 0.55 and .geometry.gap == 20' "$appearance" >/dev/null \
    || fail "an absent schema did not come back as the theme defaults: $(cat "$appearance")"
ok "an absent schema is rebuilt from the defaults without a manual step"

cat > "$appearance" <<'JSON'
{"schema_version": 0, "geometry": {"corner_radius": 24, "gap": "34"}, "glass": {"opacity": 0.5}}
JSON
themed appearance >/dev/null
jq -e '.schema_version == 1 and .geometry.corner_radius == 24 and .geometry.gap == 34
    and .geometry.struts.top == 3 and .geometry.border_width == 0
    and .glass.opacity == 0.5 and .glass.blur == true and .glass.blur_radius == 20' "$appearance" >/dev/null \
    || fail "the old schema was not migrated: $(cat "$appearance")"
themed reapply >/dev/null
wait_render 'geometry-corner-radius 24'
grep -qE '^    gaps 34$' "$niri" || fail "the migrated gap did not reach the rendered niri config"
grep -qE '^background-opacity = 0.50$' "$ghostty" || fail "the migrated opacity did not reach the rendered ghostty config"
ok "a schema from an older version is migrated and every target renders the migrated values"

themed appearance reset >/dev/null
jq -e '.schema_version == 1 and .geometry.corner_radius == 16 and .geometry.gap == 20 and .glass.opacity == 0.55' "$appearance" >/dev/null \
    || fail "reset did not restore the shipped schema: $(cat "$appearance")"
wait_render 'geometry-corner-radius 16'
grep -qE '^    gaps 20$' "$niri" || fail "reset did not render the shipped gaps"
ok "reset returns the schema to the shipped geometry and renders it again"

before_schema=$(sha256sum "$appearance" | cut -d' ' -f1)
before_niri=$(sha256sum "$niri" | cut -d' ' -f1)
before_reloads=$(reloads)
jq --arg template "$PWD/tests/fixtures/style-broken.kdl" '."niri.kdl".template = $template' "$targets" > "$home/targets.broken"
mv "$home/targets.broken" "$targets"
if themed appearance set geometry.gap 42 2>"$home/rollback.err"; then
    fail "a broken template did not fail the apply"
fi
grep -q "rolled back" "$home/rollback.err" || fail "the apply failed without a rollback notice: $(cat "$home/rollback.err")"
[[ $(sha256sum "$appearance" | cut -d' ' -f1) == "$before_schema" ]] || fail "the failed apply kept the new schema: $(cat "$appearance")"
[[ $(sha256sum "$niri" | cut -d' ' -f1) == "$before_niri" ]] || fail "the failed apply left the rendered niri config on the new schema"
(( $(reloads) == before_reloads )) || fail "the failed apply reloaded the targets anyway"
before_theme=$(jq -r .theme "$theme_state/current.json")
if themed theme glass 2>"$home/theme.err"; then
    fail "a theme apply went through the broken template"
fi
grep -q "nothing was written" "$home/theme.err" || fail "the theme apply failed without a notice: $(cat "$home/theme.err")"
[[ $(jq -r .theme "$theme_state/current.json") == "$before_theme" ]] || fail "the failed theme apply switched the current theme"
[[ $(sha256sum "$appearance" | cut -d' ' -f1) == "$before_schema" ]] || fail "the failed theme apply rewrote the schema"
[[ $(sha256sum "$niri" | cut -d' ' -f1) == "$before_niri" ]] || fail "the failed theme apply rewrote the rendered niri config"
ok "a template that does not render rolls the schema back, keeps the live config, skips the reload and stops a theme apply before any write"

cat > "$targets" <<JSON
{
  "niri.kdl": { "path": "$niri", "reload": "printf 'niri\\n' >> '$reload_log'" },
  "ghostty": { "path": "$ghostty", "reload": "printf 'ghostty\\n' >> '$reload_log'" }
}
JSON

open_tab style/geometry
[[ $(state_json .section) == style && $(state_json .page) == geometry ]] || fail "the geometry page did not open"
read -r card_x card_y card_w card_h <<<"$(box card-geometry)"
read -r last_x last_y last_w last_h <<<"$(box focus-ring-width-slider)"
(( last_y > card_y + 20 && last_y + last_h <= card_y + card_h )) || fail "the focus ring row sits outside the geometry card: $last_y against $card_y..$((card_y + card_h))"
frame geometry-before.png
before_run=$(corner_run geometry-before.png "$card_x" "$card_y" $((card_x + card_w / 2)) $((card_y + card_h - 12)))
(( before_run >= 2 && before_run <= 12 )) || fail "the card corner does not measure like a ${before_run}px rounded card"
ok "the geometry page keeps every geometry row inside one card and the card corner measures $before_run px"

read -r slider_x slider_y slider_w slider_h <<<"$(box corner-radius-slider)"
before_reloads=$(reloads)
sandbox click $((slider_x + slider_w * 19 / 20)) $((slider_y + slider_h / 2))
wait_appearance '.geometry.corner_radius > 24'
radius=$(jq -r .geometry.corner_radius "$appearance")
wait_render "geometry-corner-radius $radius"
wait_reload $((before_reloads + 2))
grep -q '^niri$' "$reload_log" || fail "the niri reload command never ran: $(cat "$reload_log")"
grep -q '^ghostty$' "$reload_log" || fail "the ghostty reload command never ran: $(cat "$reload_log")"
ok "the corner radius slider writes $radius px to the schema, renders it into niri.kdl and reloads both targets"

tokens=$(state_json .tokens.radiusCard)
python3 -c "raise SystemExit(0 if $tokens > 20 else 1)" || fail "the shell tokens kept the card radius at $tokens"
frame geometry-after.png
after_run=$(corner_run geometry-after.png "$card_x" "$card_y" $((card_x + card_w / 2)) $((card_y + card_h - 12)))
(( after_run >= before_run + 3 )) || fail "the card corner kept its $before_run px run at radius $radius: $after_run"
ok "the shell tokens follow the schema: $tokens px card radius and the corner run grew $before_run -> $after_run px"

read -r slider_x slider_y slider_w slider_h <<<"$(box window-gap-slider)"
sandbox click $((slider_x + slider_w / 5)) $((slider_y + slider_h / 2))
wait_appearance '.geometry.gap != 20'
gap=$(jq -r .geometry.gap "$appearance")
wait_render "^    gaps $gap$"
ok "the gaps slider writes $gap px to the schema and the rendered niri config follows"

themed appearance | jq -e '.glass.blur == true' >/dev/null || fail "the schema lost the blur flag"
open_tab style/glass
[[ $(state_json .page) == glass ]] || fail "the glass page did not open"

read -r slider_x slider_y slider_w slider_h <<<"$(box glass-opacity-slider)"
read -r card_x card_y card_w card_h <<<"$(box card-glass)"
frame glass-solid.png
solid=$(python3 "$pixels" distance "$shots/glass-solid.png" $((card_x + card_w - 30)) $((card_y + 10)) $((card_x + card_w - 30)) $((card_y - 8)))
sandbox click $((slider_x + slider_w / 20)) $((slider_y + slider_h / 2))
wait_appearance '.glass.opacity < 0.3'
opacity=$(jq -r .glass.opacity "$appearance")
for attempt in {1..60}; do
    grep -qE "^background-opacity = ${opacity}0?$" "$ghostty" && break
    sleep 0.1
done
grep -qE "^background-opacity = ${opacity}0?$" "$ghostty" || fail "the glass opacity $opacity never reached ghostty: $(grep background-opacity "$ghostty")"
frame glass-faint.png
faint=$(python3 "$pixels" distance "$shots/glass-faint.png" $((card_x + card_w - 30)) $((card_y + 10)) $((card_x + card_w - 30)) $((card_y - 8)))
(( faint + 4 <= solid )) || fail "the settings card kept its $solid contrast at opacity $opacity: $faint"
ok "the glass opacity slider fades the painted cards from $solid to $faint and reaches the rendered terminal config"

click_action_in_view 'Reset appearance'
wait_appearance '.geometry.corner_radius == 16 and .geometry.gap == 20 and .glass.opacity == 0.55'
wait_render 'geometry-corner-radius 16'
[[ $(state_json .tokens.radiusCard) == 18 ]] || fail "the reset kept the schema radius in the tokens: $(state_json .tokens.radiusCard)"
open_tab style/geometry
read -r card_x card_y card_w card_h <<<"$(box card-geometry)"
frame geometry-reset.png
reset_run=$(corner_run geometry-reset.png "$card_x" "$card_y" $((card_x + card_w / 2)) $((card_y + card_h - 12)))
(( reset_run <= before_run )) || fail "the reset card corner kept the bigger radius: $reset_run against $before_run"
ok "the reset button returns the schema, the rendered config and the card corner to the defaults"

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
echo "$count appearance contract assertions green"
echo 'ALL APPEARANCE CONTRACT ASSERTIONS GREEN'
