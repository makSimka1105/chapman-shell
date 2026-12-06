#!/usr/bin/env bash
set -euo pipefail

# Provider base URLs can be replaced with CHAPMAN_USAGE_OPENROUTER_URL, CHAPMAN_USAGE_CODEX_URL and
# CHAPMAN_USAGE_QWEN_URL. They exist for tests only: production runs bin/chapman-usage without them
# and talks to the real OpenRouter, Codex and Qwen hosts. The producer report stays the only writer
# of chapman-usage.json here: catalog and panel frames must never be fed by a demo fixture.

repo=$(cd "$(dirname "$0")/.." && pwd)
cd "$repo"
export CHAPMAN_SANDBOX_ID=${CHAPMAN_SANDBOX_ID:-limits-r11}
sandbox() { bin/chapman-sandbox "$@"; }
ipc() { sandbox ipc "$@"; }
runtime=${XDG_RUNTIME_DIR:?}/chapman-sandbox-$CHAPMAN_SANDBOX_ID
shots=shots/limits-r11
frames=tests/fixtures/limits_frames.py
work=$(mktemp -d)
mode=$work/mode.json
store=$work/home/.local/share/chapman-shell/usage-days.json
qwen_cache=$work/home/.cache/chapman-shell/qwen-models.json
mkdir -p "$shots"
count=0
mock=""
fail() { echo "FAIL: $*" >&2; exit 1; }
ok() { echo "ok: $*"; count=$((count + 1)); }
stop() {
    [[ -z $mock ]] || kill "$mock" 2>/dev/null || true
    sandbox stop >/dev/null 2>&1 || true
    rm -rf "$work"
}
trap stop EXIT
frame() { sleep 0.7; sandbox shot "$shots/$1.png"; }
changed() { python3 "$frames" diff "$shots/$1.png" "$shots/$2.png" "$3" "$4" "$5" "$6"; }
usage_json() { jq -r "$1" "$runtime/chapman-usage.json"; }
assert_json() { jq -e "$1" "$runtime/chapman-usage.json" >/dev/null || fail "$2"; ok "$2"; }
hits() { jq -r ".[\"$1\"] // 0" "$work/hits.json" 2>/dev/null || echo 0; }
sway() { SWAYSOCK=$(echo "$runtime"/sway-ipc.*.sock) "$runtime/msg" "$@"; }
window_rect() { sway -t get_tree | jq -er --arg title "$1" 'first(.. | objects | select(.name? == $title) | .rect) | "\(.x) \(.y) \(.x + .width) \(.y + .height)"'; }

fixture_home() {
    mkdir -p "$work/home/.secrets/llm" "$work/home/.codex/sessions/2026/12/05" "$work/home/.local/share/chapman-shell"
    printf 'test-openrouter\n' > "$work/home/.secrets/llm/openrouter.key"
    printf 'test-qwen\n' > "$work/home/.secrets/llm/qwen-token-plan.key"
    printf 'test-course\n' > "$work/home/.secrets/llm/course-1.key"
    printf '{"2026-12-01":{"claude":{"m":{"i":9}},"opencode-go":{"m":{"i":9}},"course-1":{"m":{"i":9}},"codex":{"m":{"i":4,"o":2,"eq":0.25}}}}\n' > "$store"
    python3 - "$work" <<'PY'
import json, pathlib, sys, time
work = pathlib.Path(sys.argv[1])
(work / "home/.codex/auth.json").write_text(json.dumps({"tokens": {"access_token": "test-codex"}}))
row = {"timestamp": "2026-12-05T06:00:00.000Z", "type": "event_msg", "payload": {"type": "token_count", "rate_limits": {
    "primary": {"used_percent": 13, "window_minutes": 300, "resets_at": time.time() + 3600},
    "secondary": {"used_percent": 31, "window_minutes": 10080, "resets_at": time.time() + 90000}}}}
(work / "home/.codex/sessions/2026/12/05/rollout-test.jsonl").write_text(json.dumps(row) + "\n")
(work / "mode.json").write_text(json.dumps({"codex": "ok", "qwen": "active"}))
PY
}

start_mock() {
    python3 tests/fixtures/limits_mock.py "$work" &
    mock=$!
    for _ in $(seq 100); do [[ -f $work/port ]] && break; sleep 0.1; done
    [[ -f $work/port ]] || fail "mock server did not start"
    port=$(cat "$work/port")
}

set_mode() {
    python3 - "$mode" "$1" "$2" <<'PY'
import json, pathlib, sys
pathlib.Path(sys.argv[1]).write_text(json.dumps({"codex": sys.argv[2], "qwen": sys.argv[3]}))
PY
}

produce() {
    HOME="$work/home" XDG_RUNTIME_DIR="$runtime" \
        CHAPMAN_USAGE_OPENROUTER_URL="http://127.0.0.1:$port/openrouter" \
        CHAPMAN_USAGE_CODEX_URL="http://127.0.0.1:$port/codex/usage" \
        CHAPMAN_USAGE_QWEN_URL="http://127.0.0.1:$port/qwen" \
        python3 bin/chapman-usage
}

expire_liveness() {
    python3 - "$qwen_cache" <<'PY'
import json, pathlib, sys, time
pathlib.Path(sys.argv[1]).write_text(json.dumps({"checked_at": 0, "state": "active", "models": 23, "models_at": time.time()}))
PY
}

fixture_home
start_mock
since=$(date '+%Y-%m-%d %H:%M:%S')
sandbox start --tree --defaults

echo "== producer: openrouter cycle spend, codex api windows, qwen liveness"
produce
mapfile -t ids < <(usage_json '.sources[].id')
[[ ${#ids[@]} == 3 && ${ids[0]} == openrouter && ${ids[1]} == codex && ${ids[2]} == qwen-token-plan ]] || fail "sources are ${ids[*]}"
ok "three providers in order: ${ids[*]}"
assert_json '.sources[0].live.spend == 0.5' "openrouter spend is effective_budget.spend_usd, not the lifetime usage 5"
assert_json '.sources[0].live.remaining == 9.5 and .sources[0].live.limit == 10' "openrouter remaining 9.5 of the 10 limit"
assert_json '.sources[0].live.resets_at != null' "openrouter carries the cycle reset date"
assert_json '.sources[0].live.usage_daily == 0.2 and .sources[0].live.usage_weekly == 1.1 and .sources[0].live.usage_monthly == 3.4' "openrouter exposes daily, weekly and monthly spend"
assert_json '.sources[0].live.free_model_daily_requests.limit == 50' "openrouter exposes the free model daily requests"
assert_json '[.sources[1].live.windows[].id] == ["five_hour", "seven_day"]' "codex maps primary_window to five_hour and secondary_window to seven_day"
assert_json '.sources[1].live.windows[0].used == 0.42 and .sources[1].live.windows[1].used == 0.61' "codex used percent 42 and 61 become 0.42 and 0.61"
assert_json '.sources[1].live.windows[0].span_seconds == 18000 and .sources[1].live.windows[1].span_seconds == 604800' "codex keeps limit_window_seconds"
assert_json '.sources[1].live.windows[0].resets_at != null and .sources[1].live.plan == "plus"' "codex keeps reset_at and the plan"
assert_json '.sources[1].status == "ok"' "codex reports ok when the usage endpoint answers"
assert_json '.sources[2].kind == "gateway"' "qwen-token-plan is a gateway source"
assert_json '.sources[2].live.state == "active" and .sources[2].live.models == 23' "gateway: key active, 23 models from the listing"
assert_json '.sources[2].live | has("spend") or has("limit") or has("used") | not' "gateway carries no limit share at all"

echo "== user agent guard: the codex endpoint rejects clients without a real agent"
agent_status() {
    python3 - "$port" "$1" <<'PY'
import socket, sys
port, agent = int(sys.argv[1]), sys.argv[2]
lines = ["GET /codex/usage HTTP/1.1", f"Host: 127.0.0.1:{port}", "Connection: close"]
if agent != "none":
    lines.append("User-Agent: " + agent)
with socket.create_connection(("127.0.0.1", port), timeout=5) as sock:
    sock.sendall(("\r\n".join(lines) + "\r\n\r\n").encode())
    head = b""
    while b"\r\n" not in head:
        chunk = sock.recv(256)
        if not chunk:
            break
        head += chunk
print(head.split(b"\r\n", 1)[0].split(b" ")[1].decode())
PY
}
[[ $(agent_status none) == 403 ]] || fail "mock answered a request without a user agent"
[[ $(agent_status Python-urllib/3.13) == 403 ]] || fail "mock answered a Python-urllib agent"
[[ $(agent_status chapman-shell-usage/1.0) == 200 ]] || fail "mock rejected the producer agent"
ok "the mock answers 403 to a missing or Python-urllib agent and 200 to the producer agent"
[[ $(hits codex) -ge 1 ]] || fail "the producer never reached the codex usage endpoint"
[[ $(usage_json '.sources[1].live.windows[0].used') == 0.42 ]] || fail "codex came from the rollout, not the api"
ok "codex windows come from the api through the guarded agent (mock hits $(hits codex))"

echo "== codex unauthorized: last rollout values, explicit status, no silent ok"
set_mode unauthorized dead
expire_liveness
produce
assert_json '.sources[1].live.windows[0].used == 0.13 and .sources[1].live.windows[1].used == 0.31' "codex 401 falls back to the rollout rate limits: 13% and 31%"
assert_json '.sources[1].status == "unauthorized"' "codex 401 reports unauthorized instead of ok"
assert_json '.sources[1].live.plan == null' "the unauthorized reply carries no plan"
assert_json '.sources[2].live.state == "dead" and .sources[2].status == "key dead"' "qwen 401 marks the key dead"
assert_json '.sources[2].live.models == 23' "dead gateway keeps the cached model count"

echo "== qwen liveness throttle: 30 minutes, models for a day"
before=$(hits qwen)
set_mode ok active
produce
[[ $(hits qwen) == "$before" ]] || fail "the throttled run called the listing again ($before -> $(hits qwen))"
assert_json '.sources[2].live.state == "dead"' "a run inside the throttle window keeps the last liveness answer"
ok "second run inside 30 minutes reuses the liveness answer without a request"
expire_liveness
produce
[[ $(hits qwen) == "$((before + 1))" ]] || fail "an expired liveness stamp did not refetch ($before -> $(hits qwen))"
assert_json '.sources[2].live.state == "active"' "an expired liveness stamp refetches the models listing"
ok "an expired liveness stamp asks the listing again and revives the key"
set_mode unauthorized dead
python3 - "$qwen_cache" <<'PY'
import json, pathlib, sys, time
pathlib.Path(sys.argv[1]).write_text(json.dumps({"checked_at": 0, "state": "active", "models": 23, "models_at": time.time() - 172800}))
PY
produce
assert_json '.sources[2].live.state == "dead" and .sources[2].live.models == null' "a two day old model count is dropped when the listing is dead"
ok "the model count expires after a day instead of living forever"
expire_liveness
set_mode ok active
produce
assert_json '.sources[2].live.models == 23' "the model count comes back with a live listing"

echo "== store: rows of removed sources are pruned on write"
assert_json '([paths(..) | strings | select(. == "claude" or . == "opencode-go" or . == "course-1")] | length) == 0' "usage-days keeps no claude, opencode or course rows"
jq -e '.["2026-12-01"].codex != null' "$store" >/dev/null || fail "the codex row of the same day was dropped too"
ok "the seeded 2026-12-01 day kept codex and lost the three removed sources"

echo "== panel: three providers, gateway without a bar, gateway row in the overview"
ipc panel open usage >/dev/null
sleep 1.5
[[ $(ipc panel route) == usage ]] || fail "panel route $(ipc panel route)"
state=$(ipc usage state)
[[ $(jq -r '.providers | length' <<<"$state" | tr -dc 0-9) == 3 ]] || fail "panel providers $state"
[[ $(jq -r '.providers | join(",")' <<<"$state") == openrouter,codex,qwen-token-plan ]] || fail "panel providers $state"
[[ $(jq -r '.bars.openrouter' <<<"$state" | tr -dc 0-9) -gt 0 ]] || fail "openrouter rail has no bar: $state"
[[ $(jq -r '.bars.codex' <<<"$state" | tr -dc 0-9) -gt 0 ]] || fail "codex rail has no bar: $state"
[[ $(jq -r '.bars["qwen-token-plan"]' <<<"$state" | tr -dc 0-9) == 0 ]] || fail "gateway rail draws a bar: $state"
[[ $(jq -r '.gateway' <<<"$state") == active ]] || fail "gateway state $state"
[[ $(jq -r '.gatewayModels' <<<"$state" | tr -dc 0-9) == 23 ]] || fail "gateway models $state"
[[ $(jq -r '[.rows[] | select(.title == "Qwen token-plan")] | length' <<<"$state") == 1 ]] || fail "overview has no gateway row: $state"
[[ $(jq -r '.rows[] | select(.title == "Qwen token-plan") | .bar' <<<"$state") == false ]] || fail "the gateway overview row draws a bar: $state"
[[ $(jq -r '[.rows[] | select(.bar == false)] | length' <<<"$state") == 1 ]] || fail "only the gateway row may skip the bar: $state"
ok "rails: openrouter and codex with bars, qwen-token-plan without one; overview carries the gateway row without a bar"
frame panel-overview-live
ipc usage select codex >/dev/null
sleep 0.5
[[ $(ipc usage state | jq -r '.panel') == subscription ]] || fail "codex panel $(ipc usage state)"
frame panel-codex-live
ipc usage select qwen-token-plan >/dev/null
sleep 0.5
[[ $(ipc usage state | jq -r '.panel') == gateway ]] || fail "gateway panel $(ipc usage state)"
frame panel-gateway-live
ipc usage select openrouter >/dev/null
sleep 0.5
[[ $(ipc usage state | jq -r '.panel') == key ]] || fail "openrouter panel $(ipc usage state)"
frame panel-openrouter-live
pairs="overview-live:codex-live codex-live:gateway-live gateway-live:openrouter-live"
for pair in $pairs; do
    left=${pair%%:*}
    right=${pair##*:}
    moved=$(changed "panel-$left" "panel-$right" 320 20 1280 620)
    echo "   panel $left -> $right: ${moved}px"
    [[ $moved -gt 800 ]] || fail "panels $left and $right render the same (${moved}px)"
done
ok "each provider opens its own page: codex windows, gateway key card, openrouter cycle budget"
set_mode ok dead
expire_liveness
produce
sleep 0.8
ipc usage select qwen-token-plan >/dev/null
sleep 0.5
[[ $(ipc usage state | jq -r '.gateway') == dead ]] || fail "dead gateway state $(ipc usage state)"
[[ $(ipc usage state | jq -r '.status | join(",")') == "ok,ok,key dead" ]] || fail "dead gateway status $(ipc usage state)"
frame panel-gateway-dead
dead_changed=$(changed panel-gateway-live panel-gateway-dead 320 20 1280 620)
echo "   gateway active -> dead: ${dead_changed}px"
[[ $dead_changed -gt 400 ]] || fail "the dead gateway looks like the active one (${dead_changed}px)"
ok "a dead gateway changes its card and reports key dead"
set_mode unauthorized active
expire_liveness
produce
sleep 0.8
[[ $(ipc usage state | jq -r '.status | join(",")') == "ok,unauthorized,ok" ]] || fail "unauthorized codex status $(ipc usage state)"
ipc usage select codex >/dev/null
sleep 0.5
frame panel-codex-unauthorized
unauthorized_changed=$(changed panel-codex-live panel-codex-unauthorized 320 20 1280 620)
echo "   codex ok -> unauthorized: ${unauthorized_changed}px"
[[ $unauthorized_changed -gt 400 ]] || fail "the unauthorized codex looks like the signed-in one (${unauthorized_changed}px)"
ok "an unauthorized codex paints its warn chip instead of the reset countdown"
set_mode ok active
expire_liveness
produce
sleep 0.6

echo "== catalog demo surface: ok 22%, warn 78%, exhausted 100% with a dead gateway"
[[ $(jq -r '.surfaces.demo' catalog/limits/plugin.json) == "./demo.qml" ]] || fail "plugin.json declares no demo surface"
[[ $(jq -c '.surfaces.variants' catalog/limits/plugin.json) == '["ok","warn","exhausted"]' ]] || fail "plugin.json variants $(jq -c '.surfaces.variants' catalog/limits/plugin.json)"
grep -q 'gateway dead' catalog/limits/demo.qml || fail "the exhausted demo carries no gateway dead label"
ok "catalog/limits declares the demo surface, its three variants and the dead gateway label"
ipc modules install chapman/limits >/dev/null
for _ in $(seq 40); do
    [[ -d $runtime/home/.local/share/chapman-shell/modules/chapman-limits ]] && break
    sleep 0.2
done
[[ -d $runtime/home/.local/share/chapman-shell/modules/chapman-limits ]] || fail "the limits module did not install"
ipc catalog sheet chapman/limits 0 >/dev/null
for _ in $(seq 40); do
    [[ $(window_rect chapman-contact-sheet 2>/dev/null || true) != "" ]] && break
    sleep 0.2
done
sway '[title="^chapman-contact-sheet$"] floating enable, border none, resize set 1000 700, move position 0 0' >/dev/null
sleep 1.4
read -r sx0 sy0 sx1 sy1 <<<"$(window_rect chapman-contact-sheet)" || fail "the contact sheet window is not mapped"
[[ $sx1 -gt $sx0 && $sy1 -gt $sy0 ]] || fail "the contact sheet window has no rect"
frame catalog-limits-sheet
frame catalog-limits-sheet-again
margin=16
cell=58
gap=8
tile_gap=12
ok_left=$((sx0 + margin))
ok_right=$((ok_left + cell))
warn_left=$((ok_right + tile_gap))
warn_right=$((warn_left + 2 * (cell + gap) - gap))
full_left=$((warn_right + tile_gap))
full_right=$((full_left + 2 * (cell + gap) - gap))
accent=$(python3 "$frames" bars "$shots/catalog-limits-sheet.png" bright "$ok_left" "$sy0" "$ok_right" "$sy1")
warn_fill=$(python3 "$frames" bars "$shots/catalog-limits-sheet.png" red "$warn_left" "$sy0" "$warn_right" "$sy1")
full_fill=$(python3 "$frames" bars "$shots/catalog-limits-sheet.png" red "$full_left" "$sy0" "$full_right" "$sy1")
gateway_track=$(jq -c '[.[] | select(.width >= 20)]' <<<"$(python3 "$frames" bars "$shots/catalog-limits-sheet.png" track "$full_left" "$sy0" "$full_right" "$sy1")")
accent_width=$(jq -r '[.[] | select(.width >= 6 and .width <= 26 and (.y1 - .y0) >= 4) | .width] | max // 0' <<<"$accent")
warn_width=$(jq -r '.[0].width // 0' <<<"$warn_fill")
full_width=$(jq -r '.[0].width // 0' <<<"$full_fill")
track_width=$(jq -r '.[0].width // 0' <<<"$gateway_track")
# the bar track runs from one tile margin to the other, so a tile's inner width follows from
# its box and the margin the exhausted tile shows next to its full track
track_margin=$(( (full_right - full_left - track_width) / 2 ))
ok_track=$(( (ok_right - ok_left) - 2 * track_margin ))
warn_track=$(( (warn_right - warn_left) - 2 * track_margin ))
accent_share=$(( accent_width * 100 / ok_track ))
warn_share=$(( warn_width * 100 / warn_track ))
full_share=$(( full_width * 100 / warn_track ))
echo "   ok ${accent_width}px of ${ok_track}px (${accent_share}%), warn ${warn_width}px of ${warn_track}px (${warn_share}%), exhausted ${full_width}px of ${warn_track}px (${full_share}%), gateway track ${track_width}px"
[[ $accent_share -ge 15 && $accent_share -le 30 ]] || fail "the ok tile paints ${accent_share}% of its track, the demo asks for 22%: $accent"
[[ $(jq -r 'length' <<<"$warn_fill") == 1 ]] || fail "the warn tile does not paint exactly one warning bar: $warn_fill"
[[ $warn_width -ge 80 && $warn_width -le 96 ]] || fail "the 78% warning bar is ${warn_width}px: $warn_fill"
[[ $warn_share -ge 74 && $warn_share -le 84 ]] || fail "the warn tile paints ${warn_share}% of its track, the demo asks for 78%: $warn_fill"
[[ $(jq -r 'length' <<<"$full_fill") == 1 ]] || fail "the exhausted tile does not paint exactly one 100% bar: $full_fill"
[[ $full_width -ge 105 ]] || fail "the 100% warning bar is only ${full_width}px: $full_fill"
[[ $full_share -ge 96 ]] || fail "the exhausted tile paints ${full_share}% of its track, the demo asks for 100%: $full_fill"
[[ $full_width -gt $((warn_width + 15)) ]] || fail "the 22%, 78% and 100% bars do not spread apart (${accent_width}, ${warn_width} and ${full_width}px)"
[[ $(jq -r 'length' <<<"$gateway_track") == 1 ]] || fail "the exhausted tile has no bare gateway track: $gateway_track"
[[ $track_width -ge 105 ]] || fail "the gateway track is only ${track_width}px: $gateway_track"
[[ $(jq -r --argjson fill "$full_fill" '[.[] | select(.y0 <= ($fill[0].y1) and .y1 >= ($fill[0].y0))] | length' <<<"$gateway_track") == 0 ]] || fail "the gateway row is filled, it shares rows with the 100% bar"
ok "sheet: ok paints ${accent_share}% of its track, warn ${warn_share}%, exhausted ${full_share}% (${accent_width}, ${warn_width} and ${full_width}px), and the ${track_width}px gateway row has a track with no fill"
[[ $(changed catalog-limits-sheet catalog-limits-sheet-again "$ok_left" "$sy0" "$full_right" "$sy1") -lt 40 ]] || fail "the demo sheet is not stable across two snapshots"
ok "the demo sheet holds still across two snapshots of the same state"

echo "== demo fixtures: 22, 78 and 100 percent, gateway dead when exhausted"
demo_share() {
    ipc usage demo "$1" | jq -r '[(.sources | length), (.sources[1].live.windows[0].used * 100 | round), (.sources[0].live.spend / .sources[0].live.limit * 100 | round), .sources[2].live.state] | @tsv'
}
[[ $(demo_share ok) == $'3\t22\t22\tactive' ]] || fail "ok demo $(demo_share ok)"
[[ $(demo_share warn) == $'3\t78\t78\tactive' ]] || fail "warn demo $(demo_share warn)"
[[ $(demo_share exhausted) == $'3\t100\t100\tdead' ]] || fail "exhausted demo $(demo_share exhausted)"
ok "demo fixtures carry three providers at 22, 78 and 100 percent, the gateway turns dead when exhausted"

for file in bin/chapman-usage shell/services/Usage.qml shell/modules/usage/*.qml shell/modules/home/HomeUsage.qml shell/modules/home/system/LimitsTile.qml catalog/limits/*.qml; do
    if grep -Eiq "claude|opencode|litellm|course-1|course-2|anthropic" "$file"; then fail "$file still names a provider that was removed"; fi
done
ok "no limits file names claude, opencode, litellm or the course keys any more"

echo "== journal: no qml errors while the limits surfaces were open"
log=$(journalctl --user -u "chapman-sandbox-$CHAPMAN_SANDBOX_ID.service" --since "$since" --no-pager)
if grep -E "ReferenceError|TypeError|is not defined|Cannot read|Unable to assign|Cannot assign to non-existent property|[Dd]emo\\.js|Usage(Gateway|Key|Page|Subscription)|HomeUsage|LimitsTile|demo surface" <<<"$log"; then fail "qml errors in the journal"; fi
ok "no qml errors from the limits files"

stop
mock=""
left=$(qs list --all 2>/dev/null | grep -c "chapman-sandbox-$CHAPMAN_SANDBOX_ID" || true)
[[ $left == 0 ]] || fail "$left sandbox instances left after stop"
ok "sandbox stopped, no instance from this loop is left"
echo "SUMMARY ok=$count"