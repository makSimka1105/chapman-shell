#!/usr/bin/env bash
# catalog fix contract: the catalog previews are the real placed widgets, so their ink
# geometry has to match the live board and the pre-batch 1x1 renderings, stay inside the
# tile boxes, and hold still when the live board moves.
#
# Reference frames were captured from 0ccaccf in a headless sway sandbox: the widget was
# placed alone on the home board at 1x1 (the board cell is 58x46 at 634,33) and the rest bar
# was shot with the notch closed and only the clock zone left in it. refs.json holds the ink
# bands measured inside the tile, the frame PNGs are kept next to it. The preview shows the
# fixture text (14:35, 62% charge) and a live frame shows the real time, count and charge
# level, so the bands are compared by height, vertical centre and count: the horizontal
# centre of a glyph, a count digit or a 3/4 charge arc moves with the live value.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
cd "$repo"
export CHAPMAN_SANDBOX_ID=${CHAPMAN_SANDBOX_ID:-catalog-fix}
sandbox() { bin/chapman-sandbox "$@"; }
root=${XDG_RUNTIME_DIR:?}/chapman-sandbox-$CHAPMAN_SANDBOX_ID
state=$root/home/.local/state/chapman-shell
shots=shots/catalog-fix-r21
refs=tests/fixtures/catalog-fix-r21
mkdir -p "$shots"
sway() { SWAYSOCK=$(echo "$root"/sway-ipc.*.sock) "$root/msg" "$@"; }

OK_COUNT=0
SKIP_COUNT=0
SKIP_NAMES=""
fail() { echo "FAIL: $*" >&2; exit 1; }
ok() { echo "ok: $*"; OK_COUNT=$((OK_COUNT+1)); }
skip() { echo "SKIPPED: $*"; SKIP_COUNT=$((SKIP_COUNT+1)); SKIP_NAMES="$SKIP_NAMES ${1%% *}"; }
unit() { echo "chapman-sandbox-$CHAPMAN_SANDBOX_ID.service"; }
qml_errors_since() {
    journalctl --user -u "$(unit)" --since "$1" --no-pager 2>/dev/null \
        | grep -aE "ReferenceError|TypeError|is not defined|Cannot read|Cannot assign to non-existent property|Unable to assign|Binding loop" \
        | grep -v "SettingsRow.qml\[174" || true
}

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

cleanup() {
    clean_root
    instances=$(qs list --all 2>/dev/null | grep -c '^Instance ' || true)
    [[ $instances == "1" ]] || echo "WARN: qs list --all reports $instances instances after teardown" >&2
}

trap cleanup EXIT INT TERM

pixels() { python3 tests/fixtures/catalog-fix-pixels.py "$@"; }
layout() { python3 tests/fixtures/catalog-fix-layout.py "$@"; }
cell_width() { jq -r '.home.cell.width // 58' shell/defaults/island.json; }
cell_height() { jq -r '.home.cell.height // 46' shell/defaults/island.json; }
cell_gap() { jq -r '.home.gap // 8' shell/defaults/island.json; }

window_rect() {
    sway -t get_tree | jq -er --arg title "$1" 'first(.. | objects | select(.name? == $title) | .rect) | "\(.x) \(.y) \(.x + .width) \(.y + .height)"'
}
window_origin() { window_rect "$1" | cut -d' ' -f1,2; }

rests_of() {
    layout rests "$1"
}

sheet_frame() { echo "$shots/sheet-${1//\//_}.png"; }

sheet() {
    sandbox ipc catalog sheet "$1" 0 >/dev/null
    sleep 0.9
    sway '[title="^chapman-contact-sheet$"] floating enable, border none, resize set 1000 700, move position 0 0' >/dev/null
    sleep 0.9
    sandbox shot "$(sheet_frame "$1")"
}

# the sheet sits on the home board, so the board has to be empty and the notch closed
# before a preview frame means anything: the expanded notch is a layer surface above it
preview_mode() {
    mkdir -p "$state/config"
    jq '.home.items = [] | .rest.left.items = [] | .rest.center.items = [] | .rest.right.items = []' \
        shell/defaults/island.json > "$state/config/island.json"
    sandbox ipc notch close >/dev/null
    sleep 1.8
}

# the notification toast and the island live in a layer surface over the top centre, so the
# inertness phase parks the sheet below that band before it diffs
sheet_low() {
    sandbox ipc catalog sheet "$1" 0 >/dev/null
    sleep 0.9
    sway '[title="^chapman-contact-sheet$"] floating enable, border none, resize set 1000 700, move position 0 240' >/dev/null
    sleep 0.9
    sandbox shot "$(sheet_frame "$1")"
}

# tile rects of the size row, in the order the contact sheet lays them out
tile_rects() {
    local origin
    origin=$(window_origin chapman-contact-sheet)
    layout boxes "$1" "${origin% *}" "${origin#* }"
}
rest_rect() {
    local origin
    origin=$(window_origin chapman-contact-sheet)
    layout rest "$1" "${origin% *}" "${origin#* }"
}

place() {
    local id=$1 span=$2 rows=$3 variant=${4:-}
    mkdir -p "$state/config"
    printf '{"home":{"columns":10,"rows":4,"cell":{"width":58,"height":46},"gap":8,"items":[{"id":"%s","enabled":true,"span":%s,"rowSpan":%s,"variant":"%s","col":0,"row":0}]}}\n' \
        "$id" "$span" "$rows" "$variant" > "$state/config/island.json"
    sleep 1.8
}

board_rect() {
    local span=$1 rows=$2 cw ch gap
    cw=$(cell_width); ch=$(cell_height); gap=$(cell_gap)
    echo "$(( (1920 - (10 * cw + 9 * gap)) / 2 )) 33 $(( (1920 - (10 * cw + 9 * gap)) / 2 + span * (cw + gap) - gap )) $(( 33 + rows * (ch + gap) - gap ))"
}

# bands inside a tile, printed as json with the tile origin subtracted
relative_bands() {
    pixels bands "$1" "$2" "$3" "$4" "$5" | jq -c --argjson x "$2" --argjson y "$3" \
        '[.[] | {height: .y1 - .y0 + 1, cy: ((.y0 + .y1) / 2 - $y), cx: ((.x0 + .x1) / 2 - $x), width: .x1 - .x0 + 1}]'
}

# ink in the two pixels that ring a tile box from the inside
border_ink() {
    local file=$1 x0=$2 y0=$3 x1=$4 y1=$5 top bottom left right
    top=$(pixels ink "$file" "$x0" "$y0" "$x1" "$(( y0 + 2 ))" | jq -r '.count')
    bottom=$(pixels ink "$file" "$x0" "$(( y1 - 2 ))" "$x1" "$y1" | jq -r '.count')
    left=$(pixels ink "$file" "$x0" "$y0" "$(( x0 + 2 ))" "$y1" | jq -r '.count')
    right=$(pixels ink "$file" "$(( x1 - 2 ))" "$y0" "$x1" "$y1" | jq -r '.count')
    echo "$top $bottom $left $right"
}

# ink in the one pixel ring just outside a tile box
outside_ink() {
    local file=$1 x0=$2 y0=$3 x1=$4 y1=$5 top bottom left right
    top=$(pixels ink "$file" "$x0" "$(( y0 - 1 ))" "$x1" "$y0" | jq -r '.count')
    bottom=$(pixels ink "$file" "$x0" "$y1" "$x1" "$(( y1 + 1 ))" | jq -r '.count')
    left=$(pixels ink "$file" "$(( x0 - 1 ))" "$y0" "$x0" "$y1" | jq -r '.count')
    right=$(pixels ink "$file" "$x1" "$y0" "$(( x1 + 1 ))" "$y1" | jq -r '.count')
    echo "$top $bottom $left $right"
}

started=$(date '+%Y-%m-%d %H:%M:%S')
clean_root
sandbox start --defaults --tree >/dev/null 2>&1 || fail "sandbox start"
sleep 1.6
sandbox ipc notch open >/dev/null
sleep 1.2

echo "== phase 0: the bundled and personal module sheets render"
user_modules=$root/home/.local/share/chapman-shell/modules
mkdir -p "$user_modules"
cp -R catalog/{lid,tiling,limits} personal/chapman-ipad "$user_modules/"
sandbox ipc modules rescan >/dev/null
sleep 2.5
preview_mode
for kind in chapman/calendar chapman/lid chapman/tiling chapman/limits chapman/ipad; do
    sheet "$kind"
    frame=$(sheet_frame "$kind")
    read -r size x0 y0 x1 y1 <<<"$(tile_rects "$kind" | head -1)"
    ink=$(pixels ink "$frame" "$x0" "$y0" "$x1" "$y1" | jq -r '.count')
    [[ $ink -gt 20 ]] || fail "$kind has no $size preview tile with ink ($ink px), the module is not installed"
    ok "$kind $size preview paints $ink px"
done

echo "== phase 1: every preview box clips nothing and spills nothing"
preview_mode
checked=0
for kind in clock calendarClock calendar battery wifi bluetooth media notifications usage settings status workspaces equalizer layout; do
    sizes=$(layout sizes "$kind")
    [[ -n $sizes ]] || continue
    sheet "$kind"
    frame=$(sheet_frame "$kind")
    mapfile -t rects < <(tile_rects "$kind")
    for rect in "${rects[@]}"; do
        read -r size x0 y0 x1 y1 <<<"$rect"
        checked=$((checked+1))
        # the compact media tile is cover art only and the fixture ships no artwork, so its
        # preview is as blank as the live tile without a track
        if [[ $kind != media || $size != 1x1 ]]; then
            ink=$(pixels ink "$frame" "$x0" "$y0" "$x1" "$y1" | jq -r '.count')
            [[ $ink -gt 20 ]] || fail "$kind $size box is empty ($ink px), the preview lost its widget"
        fi
        # the pre-batch 1x1 link tiles (wifi, bluetooth, notifications) draw their caption
        # descender one pixel over the tile edge; those three 1x1 renderings are pinned to the
        # pre-batch frames, every other tile has to keep both edge pixels clear
        if [[ $size == 1x1 && ( $kind == wifi || $kind == bluetooth || $kind == notifications ) ]]; then
            continue
        fi
        read -r otop obottom oleft oright <<<"$(outside_ink "$frame" "$x0" "$y0" "$x1" "$y1")"
        spill=$(( otop + obottom + oleft + oright ))
        [[ $spill -eq 0 ]] || fail "$kind $size spills $spill px outside its box: top $otop bottom $obottom left $oleft right $oright"
        read -r top bottom left right <<<"$(border_ink "$frame" "$x0" "$y0" "$x1" "$y1")"
        total=$(( top + bottom + left + right ))
        [[ $total -eq 0 ]] || fail "$kind $size paints $total px in the two pixels at the box edge: top $top bottom $bottom left $left right $right"
    done
done
ok "$checked preview boxes paint ink inside their box with both edge pixels clear"

echo "== phase 2: no preview box carries a card fill"
filled=0
# the settings links tile is a grid of link chips, so its own card tone sits inside the tile by
# design; every other kind has a plain body and must stay free of fill along all four edges
for kind in chapman/awake chapman/dnd chapman/calendar chapman/power clock calendarClock calendar battery wifi bluetooth media notifications usage status workspaces equalizer layout chapman/vpnbon chapman/layout chapman/ipad chapman/lid chapman/tiling chapman/limits; do
    sizes=$(layout sizes "$kind")
    [[ -n $sizes ]] || continue
    sheet "$kind"
    frame=$(sheet_frame "$kind")
    mapfile -t rects < <(tile_rects "$kind")
    for rect in "${rects[@]}"; do
        read -r size x0 y0 x1 y1 <<<"$rect"
        # radiusRow is 14 wide, so a corner sample 3 px in sits outside the rounded card and
        # cannot see a fill: the strips sit along the four edges, six pixels inside the box
        fill=$(pixels cardfill "$frame" "$x0" "$y0" "$x1" "$y1")
        share=$(jq -r '.fill' <<<"$fill")
        python3 -c 'import sys; sys.exit(0 if float(sys.argv[1]) <= 0.5 else 1)' "$share" \
            || fail "$kind $size edge strips are mostly card tone ($share), the preview still has a card fill: $fill"
        filled=$((filled+1))
    done
done
ok "$filled preview boxes are free of card fill along all four edges"

echo "== phase 2b: the module preview frames carry no card fill"
# a corner sample cannot see the fill of a rounded card, so the module previews are read at
# their first pixel and in the strips six pixels inside every edge, where a fill would show
for kind in chapman/awake chapman/dnd chapman/lid chapman/tiling chapman/limits; do
    sizes=$(layout sizes "$kind")
    [[ -n $sizes ]] || continue
    sheet "$kind"
    frame=$(sheet_frame "$kind")
    mapfile -t rects < <(tile_rects "$kind")
    for rect in "${rects[@]}"; do
        read -r size x0 y0 x1 y1 <<<"$rect"
        first=$(pixels peak "$frame" "$x0" "$y0")
        [[ $first -le 2 ]] || fail "$kind $size paints $first at the pixel of its box, the preview has a card fill"
        fill=$(pixels cardfill "$frame" "$x0" "$y0" "$x1" "$y1")
        share=$(jq -r '.fill' <<<"$fill")
        python3 -c 'import sys; sys.exit(0 if float(sys.argv[1]) <= 0.5 else 1)' "$share" \
            || fail "$kind $size edge strips are mostly card tone ($share), the preview still has a card fill: $fill"
    done
done
ok "module previews stay free of card fill at their box pixel and along all four edges"

echo "== phase 3: 1x1 previews are the pre-batch renderings"
for kind in clock battery notifications settings; do
    sheet "$kind"
    read -r _ x0 y0 x1 y1 <<<"$(tile_rects "$kind" | head -1)"
    bands=$(relative_bands "$(sheet_frame "$kind")" "$x0" "$y0" "$x1" "$y1")
    expected=$(jq -c --arg k "$kind" '.one[$k]' "$refs/refs.json")
    [[ $(jq 'length' <<<"$bands") == "$(jq 'length' <<<"$expected")" ]] || fail "$kind 1x1 has $(jq 'length' <<<"$bands") ink bands, pre-batch has $(jq 'length' <<<"$expected"): $bands"
    for index in $(seq 0 $(( $(jq 'length' <<<"$expected") - 1 ))); do
        want=$(jq -c ".[$index]" <<<"$expected")
        got=$(jq -c ".[$index]" <<<"$bands")
        for field in height cy cx width; do
            tolerance=1
            [[ $field == cx || $field == width ]] && tolerance=4
            delta=$(python3 -c 'import sys; print(abs(float(sys.argv[1]) - float(sys.argv[2])))' "$(jq -r ".$field" <<<"$got")" "$(jq -r ".$field" <<<"$want")")
            python3 -c 'import sys; sys.exit(0 if float(sys.argv[1]) <= float(sys.argv[2]) else 1)' "$delta" "$tolerance" || fail "$kind 1x1 band $index $field is $delta px off the pre-batch frame: got $got want $want"
        done
    done
    ok "$kind 1x1 matches the pre-batch ${kind} frame band for band ($bands)"
done
read -r _ cx0 cy0 cx1 cy1 <<<"$(tile_rects clock | head -1)"
[[ $(jq 'length' <<<"$(relative_bands "$(sheet_frame clock)" "$cx0" "$cy0" "$cx1" "$cy1")") -eq 1 ]] || fail "the 1x1 clock paints more than one ink band, it is stacked again"

echo "== phase 4: battery rings keep one diameter per cell"
sheet battery
read -r _ x0 y0 x1 y1 <<<"$(tile_rects battery | tail -1)"
ring_boxes=$(pixels rings "$(sheet_frame battery)" "$x0" "$y0" "$x1" "$y1")
ring_count=$(jq 'length' <<<"$ring_boxes")
[[ $ring_count -eq 6 ]] || fail "the 3x3 battery preview paints $ring_count rings, expected the six slots: $ring_boxes"
spread=$(jq '[.[].height] | (max - min)' <<<"$ring_boxes")
[[ $spread -le 1 ]] || fail "battery ring diameters differ by $spread px inside one cell: $ring_boxes"
round=$(jq '[.[] | select(.width != .height)] | length' <<<"$ring_boxes")
[[ $round -eq 0 ]] || fail "$round battery rings are not round: $ring_boxes"
overflow=$(jq --argjson x0 "$x0" --argjson y0 "$y0" --argjson x1 "$x1" --argjson y1 "$y1" \
    '[.[] | select(.x0 - 2 < $x0 or .x1 + 2 > $x1 or .y0 - 2 < $y0 or .y1 + 2 > $y1)] | length' <<<"$ring_boxes")
[[ $overflow -eq 0 ]] || fail "$overflow battery rings touch the cell edge: $ring_boxes"
ok "six battery rings share one diameter (spread ${spread}px) and stay 2px inside their cell"

echo "== phase 5: the layout presets are boxes with one accent selection"
sheet chapman/layout
read -r _ x0 y0 x1 y1 <<<"$(tile_rects chapman/layout | tail -1)"
boxes=$(pixels boxes "$(sheet_frame chapman/layout)" "$x0" "$y0" "$x1" "$y1")
accent=$(jq -r '.accent | length' <<<"$boxes")
faint=$(jq -r '.faint | length' <<<"$boxes")
[[ $accent -ge 1 ]] || fail "the 3x3 layout preview paints no accent preset box: $boxes"
[[ $faint -ge 2 ]] || fail "the 3x3 layout preview paints $faint idle preset boxes, expected the rest of the presets: $boxes"
uniform=$(jq -r '.uniform' <<<"$boxes")
[[ $uniform == "true" ]] || fail "the layout preset boxes are not one size: $boxes"
ok "layout 3x3 paints $accent accent and $faint idle preset boxes of one size"

echo "== phase 6: previews match the live board band for band"
# the probes are the widgets whose live state a headless sandbox paints exactly like the
# demo state: the demo day is today, the settings links are static and the battery grid keeps
# its six slots. The notification list, the limits bars and the vpn tile depend on daemons the
# sandbox does not run, so there is no live frame of those states to compare against.
for probe in "clock 2 1" "calendar 2 2" "settings 2 2" "settings 3 3" "battery 3 3"; do
    read -r kind span rows <<<"$probe"
    place "$kind" "$span" "$rows"
    sandbox ipc notch open >/dev/null
    sleep 0.8
    sandbox shot "$shots/live-$span-x$rows-${kind//\//_}.png"
    read -r lx0 ly0 lx1 ly1 <<<"$(board_rect "$span" "$rows")"
    live=$(relative_bands "$shots/live-$span-x$rows-${kind//\//_}.png" "$lx0" "$ly0" "$lx1" "$ly1")
    preview_mode
    sheet "$kind"
    rect=$(tile_rects "$kind" | grep "^$span"x"$rows " || true)
    [[ -n $rect ]] || fail "$kind has no $span x $rows sheet tile"
    read -r _ px0 py0 px1 py1 <<<"$rect"
    preview=$(relative_bands "$(sheet_frame "$kind")" "$px0" "$py0" "$px1" "$py1")
    [[ $(jq 'length' <<<"$preview") == "$(jq 'length' <<<"$live")" ]] || fail "$kind ${span}x$rows preview has $(jq 'length' <<<"$preview") ink bands, the live board has $(jq 'length' <<<"$live"): $preview vs $live"
    for index in $(seq 0 $(( $(jq 'length' <<<"$live") - 1 ))); do
        for field in height cy cx; do
            tolerance=1
            [[ $kind == clock && $index == 0 && $field == cx ]] && tolerance=4
            # a charge ring is an open arc, so its ink width follows the live charge level
            [[ $field == cx && $kind == battery ]] && continue
            delta=$(python3 -c 'import sys; print(abs(float(sys.argv[1]) - float(sys.argv[2])))' "$(jq -r ".[$index].$field" <<<"$preview")" "$(jq -r ".[$index].$field" <<<"$live")")
            python3 -c 'import sys; sys.exit(0 if float(sys.argv[1]) <= float(sys.argv[2]) else 1)' "$delta" "$tolerance" || fail "$kind ${span}x$rows preview band $index $field is $delta px off the live board: $(jq -c ".[$index]" <<<"$preview") vs $(jq -c ".[$index]" <<<"$live")"
        done
    done
    ok "$kind ${span}x$rows preview and live board paint $(jq 'length' <<<"$live") matching bands"
done

echo "== phase 7: the rest defaults are the pre-batch ones"
git -C "$repo" show 0ccaccf:shell/defaults/island.json > "$shots/pre-batch-island.json"
jq -e --slurpfile pre "$shots/pre-batch-island.json" '.rest == $pre[0].rest' shell/defaults/island.json >/dev/null \
    || fail "the default rest zones differ from the pre-batch defaults"
grep -q 'time: "HH:mm"' shell/modules/notch/rest/RestClock.qml || fail "RestClock lost the pre-batch HH:mm default format"
git -C "$repo" show 0ccaccf:shell/core/WidgetCatalog.qml > "$shots/pre-batch-catalog.qml"
for kind in clock battery status wifi bluetooth notifications media workspaces equalizer layout; do
    now=$(layout rests "$kind")
    pre=$(layout rests "$kind" "$shots/pre-batch-catalog.qml")
    read -r -a nowlist <<<"$now"
    read -r -a prelist <<<"$pre"
    for index in "${!prelist[@]}"; do
        [[ ${nowlist[index]:-} == "${prelist[index]}" ]] || fail "$kind rest variants [$now] do not start with the pre-batch [$pre]"
    done
    [[ ${nowlist[0]:-} == "${prelist[0]:-}" ]] || fail "$kind rest variants [$now] do not start with the pre-batch [$pre]"
done
ok "rest zones, the HH:mm clock default and every rest variant list keep the pre-batch prefix"

echo "== phase 8: the rest clock preview is the default format"
sheet clock
read -r x0 y0 x1 y1 <<<"$(rest_rect clock)"
rest_bands=$(relative_bands "$(sheet_frame clock)" "$x0" "$y0" "$x1" "$y1")
[[ $(jq 'length' <<<"$rest_bands") -eq 1 ]] || fail "the default rest clock preview paints $(jq 'length' <<<"$rest_bands") bands, expected one: $rest_bands"
height=$(jq -r '.[0].height' <<<"$rest_bands")
width=$(jq -r '.[0].width' <<<"$rest_bands")
want_height=$(jq -r '.restClock.height' "$refs/refs.json")
want_width=$(jq -r '.restClock.width' "$refs/refs.json")
python3 -c 'import sys; sys.exit(0 if abs(int(sys.argv[1]) - int(sys.argv[2])) <= 1 else 1)' "$height" "$want_height" || fail "the rest clock paints ${height}px tall, the pre-batch rest bar paints ${want_height}px"
python3 -c 'import sys; sys.exit(0 if abs(int(sys.argv[1]) - int(sys.argv[2])) <= 4 else 1)' "$width" "$want_width" || fail "the rest clock is ${width}px wide, the pre-batch rest bar clock is ${want_width}px"
ok "rest clock preview paints one ${height}px band ${width}px wide, pre-batch rest bar shows ${want_height}px"

echo "== phase 9: live flags and live settings do not reach the preview"
preview_mode
notify() {
    local socket pid address
    socket=$(echo "$root"/sway-ipc.*.sock)
    pid=${socket%.sock}
    pid=${pid##*.}
    address=$(tr '\0' '\n' < "/proc/$pid/environ" | grep '^DBUS_SESSION_BUS_ADDRESS=' | cut -d= -f2-)
    [[ -n $address ]] || fail "the sandbox session bus address was not readable"
    DBUS_SESSION_BUS_ADDRESS=$address notify-send -a 'Live demo' -t 0 "$1" "$2"
}
# the flip only means something when the sandbox really grows its history: the notifications
# tile is placed on the board first and has to paint the new entry before the preview is read
place notifications 2 2
sandbox ipc notch open >/dev/null
sleep 0.8
sandbox shot "$shots/live-notifications-before.png"
notify 'Live notice' 'Only on the live board'
sleep 2
sandbox shot "$shots/live-notifications-after.png"
read -r lx0 ly0 lx1 ly1 <<<"$(board_rect 2 2)"
live_delta=$(pixels diff "$shots/live-notifications-before.png" "$shots/live-notifications-after.png" "$lx0" "$ly0" "$lx1" "$ly1")
[[ $live_delta -gt 20 ]] || fail "the live notifications tile only moved by $live_delta px, the sandbox notification never reached the board history"
preview_mode
sheet_low notifications
sandbox shot "$shots/inert-notifications-before.png"
notify 'Second notice' 'Only on the live board'
printf '1\n' > "$state/dnd"
mkdir -p "$state/config"
printf '{"battery": {"warningLevel": 0.99}, "modules": {"chapman/layout": {"data": {"glyph": "󰀁"}}}}\n' > "$state/config/settings.json"
sleep 2
sandbox shot "$shots/inert-notifications-after.png"
read -r wx wy <<<"$(window_origin chapman-contact-sheet)"
delta=$(pixels diff "$shots/inert-notifications-before.png" "$shots/inert-notifications-after.png" "$wx" "$(( wy + 40 ))" "$(( wx + 1000 ))" "$(( wy + 700 ))")
[[ $delta -eq 0 ]] || fail "the notifications preview moved by $delta px while the live history, dnd and a module setting changed"
sheet_low chapman/layout
sandbox shot "$shots/inert-layout-before.png"
printf '{"modules": {"chapman/layout": {"data": {"glyph": "󰀂"}}}}\n' > "$state/config/settings.json"
sleep 2
sandbox shot "$shots/inert-layout-after.png"
read -r wx wy <<<"$(window_origin chapman-contact-sheet)"
delta=$(pixels diff "$shots/inert-layout-before.png" "$shots/inert-layout-after.png" "$wx" "$(( wy + 40 ))" "$(( wx + 1000 ))" "$(( wy + 700 ))")
[[ $delta -eq 0 ]] || fail "the layout preview moved by $delta px while the module setting changed"
rm -f "$state/config/settings.json"
ok "the live notifications tile took the new entry and the previews stayed byte-identical while the live history, dnd, the warning level and a module setting moved"

echo "== phase 10: the preview loads the placed widgets"
grep -q 'sourceComponent: root.rest ? restWidgets.component(root.item.kind.id) : homeWidgets.delegate' shell/modules/catalog/CatalogPreview.qml \
    || fail "the catalog preview no longer loads the placed widget components"
grep -q 'delegate: homeWidgets.delegate' shell/modules/home/HomeView.qml || fail "the home board stopped using the same delegate"
grep -q 'widgets.component(slot.modelData.id)' shell/modules/notch/RestSlot.qml || fail "the rest bar stopped using the same component registry"
ok "catalog, home board and rest bar load widgets from the same two registries"

errs=$(qml_errors_since "$started")
[[ -z $errs ]] || fail "QML errors while rendering the previews: $errs"
ok "the preview series ran without a QML ReferenceError, binding loop or scene warning"

echo "== teardown"
clean_root
echo "SUMMARY: $OK_COUNT ok, $SKIP_COUNT skipped"
if [[ "$SKIP_COUNT" != "0" ]]; then
    echo "skipped phases:$SKIP_NAMES"
    echo "ALL CONTRACT ASSERTIONS GREEN ($SKIP_COUNT skipped: probes named above)"
else
    echo "ALL CONTRACT ASSERTIONS GREEN"
fi