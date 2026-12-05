#!/usr/bin/env bash
set -euo pipefail

# Frames, configs and themes all live inside the sandbox root, so the live
# ~/.local/state/chapman-shell and ~/.local/state/theme are never read or written.
cd "$(dirname "$0")/.."
export CHAPMAN_SANDBOX_ID=${CHAPMAN_SANDBOX_ID:-style-r14}
root=${XDG_RUNTIME_DIR:?}/chapman-sandbox-$CHAPMAN_SANDBOX_ID
home=$root/home
config=$home/.local/state/chapman-shell/config
settings=$config/settings.json
island=$config/island.json
theme_state=$home/.local/state/theme
shots=shots/style-r14
pixels=tests/fixtures/style_pixels.py
mkdir -p "$shots"
sandbox() { bin/chapman-sandbox "$@"; }
ipc() { sandbox ipc "$@"; }
sway() { SWAYSOCK=$(echo "$root"/sway-ipc.*.sock) "$root/msg" "$@" >/dev/null 2>&1 || true; }
count=0
fail() { echo "FAIL: $*" >&2; exit 1; }
ok() { echo "ok: $*"; count=$((count + 1)); }
stop() {
    sandbox stop >/dev/null 2>&1 && return
    fusermount3 -uz "$root/doc"
    sandbox stop >/dev/null
}
trap stop EXIT
stop
sandbox start --tree --defaults

mkdir -p "$theme_state" "$home/.local/share/chapman-shell/themes/sand/wallpapers"
cp tests/fixtures/style-theme.json "$home/.local/share/chapman-shell/themes/sand/theme.json"
themed() { env HOME="$home" XDG_DATA_HOME= XDG_CONFIG_HOME= XDG_STATE_HOME= XDG_CACHE_HOME= bin/chapman-shell "$@"; }
themed theme glass >/dev/null || fail "the fixture theme list does not apply glass"
[[ $(jq -r .theme "$theme_state/current.json") == glass ]] || fail "glass is not the current theme"

restart_shell() {
    local pid attempt
    pid=$(XDG_RUNTIME_DIR="$root" qs list --all | awk -v config="$root/source/shell/shell.qml" '/Process ID:/ {pid=$NF} /Config path:/ && $NF==config {print pid}')
    [[ $pid =~ ^[0-9]+$ ]] || fail "the sandbox shell is not registered in qs list"
    kill -TERM "$pid"
    for attempt in {1..50}; do
        kill -0 "$pid" 2>/dev/null || break
        sleep 0.1
    done
    ! kill -0 "$pid" 2>/dev/null || fail "the shell ignored the termination"
    sway "exec qs -p '$root/source/shell'"
    for attempt in {1..60}; do
        if ipc style state >/dev/null 2>&1; then return 0; fi
        sleep 0.1
    done
    fail "the shell did not come back"
}
restart_shell
ok "the shell boots on the glass theme with the seeded sand theme next to it"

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
top() { box "$1" | cut -d' ' -f2; }
tall() { box "$1" | cut -d' ' -f4; }
click_box() {
    local x y w h
    read -r x y w h <<<"$(box "$1")"
    sandbox click $((x + w / 2)) $((y + h / 2))
    sleep 0.5
}
pix() {
    local mode=$1 frame=$2
    shift 2
    python3 "$pixels" "$mode" "$shots/$frame" "$@"
}
frame() {
    sleep 0.8
    sandbox shot "$shots/$1"
}
state() { ipc style state | jq -r "$1"; }
wait_config() {
    local file=$1 filter=$2 attempt
    for attempt in {1..40}; do
        if [[ -f $file ]] && jq -e "$filter" "$file" >/dev/null 2>&1; then
            sleep 0.5
            return 0
        fi
        sleep 0.1
    done
    fail "$file never matched $filter: $(cat "$file" 2>/dev/null)"
}
open_tab() {
    local attempt size
    ipc settings open "$1" >/dev/null
    for attempt in {1..25}; do
        sway '[title="^chapman-settings$"] floating disable'
        size=$(sandbox state | awk '/^Last pointer request:/ {exit} {print}' | jq -r 'first(.. | objects | select(.name == "chapman-settings")) | .rect.width')
        if [[ $size == 1920 ]]; then
            sleep 0.8
            return 0
        fi
        sleep 0.2
    done
    fail "the settings window kept the size $size"
}
rise() {   # the raised card fill against the page background right below the card
    pix differ "$5" $(( $1 + $3 - 24 )) $(( $2 + 12 )) $(( $1 + $3 / 2 )) $(( $2 + $4 + 7 ))
}

open_tab appearance
[[ $(state .section) == appearance ]] || fail "the appearance tab did not open"
read -r card_x card_y card_w card_h <<<"$(box card-Theme)"
read -r row_x row_y row_w row_h <<<"$(box page-themes)"
read -r alt_x alt_y alt_w alt_h <<<"$(box page-import)"
read -r sw_x sw_y sw_w sw_h <<<"$(box sidebar-appearance)"
read -r nx ny nw nh <<<"$(box sidebar-wifi)"
read -r bx by bw bh <<<"$(box history-next)"
read -r px py pw ph <<<"$(box history-back)"
accent=$(state .accent)
frame appearance.png
rise "$card_x" "$card_y" "$card_w" "$card_h" appearance.png
ok "a group card paints a fill slightly above the page background behind it"
pix fill appearance.png $((row_x + row_w / 2)) $((row_y + 3)) "$accent"
pix differ appearance.png $((row_x + row_w / 2)) $((row_y + 3)) $((alt_x + alt_w / 2)) $((alt_y + 3))
ok "the page segment fills the picked pane with the accent $accent and leaves the other on the track"
pix band appearance.png "$sw_x" "$sw_y" "$sw_w" "$sw_h" "$accent"
pix differ appearance.png $((sw_x + sw_w * 9 / 10)) $((sw_y + sw_h / 2)) $((nx + nw * 9 / 10)) $((ny + nh / 2))
ok "the sidebar marks the open pane with an accent pill and leaves the other rows on the rail"
pix differ appearance.png $((px + 2)) $((py + ph / 2)) $((px + pw * 2 + 40)) $((py + ph / 2))
ok "the back and forward arrows sit in a pill of their own above the header"

(( $(top sidebar-wifi) < $(top sidebar-sound) )) || fail "the network group is not above the hardware group"
(( $(top sidebar-sound) < $(top sidebar-appearance) )) || fail "the hardware group is not above the look group"
(( $(top sidebar-appearance) < $(top sidebar-tiling) )) || fail "the look group is not above the desktop group"
ok "the sidebar lists the panes in named groups: network, hardware, look, system, desktop"

(( bw == pw && bh == ph )) || fail "the history arrows differ in size: $bx $by $bw $bh / $px $py $pw $ph"
(( bx == px + pw )) || fail "the history arrows are not two halves of one pill: $px+$pw against $bx"
click_box history-next
[[ $(state .section) == style ]] || fail "the forward arrow did not step to the next pane"
click_box history-back
[[ $(state .section) == appearance ]] || fail "the back arrow did not return to the previous pane"
ok "the header pill steps a pane forward and back"

open_tab style
[[ $(state .section) == style ]] || fail "the style tab did not open"
[[ $(state .theme) == glass ]] || fail "the style tab does not see the active theme: $(state .theme)"
read -r glass_x glass_y glass_w glass_h <<<"$(box accent-glass)"
read -r sand_x sand_y sand_w sand_h <<<"$(box accent-sand)"
accent=$(state .accent)
frame style.png
pix fill style.png $((glass_x + glass_w / 2)) $((glass_y + 1)) "$accent"
pix differ style.png $((sand_x + sand_w / 2)) $((sand_y + 1)) $((glass_x + glass_w / 2)) $((glass_y + 1))
ok "the accent row rings the active theme swatch $accent and leaves the others bare"
click_box accent-sand
wait_config "$theme_state/current.json" '.theme == "sand"'
[[ $(state .theme) == sand ]] || fail "the swatch did not switch the theme: $(state .theme)"
sand=$(state .accent)
[[ $sand != "$accent" ]] || fail "the sand theme kept the glass accent $accent"
frame style-sand.png
pix fill style-sand.png $((sand_x + sand_w / 2)) $((sand_y + 1)) "$sand"
pix differ style-sand.png $((glass_x + glass_w / 2)) $((glass_y + 1)) $((sand_x + sand_w / 2)) $((sand_y + 1))
ok "picking the sand swatch persists the theme, moves the ring and repaints the accent $sand"

read -r mode_x mode_y mode_w mode_h <<<"$(box mode-dark)"
pix fill style-sand.png $((mode_x + mode_w / 2)) $((mode_y + 1)) "$sand"
click_box mode-auto
wait_config "$settings" '.style.mode == "auto"'
read -r auto_x auto_y auto_w auto_h <<<"$(box mode-auto)"
frame style-auto.png
pix fill style-auto.png $((auto_x + auto_w / 2)) $((auto_y + 1)) "$sand"
pix differ style-auto.png $((auto_x + auto_w / 2)) $((auto_y + 1)) $((mode_x + mode_w / 2)) $((mode_y + 1))
ok "the light, dark and auto tiles keep one selection ring on the picked pane and store the choice"

read -r card_x card_y card_w card_h <<<"$(box card-accent)"
rise "$card_x" "$card_y" "$card_w" "$card_h" style-auto.png
click_box surface-outline
wait_config "$settings" '.style.surface == "outline"'
read -r card_x card_y card_w card_h <<<"$(box card-accent)"
frame style-outline.png
pix fill style-outline.png $((card_x + card_w - 24)) $((card_y + 12)) "#000000"
ok "the widget surface tiles repaint the cards live: filled keeps the raised fill, outline drops it to the page"
click_box surface-filled
wait_config "$settings" '.style.surface == "filled"'

before=$(tall accent)
read -r slider_x slider_y slider_w slider_h <<<"$(box spacing-slider)"
sandbox click $((slider_x + slider_w * 3 / 4)) $((slider_y + slider_h / 2))
wait_config "$settings" '.style.spacing == 1.25'
[[ $(state .tokens.spacingMedium) == 15 ]] || fail "spacing did not reach the tokens: $(state .tokens)"
[[ $(state .tokens.rowHeight) == 56.25 ]] || fail "the row height did not follow the tokens: $(state .tokens)"
after=$(tall accent)
(( after > before + 8 )) || fail "the settings rows did not grow with the spacing: $before -> $after"
ok "the spacing slider writes the user config and every token row grew from $before to $after px"

read -r slider_x slider_y slider_w slider_h <<<"$(box radius-slider)"
sandbox click $((slider_x + slider_w * 4 / 5)) $((slider_y + slider_h / 2))
wait_config "$settings" '.style.radius > 1.2'
radius=$(state .tokens.radiusCard)
python3 -c "raise SystemExit(0 if $radius > 20 else 1)" || fail "radius did not reach the tokens: $radius"
ok "the radius slider reaches the card radius token at $radius px"

read -r slider_x slider_y slider_w slider_h <<<"$(box motion-slider)"
sandbox click $((slider_x + slider_w * 9 / 10)) $((slider_y + slider_h / 2))
wait_config "$island" '.motion.speed > 1.5'
duration=$(state .tokens.durationMove)
(( duration < 200 )) || fail "motion did not shorten the token durations: $duration"
ok "the motion slider lands in the island config and shortens the token durations to $duration ms"

read -r ox oy <<<"$(origin)"
read -r reset_x reset_y <<<"$(ipc presets buttonBox Reset | jq -r 'select(.ok) | "\(.x) \(.y)"')"
sandbox click $((ox + reset_x)) $((oy + reset_y))
wait_config "$island" '.motion.speed == null'
[[ $(state .tokens.rowHeight) == 45 ]] || fail "the reset kept the spaced tokens: $(state .tokens)"
[[ $(state .tokens.radiusCard) == 18 ]] || fail "the reset kept the radius tokens: $(state .tokens)"
[[ $(state .mode) == "" ]] || fail "the reset kept the pane mode: $(state .mode)"
[[ $(state .surface) == filled ]] || fail "the reset kept the surface: $(state .surface)"
ok "the bottom right reset button drops the style overrides and the tokens return to the shipped values"

open_tab island
[[ $(state .section) == island ]] || fail "the island tab did not open"
read -r card_x card_y card_w card_h <<<"$(box card-Rest)"
read -r left_x left_y left_w left_h <<<"$(box justify-left)"
read -r center_x center_y center_w center_h <<<"$(box justify-center)"
read -r right_x right_y right_w right_h <<<"$(box justify-right)"
read -r start_x start_y start_w start_h <<<"$(box justify-left-start)"
read -r spread_x spread_y spread_w spread_h <<<"$(box justify-left-between)"
frame island-justify.png
(( left_h <= 60 && center_h == left_h && right_h == left_h )) || fail "the justify rows are not compact and equal: $left_h $center_h $right_h"
(( center_y - left_y >= left_h && center_y - left_y <= left_h + 3 )) || fail "the left and center justify rows are not adjacent"
(( right_y - center_y >= center_h && right_y - center_y <= center_h + 3 )) || fail "the center and right justify rows are not adjacent"
(( left_y > card_y + 8 && right_y + right_h < card_y + card_h )) || fail "the justify rows sit outside the rest card"
ok "the three justify pickers are one compact row each inside the rest card, ${left_h}px tall"
pix brighter island-justify.png $((left_x + left_w - 20)) $((center_y - 3)) $((center_y + 2))
ok "the rest card keeps its hairline between the justify rows"

accent=$(state .accent)
pix fill island-justify.png $((start_x + start_w / 2)) $((start_y + 3)) "$accent"
pix differ island-justify.png $((start_x + start_w / 2)) $((start_y + 3)) $((spread_x + spread_w / 2)) $((spread_y + 3))
click_box justify-left-between
wait_config "$island" '.rest.left.justify == "between"'
frame island-spread.png
[[ $(state .accent) == "$accent" ]] || fail "the accent moved while picking a segment"
click_box justify-left-start
wait_config "$island" '.rest.left.justify == "start"'
ok "the justify segment fills the current option with the accent and writes rest.left.justify to the island config"

ipc presets buttonBox 'Hide background' | jq -e '.ok' >/dev/null || fail "the tile background actions left the island tab"
ok "the show and hide background tile actions stay reachable next to the compact justify rows"

stop
trap - EXIT
if qs list --all 2>/dev/null | grep -q "chapman-sandbox-$CHAPMAN_SANDBOX_ID"; then
    fail "the sandbox shell outlived the test"
fi
echo
echo "$count style contract assertions green"
echo 'ALL STYLE CONTRACT ASSERTIONS GREEN'
