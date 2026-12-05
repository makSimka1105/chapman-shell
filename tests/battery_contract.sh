#!/usr/bin/env bash
set -euo pipefail

# The history file, its session file and the usage fixtures all live inside the sandbox home or the
# per-loop runtime directory, so this test never touches the live ~/.local/share/chapman-shell.
repo=$(cd "$(dirname "$0")/.." && pwd)
cd "$repo"
export CHAPMAN_SANDBOX_ID=${CHAPMAN_SANDBOX_ID:-battery-r13}
sandbox() { bin/chapman-sandbox "$@"; }
ipc() { sandbox ipc "$@"; }
root=${XDG_RUNTIME_DIR:?}/chapman-sandbox-$CHAPMAN_SANDBOX_ID
share=$root/home/.local/share/chapman-shell
history=$share/battery-history.jsonl
sessions=$share/battery-sessions.json
shots=shots/battery-r13
frames=tests/fixtures/limits_frames.py
chart=tests/fixtures/battery_frames.py
work=$(mktemp -d)
count=0
mkdir -p "$shots"
fail() { echo "FAIL: $*" >&2; exit 1; }
ok() { echo "ok: $*"; count=$((count + 1)); }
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
stop() {
    clean_root
    rm -rf "$work"
}
trap stop EXIT
sway() { SWAYSOCK=$(echo "$root"/sway-ipc.*.sock) "$root/msg" "$@"; }
origin() { sway -t get_tree | jq -er 'first(.. | objects | select(.name? == "chapman-settings")) | "\(.rect.x + .window_rect.x) \(.rect.y + .window_rect.y)"'; }
boxed() { ipc battery box "$1"; }
state() { ipc battery state; }
region() {
    local ox oy
    read -r ox oy <<<"$(origin)" || fail "the settings window is not mapped"
    jq -r --argjson ox "$ox" --argjson oy "$oy" '"\(.x + $ox) \(.y + $oy) \(.x + $ox + .width) \(.y + $oy + .height)"' <<<"$1"
}
wait_state() {
    local filter=$1 attempt=0 value=""
    while ((attempt < 40)); do
        value=$(state 2>/dev/null || true)
        if [[ -n $value ]] && jq -e "$filter" <<<"$value" >/dev/null 2>&1; then
            return 0
        fi
        sleep 0.25
        attempt=$((attempt + 1))
    done
    fail "state never matched $filter: $value"
}
chart_field() { python3 "$chart" chart "$1" "$2" "$3" "$4" "$5" "${6:-[]}" | jq -r ".$7"; }
correlates() { python3 -c "raise SystemExit(0 if $1 > 0.95 else 1)"; }
scroll_settings() {
    local delta=$1 x=760 y0=700 step
    ((y0 - delta < 10)) && delta=$((y0 - 10))
    ((y0 - delta > 1070)) && delta=$((y0 - 1070))
    sandbox click $x $y0 press
    sleep 0.1
    for step in 1 2 3 4 5 6; do
        sandbox click $x $((y0 - delta * step / 6)) move
        sleep 0.05
    done
    sandbox click $x $((y0 - delta)) release
    sleep 0.5
}
bring_into_view() {
    local id=$1 box y delta attempt=0
    while ((attempt < 12)); do
        box=$(boxed "$id")
        [[ $(jq -r '.found' <<<"$box") == true ]] || fail "no $id box: $box"
        y=$(jq -r '.y' <<<"$box")
        if ((y >= 50 && y <= 500)); then
            echo "$box"
            return 0
        fi
        delta=$((y - 260))
        ((delta > 420)) && delta=420
        ((delta < -420)) && delta=-420
        scroll_settings "$delta"
        attempt=$((attempt + 1))
    done
    fail "could not bring $id into view: $box"
}

echo "== producer: sysfs samples, paired device, 30 day rotation, charging sessions"
python3 tests/fixtures/battery_history.py "$work" || fail "could not seed the fixture history"
expect=$work/expect.json
CHAPMAN_BATTERY_HISTORY=$work/history.jsonl CHAPMAN_BATTERY_SYSFS=$work/sysfs python3 bin/chapman-battery-history || fail "the producer failed"
fixture_history=$work/history.jsonl
fixture_sessions=$work/battery-sessions.json
newest=$(grep '"device":"BAT0"' "$fixture_history" | tail -1)
[[ $(jq -r '.level' <<<"$newest") == 62 ]] || fail "the newest main sample is not 62%: $newest"
[[ $(jq -r '.charging' <<<"$newest") == true ]] || fail "the newest main sample does not carry the charging state: $newest"
[[ $(jq -r '.main' <<<"$newest") == true ]] || fail "the system battery is not marked main: $newest"
ok "one run appends the current BAT0 sample from sysfs with level, charging state and the main flag"
grep -q '"device":"WH-1000XM4"' "$fixture_history" || fail "the paired device never appears in the history"
ok "the paired headset is sampled next to the system battery"
jq -e -s --argjson cutoff $(($(date +%s) - 30 * 86400)) 'map(select(.ts < $cutoff)) | length == 0' "$fixture_history" >/dev/null || fail "the producer kept samples older than 30 days"
jq -e -s '[.[] | select(.level == 12)] | length == 0' "$fixture_history" >/dev/null || fail "the 40 day old sample survived the rotation"
ok "the 40 day old sample is rotated away, every kept sample is inside 30 days"
python3 - "$fixture_sessions" "$expect" <<'PY' || fail "the derived sessions do not match the fixture"
import json, sys
sessions = json.load(open(sys.argv[1]))["sessions"]
expect = json.load(open(sys.argv[2]))
main = [row for row in sessions if row["main"]]
assert len(sessions) >= expect["sessionsMin"], f"only {len(sessions)} sessions"
assert all(row["delta"] == row["to"] - row["from"] for row in sessions), "a session contradicts its own delta"
recent = [row for row in main if row["from"] == expect["recent"]["from"] and row["to"] == expect["recent"]["to"]]
assert recent, "the 46 to 78 charge is not a session"
assert recent[0]["start"] == expect["recent"]["start"] and recent[0]["end"] == expect["recent"]["end"], "the charge session has wrong bounds"
assert main[-1]["open"] is True and main[-1]["device"] == "BAT0", "the ongoing charge is not the last open session"
print(f"   {len(sessions)} sessions, the recent one covers {recent[0]['from']}% to {recent[0]['to']}% in 3 h")
PY
ok "sessions carry start, end, level delta and an open flag for the ongoing charge"
before=$(wc -l <"$fixture_history")
before_sessions=$(jq '.sessions | length' "$fixture_sessions")
sleep 1
CHAPMAN_BATTERY_HISTORY=$fixture_history CHAPMAN_BATTERY_SYSFS=$work/sysfs python3 bin/chapman-battery-history || fail "the second producer run failed"
[[ $(wc -l <"$fixture_history") == $((before + 2)) ]] || fail "the second run did not append one sample per device"
[[ $(jq '.sessions | length' "$fixture_sessions") == "$before_sessions" ]] || fail "the second run duplicated a session"
ok "a second run appends two samples and keeps the session list stable"

since=$(date '+%Y-%m-%d %H:%M:%S')
clean_root
sandbox start --tree --defaults >/dev/null 2>&1 || fail "sandbox start"
mkdir -p "$share"
cp "$fixture_history" "$history"
cp "$fixture_sessions" "$sessions"
cp "$work/usage-days.json" "$share/usage-days.json"
cp "$work/chapman-usage.json" "$root/chapman-usage.json"
ipc settings open battery >/dev/null
wait_state '.empty == false and .span == "24h"'
sway '[title="chapman-settings"] floating enable, border none, resize set 1100 720, move position 0 0' >/dev/null
sleep 1

echo "== series: 24 hourly buckets, sessions, usage proxy, summary"
value=$(state)
[[ $(jq -r '.device' <<<"$value") == BAT0 ]] || fail "the chart device is $(jq -r '.device' <<<"$value")"
[[ $(jq -r '.devices | join(",")' <<<"$value") == "BAT0,WH-1000XM4" ]] || fail "devices $(jq -r '.devices' <<<"$value")"
ok "the analytics pick BAT0 and know both sampled devices"
[[ $(jq -r '.labels | length' <<<"$value") == 24 ]] || fail "24 h bucketing is $(jq -r '.labels | length' <<<"$value") buckets"
[[ $(jq -r '[.levels[] | select(. > 0)] | length' <<<"$value") == 24 ]] || fail "an hour bucket has no level: $(jq -r '.levels' <<<"$value")"
[[ $(jq -r '.levelNow' <<<"$value") == 62 ]] || fail "level now $(jq -r '.levelNow' <<<"$value")"
ok "24 h yields 24 hourly buckets with a level each and the current level 62%"
[[ $(jq -r '.charging | map(select(.)) | length' <<<"$value") -ge 3 ]] || fail "the charge session marks no column: $(jq -r '.charging' <<<"$value")"
[[ $(jq -r '.sessionsInSpan' <<<"$value") -ge 1 ]] || fail "no session inside 24 h: $value"
ok "the 46 to 78 charge tints $(jq -r '.charging | map(select(.)) | length' <<<"$value") hourly columns and counts as a session"
expected_full=$(jq -r '.fullInMinutes' "$expect")
actual_full=$(jq -r '.fullInMinutes' <<<"$value")
((actual_full >= expected_full - 2 && actual_full <= expected_full + 2)) || fail "time to full is $actual_full, expected about $expected_full"
ok "time to full comes from the last charging rate: $actual_full minutes"
[[ $(jq -r '[.usage[] | select(. > 0)] | length' <<<"$value") -gt 0 ]] || fail "no usage minutes in the 24 h buckets"
[[ $(jq -r '.usage | max' <<<"$value") -le 60 ]] || fail "usage minutes exceed the hourly cap: $(jq -r '.usage' <<<"$value")"
ok "usage minutes come from the recorded requests with a 60 minute cap per hour"

echo "== chart: green bars anchored on the levels, charging columns tinted, blue usage bars"
scroll_settings 900
level_box=$(boxed level)
usage_box=$(boxed usage)
[[ $(jq -r '.found' <<<"$usage_box") == true ]] || fail "the usage chart is missing: $usage_box"
level_y=$(jq -r '.y' <<<"$level_box")
usage_y=$(jq -r '.y' <<<"$usage_box")
read -r lx0 ly0 lx1 ly1 <<<"$(region "$level_box")"
read -r ux0 uy0 ux1 uy1 <<<"$(region "$usage_box")"
sleep 0.6
sandbox shot "$shots/charts-24h.png"
levels=$(jq -c '[.levels[] | select(. > 0)]' <<<"$value")
columns=$(chart_field "$shots/charts-24h.png" $lx0 $ly0 $lx1 $ly1 "$levels" columns)
correlation=$(chart_field "$shots/charts-24h.png" $lx0 $ly0 $lx1 $ly1 "$levels" correlation)
green=$(chart_field "$shots/charts-24h.png" $lx0 $ly0 $lx1 $ly1 "$levels" green)
band=$(chart_field "$shots/charts-24h.png" $lx0 $ly0 $lx1 $ly1 "$levels" band)
blue=$(chart_field "$shots/charts-24h.png" $ux0 $uy0 $ux1 $uy1 "[]" blue)
echo "   24 h: ${columns} green bars, correlation ${correlation}, ${green} green px, ${band} tint px, ${blue} blue px"
[[ $columns == 24 ]] || fail "the level chart draws $columns green bars instead of 24"
correlates "$correlation" || fail "bar heights do not follow the levels (correlation ${correlation})"
[[ $green -gt 5000 ]] || fail "the level chart paints only ${green} green pixels"
[[ $band -gt 1500 ]] || fail "the charging columns paint only ${band} tinted pixels"
[[ $blue -gt 2000 ]] || fail "the usage chart paints only ${blue} blue pixels"
axis_text=$(python3 "$chart" count "$shots/charts-24h.png" text $((lx1 - 34)) $ly0 $lx1 $ly1)
left_text=$(python3 "$chart" count "$shots/charts-24h.png" text $lx0 $ly0 $((lx0 + 34)) $((ly0 + 60)))
[[ $axis_text -gt 60 ]] || fail "the value axis paints ${axis_text} text pixels on the right"
[[ $left_text == 0 ]] || fail "the chart labels the left edge with ${left_text} text pixels"
ok "24 bars in the height order of the levels, ${band}px of charging tint, a blue usage series and the axis labels on the right"

echo "== segmented switch: 10d buckets, weekday letters and dates, different frames"
span_box=$(bring_into_view span)
read -r ox oy <<<"$(origin)"
pick_x=$((ox + $(jq -r '.x' <<<"$span_box") + $(jq -r '.width' <<<"$span_box") * 3 / 4))
pick_y=$((oy + $(jq -r '.y' <<<"$span_box") + $(jq -r '.height' <<<"$span_box") / 2))
sandbox click $pick_x $pick_y move >/dev/null
sleep 0.1
sandbox click $pick_x $pick_y press >/dev/null
sleep 0.1
sandbox click $pick_x $pick_y release >/dev/null
wait_state '.span == "10d"'
value=$(state)
[[ $(jq -r '.labels | length' <<<"$value") == 10 ]] || fail "10 d bucketing is $(jq -r '.labels | length' <<<"$value") buckets"
jq -e '.labels | all(length == 1)' <<<"$value" >/dev/null || fail "weekday letters are $(jq -r '.labels | join(" ")' <<<"$value")"
jq -e '.captions | all(test("^[0-9][0-9]\\.[0-9][0-9]$"))' <<<"$value" >/dev/null || fail "dates are $(jq -r '.captions | join(" ")' <<<"$value")"
[[ $(jq -r '.usageCeiling' <<<"$value") == 480 ]] || fail "the daily usage ceiling is $(jq -r '.usageCeiling' <<<"$value")"
[[ $(jq -r '[.levels[] | select(. > 0)] | length' <<<"$value") == 10 ]] || fail "a day bucket has no level: $(jq -r '.levels' <<<"$value")"
ok "the accent segment switches to 10 daily buckets labelled with weekday letters and dates"
scroll_settings 900
level_box=$(boxed level)
[[ $(jq -r '.y' <<<"$level_box") == "$level_y" ]] || fail "the chart moved with the bucketing: $(jq -r '.y' <<<"$level_box") against $level_y"
sleep 0.6
sandbox shot "$shots/charts-10d.png"
levels=$(jq -c '[.levels[] | select(. > 0)]' <<<"$value")
columns=$(chart_field "$shots/charts-10d.png" $lx0 $ly0 $lx1 $ly1 "$levels" columns)
correlation=$(chart_field "$shots/charts-10d.png" $lx0 $ly0 $lx1 $ly1 "$levels" correlation)
band=$(chart_field "$shots/charts-10d.png" $lx0 $ly0 $lx1 $ly1 "$levels" band)
moved=$(python3 "$frames" diff "$shots/charts-24h.png" "$shots/charts-10d.png" $lx0 $ly0 $lx1 $ly1)
echo "   10 d: ${columns} green bars, correlation ${correlation}, ${band} tint px, ${moved}px changed against 24 h"
[[ $columns == 10 ]] || fail "the daily chart draws $columns green bars instead of 10"
correlates "$correlation" || fail "daily bar heights do not follow the levels (correlation ${correlation})"
[[ $band -gt 1000 ]] || fail "the charging days paint only ${band} tinted pixels"
[[ $moved -gt 3000 ]] || fail "the 24 h and 10 d frames differ by only ${moved}px"
ok "the switch redraws the chart with ten daily bars, ${moved}px of the frame change with the bucketing"

echo "== charging columns: a session free history drops the tint and keeps the bars"
CHAPMAN_BATTERY_HISTORY=$work/plain/history.jsonl CHAPMAN_BATTERY_SYSFS=$work/plain/sysfs python3 bin/chapman-battery-history || fail "the producer failed on the plain history"
[[ $(jq '.sessions | length' "$work/plain/battery-sessions.json") == 0 ]] || fail "the plain history produced sessions"
cp "$work/plain/history.jsonl" "$history"
cp "$work/plain/battery-sessions.json" "$sessions"
wait_state '.charging | all(. == false)'
value=$(state)
[[ $(jq -r '.sessions | length' <<<"$value") == 0 ]] || fail "sessions survived: $value"
[[ $(jq -r '.fullInMinutes' <<<"$value") == -1 ]] || fail "time to full without a rated session is $(jq -r '.fullInMinutes' <<<"$value")"
sleep 0.6
sandbox shot "$shots/charts-10d-plain.png"
levels=$(jq -c '[.levels[] | select(. > 0)]' <<<"$value")
plain_band=$(chart_field "$shots/charts-10d-plain.png" $lx0 $ly0 $lx1 $ly1 "$levels" band)
plain_green=$(chart_field "$shots/charts-10d-plain.png" $lx0 $ly0 $lx1 $ly1 "$levels" green)
uncharged=$(python3 "$frames" diff "$shots/charts-10d.png" "$shots/charts-10d-plain.png" $lx0 $ly0 $lx1 $ly1)
echo "   plain: ${plain_band} tint px, ${plain_green} green px, ${uncharged}px changed against the charging history"
[[ $plain_band -lt 300 ]] || fail "the tint stays without charging sessions: ${plain_band}px"
[[ $plain_green -gt 3000 ]] || fail "the bars disappeared with the sessions: ${plain_green}px"
[[ $uncharged -gt 1000 ]] || fail "the tint removal changed only ${uncharged}px"
ok "without sessions the tint is gone (${plain_band}px) while the ${plain_green}px of bars stay, the frame moves ${uncharged}px"

echo "== empty history: honest card instead of an empty chart"
: >"$history"
printf '{"generated":0,"sessions":[]}' >"$sessions"
wait_state '.empty == true'
scroll_settings -900
value=$(state)
[[ $(jq -r '.levels | length' <<<"$value") == 0 && $(jq -r '.sessions | length' <<<"$value") == 0 ]] || fail "the empty state still carries series: $value"
empty_box=$(boxed empty)
[[ $(jq -r '.found' <<<"$empty_box") == true ]] || fail "the empty card is not rendered: $empty_box"
read -r ex0 ey0 ex1 ey1 <<<"$(region "$empty_box")"
sleep 0.6
sandbox shot "$shots/charts-empty.png"
text=$(python3 "$chart" count "$shots/charts-empty.png" text $ex0 $ey0 $ex1 $ey1)
green=$(chart_field "$shots/charts-empty.png" $lx0 $ly0 $lx1 $ly1 "[]" green)
blank=$(python3 "$frames" diff "$shots/charts-10d.png" "$shots/charts-empty.png" $lx0 $ly0 $lx1 $ly1)
echo "   empty: ${text} text px in the card, ${green} green px where the bars were, ${blank}px changed"
[[ $text -gt 300 ]] || fail "the empty card paints ${text} text pixels"
[[ $green == 0 ]] || fail "the empty state still paints ${green} green bar pixels"
[[ $blank -gt 3000 ]] || fail "the empty frame is ${blank}px away from the filled one"
ok "an empty history renders the honest empty card, no bars and no tint"

echo "== journal: no qml errors from the battery files"
log=$(journalctl --user -u "chapman-sandbox-$CHAPMAN_SANDBOX_ID.service" --since "$since" --no-pager 2>/dev/null || true)
if grep -aE "ReferenceError|TypeError|is not defined|Cannot read|Unable to assign|Cannot assign to non-existent property|binding loop|BatteryHistory\.qml|BatteryAnalytics\.qml|BatterySection\.qml" <<<"$log"; then
    fail "qml errors in the journal"
fi
ok "no qml errors from the battery files"

stop
trap - EXIT
left=$(qs list --all 2>/dev/null | grep -c "chapman-sandbox-$CHAPMAN_SANDBOX_ID" || true)
[[ $left == 0 ]] || fail "$left sandbox instances left after stop"
ok "sandbox stopped, no instance from this loop is left"
echo "SUMMARY ok=$count"