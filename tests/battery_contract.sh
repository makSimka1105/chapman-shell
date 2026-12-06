#!/usr/bin/env bash
set -euo pipefail

# The history, the summary and the usage fixtures all live inside the sandbox home or the per-loop
# runtime directory, so this test never touches the live ~/.local/share/chapman-shell. The producer
# runs against fixture sysfs trees and a fake upower binary, so no real device is read either.
repo=$(cd "$(dirname "$0")/.." && pwd)
cd "$repo"
export CHAPMAN_SANDBOX_ID=${CHAPMAN_SANDBOX_ID:-battery-r13}
sandbox() { bin/chapman-sandbox "$@"; }
ipc() { sandbox ipc "$@"; }
root=${XDG_RUNTIME_DIR:?}/chapman-sandbox-$CHAPMAN_SANDBOX_ID
share=$root/home/.local/share/chapman-shell
summary=$share/battery-summary.json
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
expected_levels() {
    local means=$1 first=$2 last=$3 step=$4 value start joined=""
    for ((start = first; start <= last; start += step)); do
        value=$(jq -r --arg key "$start" '.[$key] // ""' "$means")
        [[ -n $value ]] || fail "the fixture has no mean for bucket $start"
        joined="$joined${joined:+,}$value"
    done
    echo "[$joined]"
}
produce() {
    local variant=$1 upower=$2 history=${3:-$work/$1/history.jsonl}
    CHAPMAN_BATTERY_HISTORY=$history CHAPMAN_UPOWER=$upower CHAPMAN_BATTERY_SYSFS=$work/$1/sysfs python3 bin/chapman-battery-history
}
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

echo "== producer: sysfs samples, paired device, 30 day rotation, summary and sessions"
python3 tests/fixtures/battery_history.py "$work" || fail "could not seed the fixture history"
expect=$work/expect.json
produce main "$work/upower-full" || fail "the producer failed"
fixture_history=$work/main/history.jsonl
fixture_summary=$work/main/battery-summary.json
newest=$(grep '"device":"BAT0"' "$fixture_history" | tail -1)
[[ $(jq -r '.level' <<<"$newest") == 62 ]] || fail "the newest main sample is not 62%: $newest"
[[ $(jq -r '.charging' <<<"$newest") == true ]] || fail "the newest main sample does not carry the charging state: $newest"
[[ $(jq -r '.main' <<<"$newest") == true ]] || fail "the system battery is not marked main: $newest"
ok "one run appends the current BAT0 sample with level, charging state and the main flag"
grep -q '"device":"WH-1000XM4"' "$fixture_history" || fail "the paired device never appears in the history"
ok "the paired headset is sampled next to the system battery"
jq -e -s --argjson cutoff $(($(date +%s) - 30 * 86400)) 'map(select(.ts < $cutoff)) | length == 0' "$fixture_history" >/dev/null || fail "the producer kept samples older than 30 days"
jq -e -s '[.[] | select(.level == 12)] | length == 0' "$fixture_history" >/dev/null || fail "the 40 day old sample survived the rotation"
ok "the 40 day old sample is rotated away, every kept sample is inside 30 days"
jq -e '.device == "BAT0" and .levelNow == 62 and .charging == true and (.hourly | length) == 24 and (.daily | length) == 10' "$fixture_summary" >/dev/null || fail "the summary is $(jq -c '{device, levelNow, hourly: (.hourly|length), daily: (.daily|length)}' "$fixture_summary")"
jq -e '[.hourly[], .daily[]] | all(.level != null and .end > .start)' "$fixture_summary" >/dev/null || fail "a pre-bucketed entry has no level or no span"
[[ $(stat -c %s "$fixture_summary") -lt 32768 ]] || fail "the summary is $(stat -c %s "$fixture_summary") bytes"
ok "the summary carries 24 hourly and 10 daily level buckets for BAT0 in $(stat -c %s "$fixture_summary") bytes"
python3 - "$fixture_summary" "$fixture_history" "$expect" <<'PY' || fail "the summary does not match the fixture"
import json, sys
summary = json.load(open(sys.argv[1]))
expect = json.load(open(sys.argv[3]))
sessions = summary["sessions"]
main = [row for row in sessions if row["main"]]
assert len(sessions) >= expect["sessionsMin"], f"only {len(sessions)} sessions"
assert all(row["delta"] == row["to"] - row["from"] for row in sessions), "a session contradicts its own delta"
recent = expect["main"]["session"]
found = [row for row in main if row["from"] == recent["from"] and row["to"] == recent["to"] and row["start"] == recent["start"]]
assert found, "the last charge is not a session with the fixture bounds"
assert main[-1]["open"] is True and main[-1]["device"] == "BAT0", "the ongoing charge is not the last open session"
print(f"   {len(sessions)} sessions, the fresh charge covers {recent['from']}% to {recent['to']}%")
PY
ok "sessions carry real start and end timestamps, the level delta and the open flag"
before=$(wc -l <"$fixture_history")
before_samples=$(jq '.samples' "$fixture_summary")
sleep 1
produce main "$work/upower-full" || fail "the second producer run failed"
[[ $(wc -l <"$fixture_history") == $((before + 2)) ]] || fail "the second run did not append one sample per device"
[[ $(jq '.samples' "$fixture_summary") == $((before_samples + 2)) ]] || fail "the summary did not count the new samples"
ok "a second run appends two samples and refreshes the summary"
python3 - "$fixture_summary" "$fixture_history" <<'PY' || fail "the summary path is not cheap"
import json, sys, time
started = time.perf_counter()
for _ in range(20):
    summary = json.load(open(sys.argv[1]))
summary_ms = (time.perf_counter() - started) / 20 * 1000
started = time.perf_counter()
for _ in range(20):
    rows = [json.loads(line) for line in open(sys.argv[2]) if line.strip()]
jsonl_ms = (time.perf_counter() - started) / 20 * 1000
assert summary_ms < 50, f"the summary takes {summary_ms:.1f} ms"
assert summary_ms * 10 < jsonl_ms, f"summary {summary_ms:.2f} ms is not ten times cheaper than jsonl {jsonl_ms:.2f} ms"
print(f"   summary {summary_ms:.2f} ms against jsonl {jsonl_ms:.2f} ms for {len(rows)} samples")
PY
ok "the pre-bucketed summary is a small read, an order of magnitude below parsing the jsonl"

echo "== producer: peripheral-only upower still samples the host battery from sysfs"
produce hostonly "$work/upower-peripheral" || fail "the producer failed on the peripheral only dump"
host_summary=$work/hostonly/battery-summary.json
jq -e '.device == "BAT0" and .levelNow == 62 and .charging == true' "$host_summary" >/dev/null || fail "the host battery is missing: $(jq -c '{device, levelNow, charging}' "$host_summary")"
jq -e '.devices | index("BAT0") != null' "$host_summary" >/dev/null || fail "devices $(jq -c .devices "$host_summary")"
jq -e '.devices | index("WH-1000XM4") != null' "$host_summary" >/dev/null || fail "the upower peripheral is missing: $(jq -c .devices "$host_summary")"
jq -e '.devices | index("hidpp_battery_0") == null' "$host_summary" >/dev/null || fail "a scope Device battery became a host battery: $(jq -c .devices "$host_summary")"
ok "a peripheral only upower dump falls back to the sysfs host battery and skips scope Device packs"

echo "== buckets: local boundaries across a spring forward night, sessions break on a long gap"
TZ=Europe/Berlin python3 - <<'PY' || fail "the bucket math is not dst safe"
import importlib.machinery, importlib.util, sys
from datetime import datetime
loader = importlib.machinery.SourceFileLoader("producer", "bin/chapman-battery-history")
spec = importlib.util.spec_from_loader("producer", loader)
producer = importlib.util.module_from_spec(spec)
loader.exec_module(producer)

now = int(datetime(2026, 3, 29, 12, 0).timestamp())
hourly = producer.hourly_buckets(now)
daily = producer.daily_buckets(now)
assert len(hourly) == 24 and {bucket["end"] - bucket["start"] for bucket in hourly} == {3600}, "hourly buckets are not real hours"
assert all(hourly[index]["end"] == hourly[index + 1]["start"] for index in range(23)), "hourly buckets are not contiguous"
labels = [datetime.fromtimestamp(bucket["start"]).strftime("%H") for bucket in hourly]
assert "02" not in labels and labels.count("01") == 1, f"the skipped hour is wrong: {labels}"
assert len(daily) == 10, "daily buckets are not ten"
spans = [bucket["end"] - bucket["start"] for bucket in daily]
assert spans.count(82800) == 1 and spans.count(86400) == 9, f"daily spans {spans}"
samples = [{"ts": int(datetime(2026, 3, 29, hour, 30).timestamp()), "level": level, "charging": False, "device": "BAT0", "main": True} for hour, level in ((0, 50), (1, 60), (3, 90))]
filled = producer.fill(producer.hourly_buckets(int(datetime(2026, 3, 29, 4, 10).timestamp())), samples, [])
means = {datetime.fromtimestamp(bucket["start"]).strftime("%H"): bucket["level"] for bucket in filled if bucket["level"] is not None}
assert means == {"00": 50, "01": 60, "03": 90}, f"means landed in the wrong buckets: {means}"
session = {"device": "BAT0", "main": True, "start": int(datetime(2026, 3, 29, 0, 30).timestamp()), "end": int(datetime(2026, 3, 29, 3, 30).timestamp()), "from": 40, "to": 90}
marked = [datetime.fromtimestamp(bucket["start"]).strftime("%H") for bucket in producer.fill(producer.hourly_buckets(int(datetime(2026, 3, 29, 4, 10).timestamp())), [], [session]) if bucket["charging"]]
assert marked == ["00", "01", "03"], f"the session marks the wrong hours: {marked}"
gap = [{"ts": 1000, "level": 40, "charging": True, "device": "BAT0", "main": True},
       {"ts": 4000, "level": 60, "charging": True, "device": "BAT0", "main": True},
       {"ts": 4200, "level": 61, "charging": True, "device": "BAT0", "main": True}]
sessions = producer.charging_sessions(gap)
assert len(sessions) == 2 and sessions[0]["end"] == 1000 and sessions[1]["open"] is True, f"the gap rule gave {sessions}"
print(f"   24 real hours past the 02:00 hole, a {spans[-1]} s transition day, means and marks on the right buckets")
PY
ok "hourly and daily buckets follow local boundaries across the dst night, a 30 minute gap splits a session"

since=$(date '+%Y-%m-%d %H:%M:%S')
clean_root
sandbox start --tree --defaults >/dev/null 2>&1 || fail "sandbox start"
mkdir -p "$share"
cp "$work/usage-days.json" "$share/usage-days.json"
cp "$work/chapman-usage.json" "$root/chapman-usage.json"
cp "$fixture_summary" "$summary"
[[ ! -e $share/battery-history.jsonl ]] || fail "the sandbox should only hold the summary"
ipc settings open battery >/dev/null
wait_state '.empty == false and .span == "24h"'
sway '[title="chapman-settings"] floating enable, border none, resize set 1100 720, move position 0 0' >/dev/null
sleep 1

echo "== series: 24 hourly buckets, sessions, summary lines, usage that is missing instead of zero"
value=$(state)
[[ $(jq -r '.device' <<<"$value") == BAT0 ]] || fail "the chart device is $(jq -r '.device' <<<"$value")"
[[ $(jq -r '.devices | join(",")' <<<"$value") == "BAT0,WH-1000XM4" ]] || fail "devices $(jq -r '.devices' <<<"$value")"
ok "the analytics read BAT0 and both sampled devices straight from the summary"
[[ $(jq -r '.labels | length' <<<"$value") == 24 ]] || fail "24 h bucketing is $(jq -r '.labels | length' <<<"$value") buckets"
[[ $(jq -r '[.levels[] | select(. > 0)] | length' <<<"$value") == 24 ]] || fail "an hour bucket has no level: $(jq -r '.levels' <<<"$value")"
[[ $(jq -r '.levelNow' <<<"$value") == 62 ]] || fail "level now $(jq -r '.levelNow' <<<"$value")"
ok "24 h yields 24 hourly buckets with a level each and the current level 62%"
[[ $(jq -r '.charging | map(select(.)) | length' <<<"$value") -ge 3 ]] || fail "the charge session marks no column: $(jq -r '.charging' <<<"$value")"
[[ $(jq -r '.sessionsInSpan' <<<"$value") -ge 1 ]] || fail "no session inside 24 h: $value"
ok "the fresh charge tints $(jq -r '.charging | map(select(.)) | length' <<<"$value") hourly columns and counts as a session"
expected_full=$(jq -r '.main.fullInMinutes' "$expect")
actual_full=$(jq -r '.fullInMinutes' <<<"$value")
((actual_full >= expected_full - 2 && actual_full <= expected_full + 2)) || fail "time to full is $actual_full, expected about $expected_full"
[[ $(jq -r '.lines[] | select(.title == "Time to full") | .value' <<<"$value") =~ ^[0-9]+\ h\ [0-9]+\ min$ ]] || fail "the time to full line is $(jq -r '.lines[] | select(.title == "Time to full") | .value' <<<"$value")"
ok "time to full comes from the fresh charging rate: $actual_full minutes"
missing=$(jq -r '[.usage[] | select(. < 0)] | length' <<<"$value")
recorded=$(jq -r '[.usage[] | select(. >= 0)] | length' <<<"$value")
# the missing hours are the buckets that fall on the other calendar day than the fixture
# report, so they follow the fixture range and not the wall clock hour the loop runs at
expected_missing=$(python3 - "$value" "$work/chapman-usage.json" <<'PY'
import datetime, json, sys
state = json.loads(sys.argv[1])
report = json.loads(open(sys.argv[2]).read())
fetched = datetime.datetime.fromisoformat(report["fetched_at"].replace("Z", "+00:00"))
day = fetched.astimezone().date()
print(sum(1 for start in state["starts"]
          if datetime.datetime.fromtimestamp(start).date() != day))
PY
)
if [[ $expected_missing -gt 0 ]]; then
    [[ $missing -gt 0 ]] || fail "no hour is marked as missing usage: $(jq -r '.usage' <<<"$value")"
    [[ $(jq -r '.usageIncomplete' <<<"$value") == true ]] || fail "the missing hours are not reported"
else
    [[ $(jq -r '.usageIncomplete' <<<"$value") == false ]] || fail "hours are reported missing although the fixture covers them all"
fi
[[ $(jq -r '[.usage[] | select(. >= 0)] | length' <<<"$value") -ge 1 ]] || fail "no hour carries recorded usage"
echo "   ${missing} hours without recorded usage (expected ${expected_missing}), ${recorded} with"
[[ $missing == "$expected_missing" ]] || fail "hours before today are not the missing ones: ${missing} against ${expected_missing}"
[[ $(jq -r '.usage | max' <<<"$value") -le 60 ]] || fail "usage minutes exceed the hourly cap: $(jq -r '.usage' <<<"$value")"
ok "hours before today are missing instead of zero, recorded hours keep the two minute estimate under the cap"

echo "== chart: green bars against the fixture means, charging tint, blue bars only where usage is recorded"
scroll_settings 900
level_box=$(boxed level)
usage_box=$(boxed usage)
[[ $(jq -r '.found' <<<"$usage_box") == true ]] || fail "the usage chart is missing: $usage_box"
level_y=$(jq -r '.y' <<<"$level_box")
read -r lx0 ly0 lx1 ly1 <<<"$(region "$level_box")"
read -r ux0 uy0 ux1 uy1 <<<"$(region "$usage_box")"
sleep 0.6
sandbox shot "$shots/charts-24h.png"
jq -c '.main.hourlyMeans' "$expect" >"$work/hourly-means.json"
levels=$(expected_levels "$work/hourly-means.json" "$(jq -r '.starts[0]' <<<"$value")" "$(jq -r '.starts[-1]' <<<"$value")" 3600)
level_result=$(python3 "$chart" chart "$shots/charts-24h.png" $lx0 $ly0 $lx1 $ly1 "$levels")
usage_result=$(python3 "$chart" chart "$shots/charts-24h.png" $ux0 $uy0 $ux1 $uy1 "[]")
columns=$(jq -r '.columns' <<<"$level_result")
correlation=$(jq -r '.correlation' <<<"$level_result")
green=$(jq -r '.green' <<<"$level_result")
band=$(jq -r '.band' <<<"$level_result")
blue=$(jq -r '.blue' <<<"$usage_result")
usage_columns=$(jq -r '.usageColumns' <<<"$usage_result")
echo "   24 h: ${columns} green bars, correlation ${correlation} against the fixture means, ${green} green px, ${band} tint px, ${blue} blue px in ${usage_columns} bars"
[[ $columns == 24 ]] || fail "the level chart draws $columns green bars instead of 24"
correlates "$correlation" || fail "bar heights do not follow the fixture means (correlation ${correlation})"
[[ $green -gt 5000 ]] || fail "the level chart paints only ${green} green pixels"
[[ $band -gt 1500 ]] || fail "the charging columns paint only ${band} tinted pixels"
[[ $usage_columns == "$recorded" ]] || fail "the usage chart draws ${usage_columns} bars for ${recorded} recorded hours"
[[ $blue -gt 2000 ]] || fail "the usage chart paints only ${blue} blue pixels"
axis_text=$(python3 "$chart" count "$shots/charts-24h.png" text $((lx1 - 34)) $ly0 $lx1 $ly1)
left_text=$(python3 "$chart" count "$shots/charts-24h.png" text $lx0 $ly0 $((lx0 + 34)) $((ly0 + 60)))
[[ $axis_text -gt 60 ]] || fail "the value axis paints ${axis_text} text pixels on the right"
[[ $left_text == 0 ]] || fail "the chart labels the left edge with ${left_text} text pixels"
ok "24 bars in the height order of the fixture means, ${band}px of tint, and ${usage_columns} usage bars for the recorded hours only"

echo "== segmented switch: 10d buckets from the summary, weekday letters and dates, different frames"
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
usage_box=$(boxed usage)
daily_y=$(jq -r '.y' <<<"$level_box")
read -r ux0 uy0 ux1 uy1 <<<"$(region "$usage_box")"
sleep 0.6
sandbox shot "$shots/charts-10d.png"
declare -A DAY_MEAN=()
while read -r stamp mean; do
    DAY_MEAN[$(date -d "@$stamp" +%F)]=$mean
done < <(jq -r '.main.dailyMeans | to_entries[] | "\(.key) \(.value)"' "$expect")
mapped=""
for start in $(jq -r '.starts[]' <<<"$value"); do
    day=$(date -d "@$start" +%F)
    [[ -n ${DAY_MEAN[$day]:-} ]] || fail "the fixture has no mean for $day"
    mapped="$mapped${mapped:+,}${DAY_MEAN[$day]}"
done
level_result=$(python3 "$chart" chart "$shots/charts-10d.png" $lx0 $ly0 $lx1 $ly1 "[$mapped]")
usage_result=$(python3 "$chart" chart "$shots/charts-10d.png" $ux0 $uy0 $ux1 $uy1 "[]")
columns=$(jq -r '.columns' <<<"$level_result")
correlation=$(jq -r '.correlation' <<<"$level_result")
band=$(jq -r '.band' <<<"$level_result")
heights=$(jq -c '.heights' <<<"$level_result")
usage_columns=$(jq -r '.usageColumns' <<<"$usage_result")
recorded=$(jq -r '[.usage[] | select(. >= 0)] | length' <<<"$value")
moved=$(python3 "$frames" diff "$shots/charts-24h.png" "$shots/charts-10d.png" 260 30 1090 735)
echo "   10 d: ${columns} green bars, correlation ${correlation}, ${band} tint px, ${usage_columns} usage bars, ${moved}px changed against 24 h"
echo "   10 d heights ${heights} against the fixture means [${mapped}]"
[[ $columns == 10 ]] || fail "the daily chart draws $columns green bars instead of 10"
correlates "$correlation" || fail "daily bar heights do not follow the fixture means (correlation ${correlation})"
[[ $band -gt 1000 ]] || fail "the charging days paint only ${band} tinted pixels"
[[ $usage_columns == "$recorded" ]] || fail "the daily usage chart draws ${usage_columns} bars for ${recorded} recorded days"
[[ $moved -gt 3000 ]] || fail "the 24 h and 10 d frames differ by only ${moved}px"
ok "the switch redraws ten daily bars from the summary, ${moved}px of the frame change with the bucketing"

echo "== charging columns: a session free summary drops the tint and keeps the bars"
produce plain "$work/upower-discharging" || fail "the producer failed on the plain history"
jq -e '[.sessions[] | select(.main)] | length == 0' "$work/plain/battery-summary.json" >/dev/null || fail "the plain history produced sessions"
cp "$work/plain/battery-summary.json" "$summary"
wait_state '.charging | all(. == false)'
value=$(state)
scroll_settings 900
plain_box=$(boxed level)
[[ $(jq -r '.y' <<<"$plain_box") == "$daily_y" ]] || fail "the plain summary moved the chart: $(jq -r '.y' <<<"$plain_box") against $daily_y"
sleep 0.6
sandbox shot "$shots/charts-10d-plain.png"
levels=$(jq -c '[.levels[] | select(. > 0)]' <<<"$value")
plain_band=$(chart_field "$shots/charts-10d-plain.png" $lx0 $ly0 $lx1 $ly1 "$levels" band)
plain_green=$(chart_field "$shots/charts-10d-plain.png" $lx0 $ly0 $lx1 $ly1 "$levels" green)
uncharged=$(python3 "$frames" diff "$shots/charts-10d.png" "$shots/charts-10d-plain.png" $lx0 $ly0 $lx1 $ly1)
echo "   plain: ${plain_band} tint px, ${plain_green} green px, ${uncharged}px changed against the charging summary"
[[ $plain_band -lt 300 ]] || fail "the tint stays without charging sessions: ${plain_band}px"
[[ $plain_green -gt 3000 ]] || fail "the bars disappeared with the sessions: ${plain_green}px"
[[ $uncharged -gt 1000 ]] || fail "the tint removal changed only ${uncharged}px"
ok "without sessions the tint is gone (${plain_band}px) while the ${plain_green}px of bars stay"

echo "== stale session: no fresh rate, a dash instead of a made up countdown"
produce stale "$work/upower-discharging" || fail "the producer failed on the stale history"
cp "$work/stale/battery-summary.json" "$summary"
wait_state '.fullInMinutes == -1 and .sessionsInSpan >= 1'
value=$(state)
[[ $(jq -r '.lines[] | select(.title == "Time to full") | .value' <<<"$value") == "-" ]] || fail "the stale rate still renders $(jq -r '.lines[] | select(.title == "Time to full") | .value' <<<"$value")"
[[ $(jq -r '[.levels[] | select(. > 0)] | length' <<<"$value") == 10 ]] || fail "the stale summary lost its series"
[[ $(jq -r '.sessionsInSpan' <<<"$value") -ge 1 ]] || fail "the stale summary lost its sessions"
ok "a charge that ended hours ago gives no estimate and the row shows a dash"

echo "== empty history: rotation without a single device, then an honest card"
mkdir -p "$work/empty"
printf '{"ts":%d,"level":12,"charging":false,"device":"BAT0","main":true}\n' $(( $(date +%s) - 40 * 86400 )) >"$work/empty/history.jsonl"
CHAPMAN_BATTERY_HISTORY=$work/empty/history.jsonl CHAPMAN_UPOWER=/bin/true CHAPMAN_BATTERY_SYSFS=$work/empty/sysfs python3 bin/chapman-battery-history || fail "the producer failed with no devices"
[[ $(wc -l <"$work/empty/history.jsonl") == 0 ]] || fail "the rotation did not run without a sampled device"
jq -e '.samples == 0 and (.hourly | length) == 0 and (.daily | length) == 0' "$work/empty/battery-summary.json" >/dev/null || fail "the empty summary is $(jq -c '{samples, hourly: (.hourly | length)}' "$work/empty/battery-summary.json")"
ok "a run without a single device still rotates the stale sample and writes an empty summary"
cp "$work/empty/battery-summary.json" "$summary"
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
band=$(chart_field "$shots/charts-empty.png" $lx0 $ly0 $lx1 $ly1 "[]" band)
blank=$(python3 "$frames" diff "$shots/charts-10d.png" "$shots/charts-empty.png" $lx0 $ly0 $lx1 $ly1)
echo "   empty: ${text} text px in the card, ${green} green px and ${band} tint px where the chart was, ${blank}px changed"
[[ $text -gt 300 ]] || fail "the empty card paints ${text} text pixels"
[[ $green == 0 ]] || fail "the empty state still paints ${green} green bar pixels"
[[ $band == 0 ]] || fail "the empty state still paints ${band} charging tint pixels"
[[ $blank -gt 3000 ]] || fail "the empty frame is ${blank}px away from the filled one"
ok "an empty history renders the honest empty card with no bars and no tint"

echo "== service: the charts read the summary, never the jsonl"
service=shell/services/BatteryHistory.qml
if ! grep -q "battery-summary.json" "$service"; then fail "the service does not read the summary"; fi
if grep -q "path: root.historyPath" "$service"; then fail "a FileView still opens the jsonl"; fi
if grep -q 'split("\\n")' "$service"; then fail "the service still parses line separated samples"; fi
files=$(grep -c 'path: root\.' "$service")
[[ $files == 3 ]] || fail "the service opens $files files instead of the summary, the usage days and the report"
if ! grep -q 'AccuracySec = "10s"' nix/module.nix; then fail "the one minute timer still carries no accuracy"; fi
ok "BatteryHistory.qml reads the summary and two usage files, the timer keeps a ten second accuracy"

echo "== journal: no qml errors from the battery files"
log=$(journalctl --user -u "chapman-sandbox-$CHAPMAN_SANDBOX_ID.service" --since "$since" --no-pager)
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