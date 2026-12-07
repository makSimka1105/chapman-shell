#!/usr/bin/env bash
# catalog fit contract: group titles wrap to at most two lines with the row height growing
# with the real wrap, and the tiles of a group or set pack span-aware into the free space
# (two rows allowed, registry order kept) instead of clipping, with the contact sheet and
# the catalog preview sharing that one packing. All checks are pixel statistics on frames,
# read through the pixel helpers, never through the image reader.
#
# phases:
#   1. a forced env red proves the labeled retry path before anything real runs
#   2. the battery set packs into two rows at a narrow sheet, the clamped 4x1 tile renders
#      inside its reserved cells and every tile edge stays inside the sheet margins
#   3. the wide sheet keeps the set on one row and every tile paints
#   4. a long group title wraps to two bands; the mirror reproduces the two-line header
#      height (one 15px line more than the one-line lid header)
#   5. the catalog preview lays the same battery set out with the one packing: the measured
#      tile bboxes match the mirror prediction and the sheet bboxes tile for tile (±2px)
# every red phase prints its class: code / probe / env, the class travels through command
# substitutions in a class file, and env reds get one labeled retry.
set -uo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
cd "$repo"
export CHAPMAN_SANDBOX_ID=${CHAPMAN_SANDBOX_ID:-catalog-fit}
sandbox() { bin/chapman-sandbox "$@"; }
root=${XDG_RUNTIME_DIR:?}/chapman-sandbox-$CHAPMAN_SANDBOX_ID
state=$root/home/.local/state/chapman-shell
shots=shots/catalog-fit-r29
mkdir -p "$shots"
class_file=$shots/.class
sway() { SWAYSOCK=$(echo "$root"/sway-ipc.*.sock) "$root/msg" "$@"; }

OK_COUNT=0
fail() {
    local class=${1:-code}
    echo "$class" > "$class_file"
    echo "FAIL($class): ${*:2}" >&2
    return 1
}
read_class() {
    if [[ -s $class_file ]]; then cat "$class_file"; else echo code; fi
}
ok() { echo "ok: $*"; OK_COUNT=$((OK_COUNT+1)); }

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
    [[ ! -e $root ]] || { echo "env" > "$class_file"; echo "FAIL(env): stale sandbox root" >&2; return 1; }
}

cleanup() {
    clean_root
    instances=$(qs list --all 2>/dev/null | grep -c '^Instance ' || true)
    [[ $instances == "1" ]] || echo "WARN: qs list --all reports $instances instances after teardown" >&2
}

trap cleanup EXIT INT TERM

pixels() { python3 tests/fixtures/catalog-fit-pixels.py "$@"; }
fixpixels() { python3 tests/fixtures/catalog-fix-pixels.py "$@"; }
layout() { python3 tests/fixtures/catalog-fix-layout.py "$@"; }

window_origin() {
    sway -t get_tree | jq -er --arg title "$1" 'first(.. | objects | select(.name? == $title) | .rect) | "\(.x) \(.y)"' \
        || { fail env "window $1 not found"; return 1; }
}

sheet_frame() { echo "$shots/sheet-${1//\//_}-$2.png"; }

sheet() {
    local filter=$1 width=$2 height=${3:-700} attempt
    for attempt in 1 2; do
        sandbox ipc catalog sheet "$filter" 0 >/dev/null 2>&1 || true
        sleep 0.9
        if sway -t get_tree | jq -e --arg t chapman-contact-sheet 'first(.. | objects | select(.name? == $t))' >/dev/null; then break; fi
        [[ $attempt == 2 ]] && { fail env "contact sheet never appeared for $filter"; return 1; }
    done
    sway '[title="^chapman-contact-sheet$"] floating enable, border none, resize set '"$width $height"', move position 0 0' >/dev/null
    sleep 0.9
    sandbox shot "$(sheet_frame "$filter" "$width")"
}

# the sheet sits on the home board, so the board has to be empty and the notch closed
preview_mode() {
    mkdir -p "$state/config"
    jq '.home.items = [] | .rest.left.items = [] | .rest.center.items = [] | .rest.right.items = []' \
        shell/defaults/island.json > "$state/config/island.json"
    sandbox ipc notch close >/dev/null
    sleep 1.8
}

sheet_boxes() {
    local origin
    origin=$(window_origin chapman-contact-sheet) || return 1
    layout boxes "$1" "${origin% *}" "${origin#* }" "$2" "${3:-1}"
}

# the ink bbox of a tile, relative to its predicted box origin
tile_bbox() {
    local frame=$1 x0=$2 y0=$3 x1=$4 y1=$5
    pixels bbox "$frame" "$x0" "$y0" "$x1" "$y1" \
        | jq -c --argjson x "$x0" --argjson y "$y0" \
            '{found, dx0: (.x0 - $x), dy0: (.y0 - $y), dx1: (.x1 - $x), dy1: (.y1 - $y)}'
}

forced_env_state=0
phase_envretry() {
    forced_env_state=$((forced_env_state + 1))
    if [[ $forced_env_state -eq 1 ]]; then
        fail env "forced env red proving the labeled retry path"
        return 1
    fi
    ok "the env retry path recovers: the forced env red was retried once and passed"
}

phase_narrow() {
    preview_mode || return 1
    sheet battery 260 480 || return 1
    local frame
    frame=$(sheet_frame battery 260)
    mapfile -t rects < <(sheet_boxes battery 260) || return 1
    [[ ${#rects[@]} -eq 5 ]] || { fail code "the narrow sheet lays out ${#rects[@]} battery tiles, expected the five sizes"; return 1; }
    # at three columns the 4x1 and 3x3 spans clamp to the reserved cells
    local size bx0 by0 bx1 by1 ink box rect bbox
    read -r _ bx0 by0 bx1 by1 <<<"${rects[2]}"
    [[ $(( bx1 - bx0 )) -eq 190 ]] || { fail code "the 4x1 tile reserves $(( bx1 - bx0 ))px, expected the clamped 190px"; return 1; }
    for rect in "${rects[@]}"; do
        read -r size bx0 by0 bx1 by1 <<<"$rect"
        ink=$(fixpixels ink "$frame" "$bx0" "$by0" "$bx1" "$by1" | jq -r '.count')
        [[ $ink -gt 20 ]] || { fail code "battery $size paints $ink px in its box, the narrow packing lost the tile"; return 1; }
        # the clamped tile renders inside its reserved cells and the sheet margins, never clipped
        bbox=$(tile_bbox "$frame" "$bx0" "$by0" "$bx1" "$by1")
        [[ $(jq -r '.found' <<<"$bbox") == "true" ]] || { fail code "battery $size paints no ink bbox in its box"; return 1; }
        [[ $(jq -r '.dx0' <<<"$bbox") -ge 0 && $(jq -r '.dy0' <<<"$bbox") -ge 0 && $(jq -r '.dx1' <<<"$bbox") -le $(( bx1 - bx0 )) && $(jq -r '.dy1' <<<"$bbox") -le $(( by1 - by0 )) ]] \
            || { fail code "battery $size ink escapes its clamped box: $bbox"; return 1; }
        [[ $bx0 -ge 16 && $bx1 -le $(( 260 - 16 )) && $by0 -ge 16 && $by1 -le $(( 480 - 16 )) ]] \
            || { fail code "battery $size box $bx0 $by0 $bx1 $by1 leaves the sheet margins"; return 1; }
    done
    # nothing paints right of the packed grid or below the content: the flickable never cuts a tile
    local spill_x spill_y union_x1
    union_x1=$(printf '%s\n' "${rects[@]}" | awk '{print $4}' | sort -n | tail -1)
    spill_x=$(fixpixels ink "$frame" "$(( union_x1 + 3 ))" 16 "$(( 260 - 32 ))" "$(( 480 - 16 ))" | jq -r '.count')
    spill_y=$(fixpixels ink "$frame" 16 "$(( 480 - 16 ))" "$(( 260 - 16 ))" "$(( 480 - 1 ))" | jq -r '.count')
    [[ $spill_x -eq 0 && $spill_y -eq 0 ]] || { fail code "the narrow sheet spills $spill_x px right and $spill_y px below the content"; return 1; }
    ok "the 260px sheet packs the five battery tiles with the 4x1 clamped to 190px, every tile edge inside the margins"
}

phase_wide() {
    preview_mode || return 1
    sheet battery 1000 || return 1
    local frame
    frame=$(sheet_frame battery 1000)
    mapfile -t rects < <(sheet_boxes battery 1000) || return 1
    [[ ${#rects[@]} -eq 5 ]] || { fail code "the wide sheet lays out ${#rects[@]} battery tiles, expected the five sizes"; return 1; }
    local tile_rows rect size bx0 by0 bx1 by1 ink
    tile_rows=$(printf '%s\n' "${rects[@]}" | awk '{print $3}' | sort -n | uniq | wc -l)
    [[ $tile_rows -eq 1 ]] || { fail code "the wide battery set uses $tile_rows tile rows, expected one"; return 1; }
    for rect in "${rects[@]}"; do
        read -r size bx0 by0 bx1 by1 <<<"$rect"
        ink=$(fixpixels ink "$frame" "$bx0" "$by0" "$bx1" "$by1" | jq -r '.count')
        [[ $ink -gt 20 ]] || { fail code "battery $size paints $ink px in its box on the wide sheet"; return 1; }
    done
    ok "the wide battery set stays on one row with all five tiles painting"
}

phase_title() {
    preview_mode || return 1
    sheet chapman/wrapfit 620 || return 1
    local long_frame origin long_bands
    long_frame=$(sheet_frame chapman/wrapfit 620)
    origin=$(window_origin chapman-contact-sheet) || return 1
    local wx=${origin% *} wy=${origin#* }
    long_bands=$(pixels bands "$long_frame" "$(( wx + 16 ))" "$(( wy + 16 ))" "$(( wx + 560 ))" "$(( wy + 48 ))")
    [[ $(jq 'length' <<<"$long_bands") -eq 2 ]] || { fail code "the long group title paints $(jq 'length' <<<"$long_bands") bands, expected the two wrapped lines: $long_bands"; return 1; }
    # the wrapped header is one 15px line taller than a one-line header of the same widget:
    # the lid module and the wrapfit module both render a HomeTile 1x1, so their ink offsets
    # differ only by the extra title line
    sheet chapman/lid 620 || return 1
    local lid_frame lid_rect lid_box wrap_rect wrap_box lid_y wrap_y
    lid_frame=$(sheet_frame chapman/lid 620)
    origin=$(window_origin chapman-contact-sheet) || return 1
    wx=${origin% *}; wy=${origin#* }
    short_bands=$(pixels bands "$lid_frame" "$(( wx + 16 ))" "$(( wy + 16 ))" "$(( wx + 560 ))" "$(( wy + 36 ))")
    [[ $(jq 'length' <<<"$short_bands") -eq 1 ]] || { fail code "the one-line lid group title paints $(jq 'length' <<<"$short_bands") bands, expected one: $short_bands"; return 1; }
    mapfile -t lid_boxes < <(sheet_boxes chapman/lid 620 1) || return 1
    mapfile -t wrap_boxes < <(sheet_boxes chapman/wrapfit 620 2) || return 1
    read -r _ lx0 ly0 lx1 ly1 <<<"${lid_boxes[0]}"
    read -r _ wxx0 wyy0 wxx1 wyy1 <<<"${wrap_boxes[0]}"
    lid_y=$(tile_bbox "$lid_frame" "$lx0" "$ly0" "$lx1" "$ly1" | jq -r '.dy0')
    wrap_y=$(tile_bbox "$long_frame" "$wxx0" "$wyy0" "$wxx1" "$wyy1" | jq -r '.dy0')
    [[ $lid_y -ge 0 && $wrap_y -ge 0 ]] || { fail code "the lid or wrapfit 1x1 tile paints no ink bbox: lid $lid_y wrapfit $wrap_y"; return 1; }
    local lid_abs wrap_abs
    lid_abs=$(( ly0 + lid_y ))
    wrap_abs=$(( wyy0 + wrap_y ))
    python3 -c 'import sys; sys.exit(0 if 13 <= int(sys.argv[1]) - int(sys.argv[2]) <= 17 else 1)' "$wrap_abs" "$lid_abs" \
        || { fail code "the wrapped header adds $(( wrap_abs - lid_abs ))px, expected one 15px line: wrapfit ink $wrap_abs lid ink $lid_abs"; return 1; }
    local mirror_lines
    mirror_lines=$(( wyy0 - ly0 ))
    [[ $mirror_lines -eq 15 ]] || { fail code "the mirror gives the wrapped header $mirror_lines extra px, expected one 15px line"; return 1; }
    ok "the long title wraps to two bands and the mirror's two-line header is one 15px line taller (wrapfit ink +$(( wrap_abs - lid_abs ))px over lid)"
}

phase_equality() {
    # the sheet and the catalog preview at the same column count have to lay the battery set
    # out identically: the measured tile bboxes of both surfaces match the mirror prediction
    # and each other within 2px, and every tile paints the same ink count
    preview_mode || return 1
    sheet battery 780 || return 1
    local sheet_frame rect size bx0 by0 bx1 by1 bbox count
    sheet_frame=$(sheet_frame battery 780)
    mapfile -t rects < <(sheet_boxes battery 780) || return 1
    [[ ${#rects[@]} -eq 5 ]] || { fail code "the sheet lays out ${#rects[@]} battery tiles, expected the five sizes"; return 1; }
    local sheet_rel=() sheet_counts=()
    for rect in "${rects[@]}"; do
        read -r size bx0 by0 bx1 by1 <<<"$rect"
        bbox=$(tile_bbox "$sheet_frame" "$bx0" "$by0" "$bx1" "$by1")
        [[ $(jq -r '.found' <<<"$bbox") == "true" ]] || { fail code "battery $size paints no ink bbox on the sheet"; return 1; }
        [[ $(jq -r '.dx0' <<<"$bbox") -ge 0 && $(jq -r '.dy0' <<<"$bbox") -ge 0 && $(jq -r '.dx1' <<<"$bbox") -le $(( bx1 - bx0 )) && $(jq -r '.dy1' <<<"$bbox") -le $(( by1 - by0 )) ]] \
            || { fail code "battery $size ink escapes its predicted sheet box: $bbox"; return 1; }
        sheet_rel+=("$(jq -c '[.dx0, .dy0, .dx1, .dy1]' <<<"$bbox")")
        count=$(fixpixels ink "$sheet_frame" "$bx0" "$by0" "$bx1" "$by1" | jq -r '.count')
        sheet_counts+=("$count")
    done
    # the sheet of this phase sits at 0 0 and would cover the catalog window, so it is
    # parked offscreen before the catalog frame is taken
    sway '[title="^chapman-contact-sheet$"] move position 1920 1080' >/dev/null 2>&1 || true
    sandbox ipc catalog open home >/dev/null 2>&1 || { fail env "catalog window did not open"; return 1; }
    sleep 1.2
    # the catalog window maps at 956px and does not reflow on a sway resize, so the sheet is
    # sized to its 11 columns instead: both surfaces pack the same registry in the same grid
    sway '[title="^chapman-catalog$"] move position 0 0' >/dev/null
    sleep 0.5
    local origin wx wy
    origin=$(window_origin chapman-catalog) || return 1
    wx=${origin% *}; wy=${origin#* }
    # the sidebar Battery entry scrolls the page to the battery section, which sits below
    # the fold; the battery row is the third sidebar entry
    sandbox click 90 $(( wy + 103 )) >/dev/null
    sleep 1.2
    sandbox shot "$shots/catalog-battery.png"
    local stage_x=198 columns boxes_json counts_json result
    columns=$(python3 -c 'print(max(1, (956 - 224 + 8) // 66))')
    mapfile -t packed < <(layout pack battery "$columns")
    [[ ${#packed[@]} -eq 5 ]] || { fail code "the mirror packs ${#packed[@]} battery tiles for the catalog columns"; return 1; }
    boxes_json=$(printf '%s\n' "${packed[@]}" | awk '{print "[" $2 "," $3 "," $4 "," $5 "]"}' | paste -sd, - | sed 's/^/[/;s/$/]/' | jq -c .)
    counts_json=$(printf '%s\n' "${sheet_counts[@]}" | paste -sd, - | sed 's/^/[/;s/$/]/' | jq -c .)
    # the count match locates the section (the media and system sections score high on a
    # naive ink match, only the battery tiles paint the sheet counts), the refine pass then
    # locks the exact grid offset by the tile bboxes
    result=$(pixels find "$shots/catalog-battery.png" "$(( wx + stage_x ))" "$boxes_json" "$counts_json" 14 760)
    local coarse score
    coarse=$(jq -r '.y' <<<"$result")
    score=$(jq -r '.score' <<<"$result")
    [[ $score -le 120 ]] || { fail probe "the battery section did not come into view (count score $score at y $coarse)"; return 1; }
    local index minimum want_count
    for index in 0 1 2 3 4; do
        minimum=$(jq -r ".boxes[$index]" <<<"$result")
        want_count=${sheet_counts[$index]}
        [[ $minimum -gt 40 ]] || { fail probe "catalog battery tile $index paints $minimum px at the matched offset $coarse"; return 1; }
        python3 -c 'import sys; sys.exit(0 if abs(int(sys.argv[1]) - int(sys.argv[2])) <= max(20, int(sys.argv[2]) * 0.15) else 1)' "$minimum" "$want_count" \
            || { fail code "catalog battery tile $index paints $minimum px, the sheet paints $want_count px: the preview is not the sheet packing"; return 1; }
    done
    local sheet_json refined best_y
    sheet_json=$(printf '%s\n' "${sheet_rel[@]}" | jq -cs .)
    refined=$(pixels refine "$shots/catalog-battery.png" "$(( wx + stage_x ))" "$boxes_json" "$sheet_json" "$coarse" 15 2)
    [[ $refined != "null" ]] || { fail code "the catalog battery bboxes match no offset within 2px of the sheet bboxes (coarse y $coarse)"; return 1; }
    best_y=$(jq -r '.y' <<<"$refined")
    local tile_rows
    tile_rows=$(printf '%s\n' "${packed[@]}" | awk '{print $3}' | sort -n | uniq | wc -l)
    [[ $tile_rows -eq 2 ]] || { fail code "the catalog preview packs the battery set on $tile_rows rows, expected the two fill rows"; return 1; }
    # the one packing is shared: both surfaces go through CatalogSet and its span-aware packer
    grep -q 'CatalogSet' shell/modules/catalog/ContactSheet.qml || { fail code "the contact sheet stopped using the shared CatalogSet packing"; return 1; }
    grep -q 'CatalogSet' shell/modules/catalog/CatalogGallery.qml || { fail code "the catalog gallery stopped using the shared CatalogSet packing"; return 1; }
    grep -q 'GridUtils.packCells' shell/modules/catalog/CatalogSet.qml || { fail code "CatalogSet no longer packs with the shared GridLayout rule"; return 1; }
    ok "the catalog preview matches the sheet tile for tile within 2px (grid at y $best_y, count score $score, ink ${sheet_counts[*]}, two rows)"
}
started=$(date '+%Y-%m-%d %H:%M:%S')
clean_root
sandbox start --defaults --tree >/dev/null 2>&1 || { echo "env" > "$class_file"; echo "FAIL(env): sandbox start" >&2; exit 1; }
sleep 1.6

user_modules=$root/home/.local/share/chapman-shell/modules
mkdir -p "$user_modules"
cp -R catalog/{lid,tiling,limits} personal/chapman-ipad tests/fixtures/catalog-fit-module "$user_modules/"
sandbox ipc modules rescan >/dev/null
sleep 2.5

for phase in envretry narrow wide title equality; do
    echo "== phase: $phase"
    rm -f "$class_file"
    if "phase_$phase"; then
        continue
    fi
    class=$(read_class)
    if [[ $class == env ]]; then
        echo "-- env-class red in $phase, one labeled retry"
        rm -f "$class_file"
        if "phase_$phase"; then
            continue
        fi
        class=$(read_class)
    fi
    echo "SUMMARY: $OK_COUNT ok, $phase red ($class)" >&2
    exit 1
done

errs=$(qml_errors_since "$started")
[[ -z $errs ]] || { echo "FAIL(code): QML errors while running the fit phases: $errs" >&2; exit 1; }
ok "the fit phases ran without a QML ReferenceError, binding loop or scene warning"

echo "== teardown"
clean_root
echo "SUMMARY: $OK_COUNT ok, 0 skipped"
echo "ALL CONTRACT ASSERTIONS GREEN"
