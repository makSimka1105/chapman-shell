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
stop() { sandbox stop >/dev/null 2>&1 || true; }
trap stop EXIT
stop
sandbox start --tree --defaults
since=$(date '+%Y-%m-%d %H:%M:%S')

mkdir -p "$theme_state" "$home/.local/share/chapman-shell/themes/sand/wallpapers" "$home/.config/chapman-shell"
cp tests/fixtures/style-theme.json "$home/.local/share/chapman-shell/themes/sand/theme.json"
printf '{"niri.kdl": {"reload": "true"}, "ghostty": {"reload": "true"}}\n' > "$home/.config/chapman-shell/targets.json"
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
click_action() {
    local raw ox oy x y
    raw=$(ipc presets buttonBox "$1")
    [[ $(jq -r '.ok' <<<"$raw") == true ]] || fail "no action button $1: $raw"
    read -r ox oy <<<"$(origin)"
    x=$(jq -r .x <<<"$raw")
    y=$(jq -r .y <<<"$raw")
    sandbox click $((ox + x)) $((oy + y))
    sleep 0.6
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
rise() {   # the raised card fill against the page background right below the card
    pix differ "$5" $(( $1 + $3 - 24 )) $(( $2 + 12 )) $(( $1 + $3 / 2 )) $(( $2 + $4 + 7 ))
}

open_tab appearance
[[ $(state .section) == appearance ]] || fail "the appearance tab did not open"
read -r card_x card_y card_w card_h <<<"$(box card-Theme)"
read -r head_x head_y head_w head_h <<<"$(box card-title-Theme)"
read -r glyph_x glyph_y glyph_w glyph_h <<<"$(box header-glyph)"
read -r title_x title_y title_w title_h <<<"$(box header-title)"
read -r sub_x sub_y sub_w sub_h <<<"$(box header-subtitle)"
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
pix ink appearance.png "$head_x" "$head_y" "$head_w" "$head_h" 20
(( head_y > card_y + 3 && head_y - card_y < 30 )) || fail "the card header is not inside the card: $head_y against $card_y"
ok "the group title sits inside its card, above the first row"
pix ink appearance.png "$title_x" "$title_y" "$title_w" "$title_h" 40
pix ink appearance.png "$sub_x" "$sub_y" "$sub_w" "$sub_h" 20
(( title_y < sub_y )) || fail "the header subtitle is not under the title"
pix differ appearance.png $((glyph_x + 4)) $((glyph_y + 4)) $((glyph_x + 600)) $((glyph_y + 4))
ok "the header paints the pane glyph tile, the title and the dimmer subtitle in that order"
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
ok "the sidebar lists network, hardware and look above the desktop group"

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
read -r name_x name_y name_w name_h <<<"$(box accent-name)"
read -r tile_x tile_y tile_w tile_h <<<"$(box surface-filled)"
read -r caption_x caption_y caption_w caption_h <<<"$(box tile-caption-surface-filled)"
read -r label_x label_y label_w label_h <<<"$(box row-label-spacing)"
read -r slider_x slider_y slider_w slider_h <<<"$(box spacing-slider)"
accent=$(state .accent)
frame style.png
pix fill style.png $((glass_x + glass_w / 2)) $((glass_y + 1)) "$accent"
pix differ style.png $((sand_x + sand_w / 2)) $((sand_y + 1)) $((glass_x + glass_w / 2)) $((glass_y + 1))
pix ink style.png "$name_x" "$name_y" "$name_w" "$name_h" 20
(( name_x >= sand_x + sand_w )) || fail "the swatch name is not right of the swatches: $name_x against $((sand_x + sand_w))"
ok "the accent row rings the active swatch $accent and prints its name next to the row"
pix ink style.png "$caption_x" "$caption_y" "$caption_w" "$caption_h" 20
(( caption_y >= tile_y + tile_h )) || fail "the tile caption is not under its tile: $caption_y against $((tile_y + tile_h))"
ok "a preview tile keeps its caption under the tile"
(( label_x < slider_x && label_x + label_w <= slider_x + 1 )) || fail "the row label does not end left of the slider: $label_x+$label_w against $slider_x"
(( slider_x + slider_w / 2 > label_x + label_w / 2 )) || fail "the control is not on the right of the row"
ok "every row keeps its label on the left and its control on the right"
click_box accent-sand
wait_config "$theme_state/current.json" '.theme == "sand"'
[[ $(state .theme) == sand ]] || fail "the swatch did not switch the theme: $(state .theme)"
sand=$(state .accent)
[[ $sand != "$accent" ]] || fail "the sand theme kept the glass accent $accent"
frame style-sand.png
pix fill style-sand.png $((sand_x + sand_w / 2)) $((sand_y + 1)) "$sand"
pix differ style-sand.png $((glass_x + glass_w / 2)) $((glass_y + 1)) $((sand_x + sand_w / 2)) $((sand_y + 1))
ok "picking the sand swatch persists the theme, moves the ring and repaints the accent $sand"

read -r card_x card_y card_w card_h <<<"$(box card-accent)"
rise "$card_x" "$card_y" "$card_w" "$card_h" style-sand.png
click_box surface-outline
wait_config "$settings" '.style.surface == "outline"'
read -r card_x card_y card_w card_h <<<"$(box card-accent)"
frame style-outline.png
pix fill style-outline.png $((card_x + card_w - 24)) $((card_y + 12)) "#000000"
ok "the widget surface tiles repaint the cards live: filled keeps the raised fill, outline drops it to the page"
click_box surface-filled
wait_config "$settings" '.style.surface == "filled"'

before=$(tall spacing)
read -r slider_x slider_y slider_w slider_h <<<"$(box spacing-slider)"
sandbox click $((slider_x + slider_w * 3 / 4)) $((slider_y + slider_h / 2))
wait_config "$settings" '.style.spacing == 1.25'
[[ $(state .tokens.spacingMedium) == 15 ]] || fail "spacing did not reach the tokens: $(state .tokens)"
[[ $(state .tokens.rowHeight) == 56.25 ]] || fail "the row height did not follow the tokens: $(state .tokens)"
after=$(tall spacing)
(( after > before + 8 )) || fail "the settings rows did not grow with the spacing: $before -> $after"
ok "the spacing slider writes the user config and every token row grew from $before to $after px"
read -r revert_x revert_y revert_w revert_h <<<"$(box footer-revert)"
(( revert_x + revert_w > card_x + card_w - 40 )) || fail "the revert button is not flush right: $revert_x+$revert_w against $((card_x + card_w))"
click_action "Revert changes"
wait_config "$settings" '.style.spacing == null'
[[ $(state .tokens.rowHeight) == 45 ]] || fail "the revert kept the spaced tokens: $(state .tokens)"
ok "a changed style row raises the right aligned revert button and reverting restores the shipped spacing"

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

read -r card_x card_y card_w card_h <<<"$(box card-reset)"
read -r reset_x reset_y <<<"$(ipc presets buttonBox Reset | jq -r 'select(.ok) | "\(.x) \(.y)"')"
read -r ox oy <<<"$(origin)"
(( ox + reset_x > card_x + card_w / 2 )) || fail "the reset button is not in the right half of its card"
click_action Reset
wait_config "$island" '.motion.speed == null'
[[ $(state .tokens.rowHeight) == 45 ]] || fail "the reset kept the spaced tokens: $(state .tokens)"
[[ $(state .tokens.radiusCard) == 18 ]] || fail "the reset kept the radius tokens: $(state .tokens)"
[[ $(state .surface) == filled ]] || fail "the reset kept the surface: $(state .surface)"
ok "the bottom right reset button drops the style overrides and the tokens return to the shipped values"

open_tab battery
[[ $(state .section) == battery ]] || fail "the battery tab did not open"
read -r dot_x dot_y dot_w dot_h <<<"$(box batteryview-dot-icon)"
read -r idle_x idle_y idle_w idle_h <<<"$(box batteryview-dot-ring)"
read -r radio_x radio_y radio_w radio_h <<<"$(box batteryview-icon)"
read -r percent_x percent_y percent_w percent_h <<<"$(box batteryview-percent)"
accent=$(state .accent)
frame battery.png
pix fill battery.png $((dot_x + dot_w / 2)) $((dot_y + dot_h / 2)) "$accent"
pix differ battery.png $((dot_x + dot_w / 2)) $((dot_y + dot_h / 2)) $((idle_x + idle_w / 2)) $((idle_y + idle_h / 2))
(( percent_y - radio_y >= radio_h )) || fail "the radio rows are not one per line: $radio_y, $percent_y"
ok "the four battery view choices are radio rows with the accent dot on the active one"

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

click_action_in_view 'Hide background'
wait_config "$island" '.home.items[0].bg == false'
ok "the hide background tile action stays reachable next to the compact justify rows"

log=$(journalctl --user -u "chapman-sandbox-$CHAPMAN_SANDBOX_ID.service" --since "$since" --no-pager)
if grep -aE "ReferenceError|TypeError|Cannot read|Unable to assign|binding loop|Cannot assign to non-existent property" <<<"$log"; then
    fail "qml errors in the journal"
fi
ok "no qml errors or warnings from the settings files"

stop
trap - EXIT
if qs list --all 2>/dev/null | grep -q "chapman-sandbox-$CHAPMAN_SANDBOX_ID"; then
    fail "the sandbox shell outlived the test"
fi
echo
echo "$count style contract assertions green"
echo 'ALL STYLE CONTRACT ASSERTIONS GREEN'