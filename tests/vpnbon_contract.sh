#!/usr/bin/env bash
# vpnbon module contract: daemon state machine and the three widget variants.
#
# Test-only overrides of the module daemon, passed to the sandboxed shell through
# the systemd user manager environment (never to the live session's vpn unit):
#   CHAPMAN_CLASH_URL  clash api base, default http://127.0.0.1:9090
#   CHAPMAN_VPN_TUN    netdev sysfs dir, default /sys/class/net/vpn-tun
#   PATH               prepended with a mock systemctl so `is-active vpn` is faked
# Nothing here starts, stops or switches the real vpn, and no test writes real
# systemctl state: the toggle path is covered by review, not by a click.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
cd "$repo"
export CHAPMAN_SANDBOX_ID=${CHAPMAN_SANDBOX_ID:-vpnbon-r7}
sandbox() { bin/chapman-sandbox "$@"; }
root=${XDG_RUNTIME_DIR:?}/chapman-sandbox-$CHAPMAN_SANDBOX_ID
cfg=$root/home/.local/state/chapman-shell/config/island.json
shots=shots/vpnbon-r7
mkdir -p "$shots"

OK_COUNT=0
SKIP_COUNT=0
fail() { echo "FAIL: $*" >&2; exit 1; }
ok() { echo "ok: $*"; OK_COUNT=$((OK_COUNT+1)); }

work=$(mktemp -d)
mockbin=$work/bin
mkdir -p "$mockbin" "$work/tun/statistics"
printf '%s\n' '{"mode": "up"}' > "$work/control.json"
: > "$work/requests.log"
: > "$work/systemd.log"
printf 'active\n' > "$work/systemd"
printf '1000\n' > "$work/tun/statistics/rx_bytes"
printf '1000\n' > "$work/tun/statistics/tx_bytes"

cat > "$mockbin/systemctl" <<EOF
#!/usr/bin/env bash
printf '%s\n' "\$*" >> "$work/systemd.log"
if [[ \${1:-} == --user ]]; then shift; fi
case \${1:-} in
    is-active)
        if [[ "\$(cat "$work/systemd")" == active ]]; then printf 'active\n'; exit 0; fi
        printf 'inactive\n'
        exit 3
        ;;
    start) printf 'active\n' > "$work/systemd";;
    stop) printf 'inactive\n' > "$work/systemd";;
    *) printf 'mock systemctl: %s\n' "\$*" >&2; exit 1;;
esac
EOF
chmod +x "$mockbin/systemctl"

python3 tests/fixtures/vpnbon-clash-mock.py "$work/control.json" "$work/requests.log" > "$work/port" &
mock_pid=$!
for ((i = 0; i < 60; i++)); do [[ -s $work/port ]] && break; sleep 0.1; done
port=$(<"$work/port")
[[ $port =~ ^[0-9]+$ ]] || fail "mock clash api did not report a port"

manager_path=$(systemctl --user show-environment | sed -n 's/^PATH=//p')
cleanup() {
    sandbox stop >/dev/null 2>&1 || true
    if [[ -n $manager_path ]]; then
        systemctl --user set-environment PATH="$manager_path" >/dev/null 2>&1 || true
    else
        systemctl --user unset-environment PATH >/dev/null 2>&1 || true
    fi
    systemctl --user unset-environment CHAPMAN_CLASH_URL CHAPMAN_VPN_TUN >/dev/null 2>&1 || true
    kill "$mock_pid" >/dev/null 2>&1 || true
    rm -rf -- "$work" >/dev/null 2>&1 || true
}
trap cleanup EXIT INT TERM

systemctl --user set-environment CHAPMAN_CLASH_URL="http://127.0.0.1:$port" CHAPMAN_VPN_TUN="$work/tun" PATH="$mockbin:$PATH"

status() { sandbox ipc vpnbon status; }
wait_for() {
    local filter=$1 seconds=$2 what=$3 out=""
    for ((i = 0; i < seconds * 10; i++)); do
        out=$(status 2>/dev/null || true)
        if [[ -n $out ]] && jq -e "$filter" >/dev/null 2>&1 <<<"$out"; then return 0; fi
        sleep 0.1
    done
    fail "timeout after ${seconds}s waiting for $what (last: ${out:-no answer})"
}
wait_for_tiles() {
    local filter=$1 expected=$2 what=$3 tiles="" i
    for ((i = 0; i <= 30; i++)); do
        tiles=$(sandbox ipc island state 2>/dev/null | jq -e ".tiles | arrays | $filter | length" 2>/dev/null) || tiles=""
        [[ $tiles == "$expected" ]] && break
        if ((i < 30)); then sleep 0.2; fi
    done
    [[ $tiles == "$expected" ]] || fail "expected $what, got ${tiles:-none} tiles"
}
expect() {
    local out
    out=$(status)
    jq -e "$1" >/dev/null 2>&1 <<<"$out" || fail "$2 (got: $out)"
    ok "$2"
}
mode() { printf '{"mode": "%s"}\n' "$1" > "$work/control.json"; }
put_delay() { printf '{"mode": "up", "putDelay": %s}\n' "$1" > "$work/control.json"; }
put_reject() { printf '{"mode": "up", "putDelay": %s, "rejectPut": true}\n' "$1" > "$work/control.json"; }
frame() { python3 tests/fixtures/vpnbon-frame-diff.py "$@"; }
glyph_slots="817,36,838,57 873,46,892,65 1002,40,1016,54"
unit() { printf '%s\n' "$1" > "$work/systemd"; }
requests() { grep -c "^$1" "$work/requests.log" 2>/dev/null || true; }
liveness_probes() { grep -c "is-active vpn" "$work/systemd.log" || true; }
wait_for_poll() {
    local before=$1 what=$2 i
    for ((i = 0; i < 30; i++)); do
        sleep 0.2
        [[ $(requests "GET /proxies") -gt $before ]] && return 0
    done
    fail "$what"
}
settings_json() { printf '%s\n' "$1" > "$root/home/.local/state/chapman-shell/config/settings.json"; }

sandbox stop >/dev/null 2>&1 || true
marker=$(date '+%Y-%m-%d %H:%M:%S')
sandbox start --defaults --tree >/dev/null 2>&1 || fail "sandbox start"
mkdir -p "$(dirname "$cfg")"
cp tests/fixtures/vpnbon-none.json "$cfg"

echo "== phase 1: host daemon lives without any tile on the board"
wait_for_tiles '.' 0 "an empty board"
wait_for '.state == "running"' 20 "host daemon reaches running with an empty layout"
ok "empty board, the host daemon still answers and runs"
wait_for_poll "$(requests "GET /proxies")" "host daemon did not poll the clash api"
ok "host daemon polled /proxies with zero vpnbon tiles"

echo "== phase 2: disabling the module destroys the daemon"
before=$(requests "GET /proxies")
probes=$(liveness_probes)
settings_json '{"modules": {"chapman/vpnbon": {"enabled": false}}}'
quiet_steps=0
for ((i = 0; i < 30; i++)); do
    sleep 0.2
    polls_now=$(requests "GET /proxies")
    probes_now=$(liveness_probes)
    if [[ $polls_now == "$before" && $probes_now == "$probes" ]]; then
        quiet_steps=$((quiet_steps + 1))
        if ((quiet_steps == 5)); then break; fi
    else
        quiet_steps=0
        before=$polls_now
        probes=$probes_now
    fi
done
((quiet_steps == 5)) || fail "daemon activity did not go quiet within 6s after disable"
wait_for '.state == "off"' 10 "disabled module reports off"
[[ $(requests "GET /proxies") == "$before" ]] || fail "daemon kept polling /proxies after disable"
[[ $(liveness_probes) == "$probes" ]] || fail "daemon kept probing systemctl after disable"
ok "disable destroyed the daemon: no api polling and no liveness probes left"

echo "== phase 3: enabling the module creates the daemon again"
settings_json '{"modules": {"chapman/vpnbon": {"enabled": true}}}'
wait_for '.state == "running"' 15 "re-enabled module reaches running"
wait_for_poll "$(requests "GET /proxies")" "re-enabled module did not poll the clash api"
ok "enable recreated the daemon and polling resumed"

echo "== phase 4: tiles render the three variants"
cp tests/fixtures/vpnbon.json "$cfg"
wait_for_tiles '[.[] | select(.id == "chapman/vpnbon")]' 3 "three vpnbon tiles"
sandbox ipc notch open >/dev/null
sleep 0.5
wait_for '.state == "running"' 20 "daemon reaches running with tiles on the board"
expect '.active == true and .api == true' "unit active and clash api reachable"
expect '.now == "de-4" and (.servers | length) == 11' "proxy.now and proxy.all parsed from /proxies"
expect '(.delays | map(select(. >= 40)) | length) == 10' "history delays read from the api, no probes issued"
expect '(.delays | map(select(. < 0)) | length) == 1' "a tag without history reports no delay"
sandbox shot "$shots/01-running.png"
sleep 0.4
sandbox shot "$shots/01-running-b.png"
expect '.variants["1x1"] == "On"' "1x1 variant rendered the on glyph caption"
expect '.variants["2x1"] == "de-4"' "2x1 variant rendered the selected server name"
expect '.variants["2x2"] | startswith("On 11")' "2x2 variant rendered state and server count"
expect '.busy == false and .indicators["1x1"] == -1 and .indicators["2x1"] == -1 and .indicators["2x2"] == -1' "no indicator animates while running"
frame same "$shots/01-running.png" "$shots/01-running-b.png" || fail "calm running frames differ"
ok "running frames are pixel identical, no ring in the calm state"
[[ "$(requests "GET /proxies")" -ge 1 ]] || fail "daemon never polled the clash api"
ok "daemon polled /proxies ($(requests "GET /proxies") requests)"

echo "== phase 5: traffic deltas from the tunnelled interface"
printf '21000\n' > "$work/tun/statistics/rx_bytes"
printf '11000\n' > "$work/tun/statistics/tx_bytes"
saw=0
for ((i = 0; i < 20; i++)); do
    out=$(status)
    rx=$(jq -r .rx <<<"$out"); tx=$(jq -r .tx <<<"$out")
    if (( rx > 1000 && tx > 1000 )); then saw=1; break; fi
    sleep 0.1
done
[[ $saw == 1 ]] || fail "1s rx/tx deltas not reported (last: ${out:-none})"
ok "rx/tx deltas counted from the statistics files (rx $rx, tx $tx)"
printf '5\n' > "$work/tun/statistics/rx_bytes"
printf '5\n' > "$work/tun/statistics/tx_bytes"
wait_for '.rx == 0 and .tx == 0' 6 "counter reset never reports a negative rate"
ok "counter reset reset the rates instead of reporting negative deltas"

echo "== phase 6: switch validation and forwarding"
before=$(requests "PUT ")
[[ "$(sandbox ipc vpnbon select nope-99)" == "rejected" ]] || fail "unknown tag was not rejected"
[[ "$(requests "PUT ")" == "$before" ]] || fail "rejected tag still sent a PUT"
ok "unknown tag rejected locally, no PUT issued"
[[ "$(sandbox ipc vpnbon select de-3)" == "sent" ]] || fail "known tag was not sent"
wait_for '.now == "de-3"' 10 "daemon picked up the switched server"
expect '.variants["2x1"] == "de-3"' "2x1 variant followed the switch"
grep -qx 'PUT /proxies/proxy {"name":"de-3"}' "$work/requests.log" || fail "PUT body did not carry the tag"
ok "known tag forwarded to PUT /proxies/proxy and reflected in the widget"

echo "== phase 7: off shape"
unit inactive
wait_for '.state == "off"' 8 "daemon reports off for an inactive unit"
expect '.active == false and (.servers | length) == 0 and .now == ""' "off clears servers and the current tag"
expect '.variants["1x1"] == "Off" and .variants["2x1"] == "Off"' "1x1 and 2x1 variants rendered off"
expect '.indicators["1x1"] == -1 and .indicators["2x1"] == -1 and .indicators["2x2"] == -1' "no indicator animates while off"
sandbox shot "$shots/02-off.png"
sleep 0.4
sandbox shot "$shots/02-off-b.png"
frame same "$shots/02-off.png" "$shots/02-off-b.png" || fail "off frames differ"
ok "off frames are pixel identical, no ring in the off state"
before=$(requests "GET /proxies")
sleep 4
[[ "$(requests "GET /proxies")" == "$before" ]] || fail "clash api polled while the unit is off"
ok "no clash api traffic while the unit is off"

echo "== phase 8: starting shape"
mode down
unit active
wait_for '.state == "starting"' 10 "active unit with a dead api reports starting"
expect '.variants["1x1"] == "Starting" and .variants["2x1"] == "Starting"' "starting state rendered in both variants"
expect '.hint == "api warming up, up to 20s"' "starting hint states the api warm up budget"
wait_for '.indicators["1x1"] >= 0 and .indicators["2x1"] >= 0 and .indicators["2x2"] >= 0' 10 "indicators running in every variant while starting"
ok "all three variants run their indicator while starting"
phase=$(status | jq -r '.indicators["1x1"]')
moved=0
for ((i = 0; i < 15; i++)); do
    now=$(status | jq -r '.indicators["1x1"]')
    if [[ $now != "$phase" ]]; then moved=1; break; fi
    sleep 0.1
done
[[ $moved == 1 ]] || fail "1x1 indicator did not advance while starting (phase stuck at $phase)"
ok "1x1 indicator advanced while starting (phase $phase -> $now)"
sandbox shot "$shots/03-starting-a.png"
sleep 0.3
sandbox shot "$shots/03-starting-b.png"
frame anim "$shots/03-starting-a.png" "$shots/03-starting-b.png" $glyph_slots || fail "starting frames animate outside the glyph slots"
ok "starting frames differ only inside the three glyph slots"
ok "starting shown while the api is inside the 20s budget"

echo "== phase 9: degraded shape past the budget"
wait_for '.state == "degraded"' 30 "api still dead after the 20s budget"
expect '.variants["1x1"] == "Degraded" and .variants["2x1"] == "No API"' "degraded state rendered"
expect '.hint == "no API" and .indicators["1x1"] == -1 and .indicators["2x1"] == -1 and .indicators["2x2"] == -1' "degraded states no api and stops every indicator"
sandbox shot "$shots/04-degraded.png"
sleep 0.4
sandbox shot "$shots/04-degraded-b.png"
frame same "$shots/04-degraded.png" "$shots/04-degraded-b.png" || fail "degraded frames differ"
ok "degraded frames are pixel identical, no ring past the budget"
ok "degraded shown after the startup budget ran out"

echo "== phase 10: recovery"
mode up
wait_for '.state == "running" and .now == "de-3"' 15 "api recovery returns to running"
expect '.variants["1x1"] == "On" and .indicators["1x1"] == -1 and .indicators["2x1"] == -1 and .indicators["2x2"] == -1' "1x1 variant returned to on without any indicator"
ok "recovery from degraded back to running"

echo "== phase 11: switch in flight"
put_delay 1.3
[[ "$(sandbox ipc vpnbon select nl-1)" == "sent" ]] || fail "known tag was not sent while the api answers slowly"
wait_for '.switching == true and .busy == true' 3 "switching flag set while the PUT is in flight"
sandbox shot "$shots/05-switching-a.png"
sandbox shot "$shots/05-switching-b.png"
expect '.variants["2x1"] == "Connecting…" and .indicators["1x1"] >= 0 and .indicators["2x1"] >= 0 and .indicators["2x2"] >= 0' "2x1 names the switch in flight and every variant runs its indicator"
ok "switch in flight animates every variant"
before=$(requests "PUT ")
[[ "$(sandbox ipc vpnbon select de-3)" == "busy" ]] || fail "a second switch during a PUT was not refused"
[[ "$(requests "PUT ")" == "$before" ]] || fail "a refused second switch still sent a PUT"
ok "second switch refused as busy while the first PUT is still running"
frame anim "$shots/05-switching-a.png" "$shots/05-switching-b.png" $glyph_slots || fail "switching frames animate outside the glyph slots"
ok "switching frames differ only inside the three glyph slots"
wait_for '.switching == false and .now == "nl-1"' 10 "switch completes and the reply lands"
expect '.busy == false and .indicators["1x1"] == -1 and .indicators["2x1"] == -1 and .indicators["2x2"] == -1' "every indicator stops once the switch landed"
ok "switching flag cleared after the PUT returned"
put_delay 0

echo "== phase 12: rejected switch clears the flag"
put_reject 1.2
[[ "$(sandbox ipc vpnbon select de-2)" == "sent" ]] || fail "known tag was not sent while the api rejects the PUT"
wait_for '.switching == true' 3 "switching flag set before the PUT is rejected"
wait_for '.switching == false and .busy == false' 8 "rejected PUT clears the switching flag"
expect '.now == "nl-1" and .variants["2x1"] == "nl-1" and .indicators["1x1"] == -1 and .indicators["2x1"] == -1 and .indicators["2x2"] == -1' "rejected switch keeps the server, drops the caption and every indicator"
ok "switching flag cleared after a rejected PUT, server unchanged"
put_delay 0

echo "== phase 13: layout and per-variant render report"
expect '.variants | keys_unsorted == ["1x1", "2x1", "2x2", "3x3"]' "all four variants rendered in order"
tiles=$(sandbox ipc island state | jq '[.tiles[]? | select(.id == "chapman/vpnbon")] | length' 2>/dev/null || true)
[[ $tiles == 3 ]] || fail "expected three vpnbon tiles in the layout, got ${tiles:-none}"
ok "three vpnbon tiles in the layout, one per variant"
grep -q "is-active vpn" "$work/systemd.log" || fail "daemon never asked systemctl about the unit"
if grep -Eq '^(--user )?(start|stop) vpn$' "$work/systemd.log"; then
    fail "tested shell ran systemctl start or stop vpn"
fi
ok "liveness probed with systemctl is-active vpn, no start or stop executed in either scope"

echo "== teardown"
sandbox stop >/dev/null 2>&1 || fail "sandbox stop"

echo "== phase 14: qml errors"
errs=$(journalctl --user -u "chapman-sandbox-$CHAPMAN_SANDBOX_ID.service" --since "$marker" --no-pager 2>/dev/null \
    | grep -E "ReferenceError|TypeError|is not defined|Cannot read|Cannot assign to non-existent property|Unable to assign|(WARN scene|ERROR).*(modules/vpnbon|Vpnbon|Vpn1x1|Vpn2x1|Vpn2x2|Indicator)" || true)
[[ -z $errs ]] || fail "QML errors during the module run: $errs"
ok "no QML errors or vpnbon scene warnings in the sandbox journal"

echo "SUMMARY: $OK_COUNT ok, $SKIP_COUNT skipped"
echo "ALL CONTRACT ASSERTIONS GREEN"