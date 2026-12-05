#!/usr/bin/env bash
set -euo pipefail

# Provider base URLs can be replaced with CHAPMAN_USAGE_OPENROUTER_URL, CHAPMAN_USAGE_CODEX_URL and
# CHAPMAN_USAGE_QWEN_URL. They exist for tests only: production runs bin/chapman-usage without them
# and talks to the real OpenRouter, Codex and Qwen hosts.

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
longest_run() { python3 "$frames" run "$shots/$1.png" "$2" "$3" "$4" "${5:-12}"; }
usage_json() { jq -r "$1" "$runtime/chapman-usage.json"; }
assert_json() { jq -e "$1" "$runtime/chapman-usage.json" >/dev/null || fail "$2"; ok "$2"; }

fixture_home() {
    mkdir -p "$work/home/.secrets/llm" "$work/home/.codex/sessions/2026/12/05"
    printf 'test-openrouter\n' > "$work/home/.secrets/llm/openrouter.key"
    printf 'test-qwen\n' > "$work/home/.secrets/llm/qwen-token-plan.key"
    printf 'test-course\n' > "$work/home/.secrets/llm/course-1.key"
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

use_demo() {
    ipc usage demo "$1" > "$runtime/chapman-usage.json"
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
assert_json '.sources[2].kind == "gateway"' "qwen-token-plan is a gateway source"
assert_json '.sources[2].live.state == "active" and .sources[2].live.models == 23' "gateway: key active, 23 models from the listing"
assert_json '.sources[2].live | has("spend") or has("limit") or has("used") | not' "gateway carries no limit share at all"

set_mode unauthorized dead
produce
assert_json '.sources[1].live.windows[0].used == 0.13 and .sources[1].live.windows[1].used == 0.31' "codex 401 falls back to the rollout rate limits: 13% and 31%"
assert_json '.sources[1].status == "ok"' "codex fallback still reports ok"
assert_json '.sources[2].live.state == "dead" and .sources[2].status == "key dead"' "qwen 401 marks the key dead"
assert_json '.sources[2].live.models == 23' "dead gateway keeps the cached model count"

set_mode ok active
produce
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
ok "rails: openrouter and codex with bars, qwen-token-plan without one, key active, 23 models"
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
ok "each provider opens its own page: codex windows, gateway key card, openrouter cycle budget"

echo "== demo variants: ok 22%, warn 78%, exhausted 100% with a dead gateway"
use_demo ok
ipc usage select qwen-token-plan >/dev/null
frame demo-ok-gateway
use_demo warn
ipc usage select codex >/dev/null
frame demo-warn-codex
ipc usage select openrouter >/dev/null
frame demo-warn-openrouter
ipc usage select qwen-token-plan >/dev/null
frame demo-warn-gateway
use_demo exhausted
ipc usage select openrouter >/dev/null
frame demo-exhausted-openrouter
frame demo-exhausted-openrouter-again
stable=$(changed demo-exhausted-openrouter demo-exhausted-openrouter-again 320 20 1280 620)
ok_warn=$(changed demo-ok-gateway demo-warn-gateway 320 20 1280 620)
warn_exhausted=$(changed demo-warn-openrouter demo-exhausted-openrouter 320 20 1280 620)
gateway_codex=$(changed demo-warn-gateway demo-warn-codex 320 20 1280 620)
echo "   changed pixels: same ${stable}, ok-warn ${ok_warn}, warn-exhausted ${warn_exhausted}, gateway-codex ${gateway_codex}"
[[ $stable -lt 300 ]] || fail "the same demo variant is not stable (${stable}px)"
ok "the same demo variant renders a stable frame"
[[ $ok_warn -gt 800 ]] || fail "ok and warn demo frames look the same (${ok_warn}px)"
[[ $warn_exhausted -gt 800 ]] || fail "warn and exhausted demo frames look the same (${warn_exhausted}px)"
ok "demo fixtures drive different limit states on screen"
[[ $gateway_codex -gt 800 ]] || fail "gateway and codex pages look the same (${gateway_codex}px)"
ok "the gateway page is its own surface, not a copy of the codex page"
warn_run=$(longest_run demo-warn-openrouter 143 180 255)
gateway_run=$(longest_run demo-warn-gateway 111 211 232)
echo "   openrouter tint run ${warn_run}px, gateway tint run ${gateway_run}px"
[[ $warn_run -gt 120 ]] || fail "openrouter bar is missing on screen (${warn_run}px)"
[[ $gateway_run -lt 60 ]] || fail "gateway paints a bar (${gateway_run}px)"
ok "openrouter paints a wide bar, the gateway paints none"

echo "== catalog: the limits preview follows the demo fixtures"
ipc catalog open home >/dev/null
sleep 1.2
use_demo ok
frame catalog-ok
use_demo warn
frame catalog-warn
use_demo exhausted
frame catalog-exhausted
frame catalog-exhausted-again
[[ $(changed catalog-exhausted catalog-exhausted-again 482 140 956 800) -lt 300 ]] || fail "catalog frame is not stable"
catalog_ok_warn=$(changed catalog-ok catalog-warn 482 140 956 800)
catalog_warn_exhausted=$(changed catalog-warn catalog-exhausted 482 140 956 800)
echo "   changed pixels in the catalog window: ok-warn ${catalog_ok_warn}, warn-exhausted ${catalog_warn_exhausted}"
[[ $catalog_ok_warn -gt 400 ]] || fail "catalog does not render the ok and warn demos differently (${catalog_ok_warn}px)"
[[ $catalog_warn_exhausted -gt 400 ]] || fail "catalog does not render the warn and exhausted demos differently (${catalog_warn_exhausted}px)"
ok "the catalog preview renders the ok, warn and exhausted limits demos"
ipc catalog toggle home >/dev/null

echo "== demo fixtures: 22, 78 and 100 percent, gateway dead when exhausted"
demo_share() {
    ipc usage demo "$1" | jq -r '[(.sources | length), (.sources[1].live.windows[0].used * 100 | round), (.sources[0].live.spend / .sources[0].live.limit * 100 | round), .sources[2].live.state] | @tsv'
}
[[ $(demo_share ok) == $'3\t22\t22\tactive' ]] || fail "ok demo $(demo_share ok)"
[[ $(demo_share warn) == $'3\t78\t78\tactive' ]] || fail "warn demo $(demo_share warn)"
[[ $(demo_share exhausted) == $'3\t100\t100\tdead' ]] || fail "exhausted demo $(demo_share exhausted)"
ok "demo fixtures carry three providers at 22, 78 and 100 percent, the gateway turns dead when exhausted"

for file in bin/chapman-usage shell/services/Usage.qml shell/modules/usage/*.qml shell/modules/home/HomeUsage.qml shell/modules/home/system/LimitsTile.qml; do
    if grep -Eiq "claude|opencode|litellm|course-1|course-2|anthropic" "$file"; then fail "$file still names a provider that was removed"; fi
done
ok "no limits file names claude, opencode, litellm or the course keys any more"

echo "== journal: no qml errors while the limits surfaces were open"
log=$(journalctl --user -u "chapman-sandbox-$CHAPMAN_SANDBOX_ID.service" --since "$since" --no-pager)
if grep -E "ReferenceError|TypeError|is not defined|Cannot read|Unable to assign|Cannot assign to non-existent property|[Dd]emo\.js|Usage(Gateway|Key|Page|Subscription)|HomeUsage|LimitsTile" <<<"$log"; then fail "qml errors in the journal"; fi
ok "no qml errors from the limits files"

stop
mock=""
left=$(qs list --all 2>/dev/null | grep -c "chapman-sandbox-$CHAPMAN_SANDBOX_ID" || true)
[[ $left == 0 ]] || fail "$left sandbox instances left after stop"
ok "sandbox stopped, no instance from this loop is left"
echo "SUMMARY ok=$count"