#!/usr/bin/env bash
# ipad / vpn / layout contract: the personal ipad module big variants, the layout
# preset tiles and the vpnbon square/cube split, all inside the headless sandbox.
#
# The ipad CLI and systemctl are mocked through the systemd user manager environment,
# so nothing here starts, stops or reconfigures the real second screen, sunshine or
# vpn. Layout selection runs through the widget's fixture hook (niri is absent in the
# sandbox, the same service simulation the lid widget test uses). Demo fixtures are
# checked for independence from the live mock state.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
cd "$repo"
export CHAPMAN_SANDBOX_ID=${CHAPMAN_SANDBOX_ID:-ipad-vpn-layout}
sandbox() { bin/chapman-sandbox "$@"; }
root=${XDG_RUNTIME_DIR:?}/chapman-sandbox-$CHAPMAN_SANDBOX_ID
cfg=$root/home/.local/state/chapman-shell/config/island.json
user_modules=$root/home/.local/share/chapman-shell/modules
unit=chapman-sandbox-$CHAPMAN_SANDBOX_ID.service
shots=shots/ipad-vpn-layout-r17
mkdir -p "$shots"

OK_COUNT=0
SKIP_COUNT=0
fail() { echo "FAIL: $*" >&2; exit 1; }
ok() { echo "ok: $*"; OK_COUNT=$((OK_COUNT+1)); }
msg() { SWAYSOCK=$(echo "$root"/sway-ipc.*.sock) "$root/msg" "$@"; }
ipad_status() { sandbox ipc ipad status; }
vpn_status() { sandbox ipc vpnbon status; }
layout_state() { sandbox ipc ipadVpnLayout state; }
await() {
    local fn=$1 filter=$2 seconds=$3 what=$4 out=""
    for ((i = 0; i < seconds * 10; i++)); do
        out=$($fn 2>/dev/null || true)
        if [[ -n $out ]] && jq -e "$filter" >/dev/null 2>&1 <<<"$out"; then return 0; fi
        sleep 0.1
    done
    fail "timeout after ${seconds}s waiting for $what (last: ${out:-no answer})"
}
expect() {
    local fn=$1 filter=$2 what=$3 out
    out=$($fn)
    jq -e "$filter" >/dev/null 2>&1 <<<"$out" || fail "$what (got: $out)"
    ok "$what"
}
window_origin() {
    msg -t get_tree | jq -er --arg title "$1" 'first(.. | objects | select(.name == $title and .pid != null)) | [.rect.x + .window_rect.x, .rect.y + .window_rect.y] | @tsv'
}
board_origin() {
    python3 - "$cfg" <<'PY'
import json, sys
home = json.load(open(sys.argv[1]))["home"]
cell = home.get("cell") or {}
cw, ch = cell.get("width", 58), cell.get("height", 46)
gap = home.get("gap", 8)
width = home["columns"] * cw + (home["columns"] - 1) * gap
print(int((1920 - width) / 2), 33)
PY
}
region_ink() {
    python3 - "$@" <<'PY'
import subprocess, sys
path, left, top, width, height, threshold = sys.argv[1], *[int(value) for value in sys.argv[2:7]]
raw = subprocess.check_output(["ffmpeg", "-v", "error", "-i", path, "-f", "rawvideo",
                               "-pix_fmt", "rgb24", "-threads", "1", "-"])
count = 0
for row in range(top, top + height):
    line = raw[(row * 1920 + left) * 3:(row * 1920 + left + width) * 3]
    for index in range(0, len(line), 3):
        if line[index] > threshold and line[index + 1] > threshold and line[index + 2] > threshold:
            count += 1
print(count)
PY
}
ink_bands() {
    python3 - "$@" <<'PY'
import subprocess, sys
path, left, top, width, height, mincount, threshold = sys.argv[1], *[int(value) for value in sys.argv[2:8]]
raw = subprocess.check_output(["ffmpeg", "-v", "error", "-i", path, "-f", "rawvideo",
                               "-pix_fmt", "rgb24", "-threads", "1", "-"])
bands = 0
inside = False
for row in range(top, top + height):
    line = raw[(row * 1920 + left) * 3:(row * 1920 + left + width) * 3]
    ink = sum(1 for index in range(0, len(line), 3)
              if line[index] > threshold and line[index + 1] > threshold and line[index + 2] > threshold) >= mincount
    if ink and not inside:
        bands += 1
    inside = ink
print(bands)
PY
}
pixel() {
    python3 -c '
import sys, zlib, struct
path, x, y = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
data = open(path, "rb").read()
pos = 8; width = height = None; idat = b""
while pos < len(data):
    length = struct.unpack(">I", data[pos:pos+4])[0]; kind = data[pos+4:pos+8]
    if kind == b"IHDR":
        width, height, depth, color = struct.unpack(">IIBB", data[pos+8:pos+18])
    if kind == b"IDAT": idat += data[pos+8:pos+8+length]
    pos += 12 + length
ch = 4 if color == 6 else 3
raw = zlib.decompress(idat)
prev = bytearray(width * ch)
off = 0
for row in range(height):
    f = raw[off]; off += 1
    line = bytearray(raw[off:off+width*ch]); off += width*ch
    for i in range(width*ch):
        a = line[i-ch] if i >= ch else 0
        b = prev[i]
        c = prev[i-ch] if i >= ch else 0
        if f == 1: line[i] = (line[i] + a) & 255
        elif f == 2: line[i] = (line[i] + b) & 255
        elif f == 3: line[i] = (line[i] + (a + b) // 2) & 255
        elif f == 4:
            p = a + b - c
            pa, pb, pc = abs(p-a), abs(p-b), abs(p-c)
            pr = a if pa <= pb and pa <= pc else (b if pb <= pc else c)
            line[i] = (line[i] + pr) & 255
    if row == y:
        print("%d %d %d" % (line[x*ch], line[x*ch+1], line[x*ch+2]))
        break
' "$1" "$2" "$3"
}
hex_rgb() { python3 -c 'import sys; v=sys.argv[1].lstrip("#")[-6:]; print(" ".join(str(int(v[i:i+2],16)) for i in (0,2,4)))' "$1"; }
shot() { sandbox shot "$shots/$1.png"; }
sheet() {
    sandbox ipc catalog sheet "$1" 0 >/dev/null
    sleep 0.8
    msg '[title="^chapman-contact-sheet$"] floating enable, border none, resize set 1000 700, move position 0 0' >/dev/null
    sleep 0.8
}
close_sheet() {
    msg '[title="^chapman-contact-sheet$"] move position 660 330' >/dev/null 2>&1 || true
    sleep 0.4
    local x y
    read -r x y < <(window_origin chapman-contact-sheet) || true
    [[ ${x:-0} -ge 640 ]] || echo "WARN: contact sheet still covers the fixture window (x=${x:-missing})" >&2
}

work=$(mktemp -d)
mockbin=$work/bin
mkdir -p "$mockbin" "$work/tun/statistics"
printf '%s\n' '{"mode": "up"}' > "$work/control.json"
: > "$work/requests.log"
: > "$work/systemd.log"
: > "$work/ipad.log"
printf 'active\n' > "$work/vpn"
touch "$work/ipad.connected"
printf '1000\n' > "$work/tun/statistics/rx_bytes"
printf '1000\n' > "$work/tun/statistics/tx_bytes"

cat > "$mockbin/ipad" <<EOF
#!/usr/bin/env bash
printf '%s\n' "\${1:-status}" >> "$work/ipad.log"
case \${1:-} in
    ""|status)
        if [[ -f "$work/ipad.delay" ]]; then sleep "\$(cat "$work/ipad.delay")"; fi
        if [[ -f "$work/ipad.connected" ]]; then state=on; sunshine=active; else state=off; sunshine=inactive; fi
        printf '%s  1920x1080@60.000  scale 1.5  right  logical 1280x720  sunshine %s\n' "\$state" "\$sunshine"
        ;;
    on) touch "$work/ipad.connected";;
    off) rm -f "$work/ipad.connected";;
    *) printf 'mock ipad: %s\n' "\$*" >&2; exit 1;;
esac
EOF
cat > "$mockbin/systemctl" <<EOF
#!/usr/bin/env bash
printf '%s\n' "\$*" >> "$work/systemd.log"
if [[ \${1:-} == --user ]]; then shift; fi
case \${1:-} in
    is-active)
        case \${2:-} in
            vpn)
                if [[ "\$(cat "$work/vpn" 2>/dev/null)" == active ]]; then printf 'active\n'; exit 0; fi
                printf 'inactive\n'; exit 3
                ;;
            sunshine)
                if [[ -f "$work/ipad.connected" ]]; then printf 'active\n'; exit 0; fi
                printf 'inactive\n'; exit 3
                ;;
            *) printf 'inactive\n'; exit 3;;
        esac
        ;;
    start|stop) printf 'mock systemctl refuses %s\n' "\$*" >&2; exit 1;;
    *) printf 'mock systemctl: %s\n' "\$*" >&2; exit 1;;
esac
EOF
chmod +x "$mockbin/ipad" "$mockbin/systemctl"

python3 tests/fixtures/vpnbon-clash-mock.py "$work/control.json" "$work/requests.log" > "$work/port" &
mock_pid=$!
for ((i = 0; i < 60; i++)); do [[ -s $work/port ]] && break; sleep 0.1; done
port=$(<"$work/port")
[[ $port =~ ^[0-9]+$ ]] || fail "mock clash api did not report a port"

declare -A env_present=() env_value=()
for var in PATH CHAPMAN_CLASH_URL CHAPMAN_VPN_TUN CHAPMAN_IPAD_TOOL; do
    if line=$(systemctl --user show-environment | grep "^$var="); then
        env_present[$var]=1
        env_value[$var]=${line#*=}
    else
        env_present[$var]=0
    fi
done
cleanup() {
    local result=$? var
    if ((result)); then
        journalctl --user -u "$unit" -n 30 --no-pager >&2 || true
    fi
    sandbox stop >/dev/null 2>&1 || true
    for var in PATH CHAPMAN_CLASH_URL CHAPMAN_VPN_TUN CHAPMAN_IPAD_TOOL; do
        if [[ ${env_present[$var]:-0} == 1 ]]; then
            systemctl --user set-environment "$var=${env_value[$var]}" >/dev/null 2>&1 || true
        else
            systemctl --user unset-environment "$var" >/dev/null 2>&1 || true
        fi
    done
    kill "$mock_pid" >/dev/null 2>&1 || true
    rm -rf -- "$work" >/dev/null 2>&1 || true
}
trap cleanup EXIT INT TERM

systemctl --user set-environment CHAPMAN_CLASH_URL="http://127.0.0.1:$port" CHAPMAN_VPN_TUN="$work/tun" CHAPMAN_IPAD_TOOL="$mockbin/ipad" PATH="$mockbin:$PATH"

sandbox stop >/dev/null 2>&1 || true
marker=$(date '+%Y-%m-%d %H:%M:%S')
sandbox start --defaults --tree >/dev/null 2>&1 || fail "sandbox start"

echo "== phase 1: install the personal ipad module and the fixture into the sandbox home"
mkdir -p "$user_modules/ipad-vpn-layout"
cp -R personal/chapman-ipad "$user_modules/chapman-ipad"
cp tests/fixtures/ipad-vpn-layout/Fixture.qml tests/fixtures/ipad-vpn-layout/plugin.json "$user_modules/ipad-vpn-layout/"
await layout_state '.mounted and .sandbox' 40 "fixture window and module widgets mounted"
expect layout_state 'all(.sizes[]; index("3x3") != null)' "ipad, layout and vpnbon kinds advertise a 3x3 size"
[[ -f $user_modules/chapman-ipad/Widget.qml ]] || fail "personal ipad module is not installed in the sandbox home"
ok "personal/chapman-ipad copied into the sandbox user modules, not read from the live home"

mkdir -p "$(dirname "$cfg")"
cp tests/fixtures/ipad-vpn-layout/island.json "$cfg"
sleep 1.4
sandbox ipc notch open >/dev/null

echo "== phase 2: the ipad daemon reads the mocked ipad CLI"
await ipad_status '.known and .connected' 30 "ipad daemon reads the mock CLI status"
expect ipad_status '.mode == "1920x1080@60.000" and .scale == "1.5" and .side == "right" and .logical == "1280x720"' "ipad mode, scale, side and logical size parsed from the CLI"
expect ipad_status '.output == true and .sunshine == true and .reachable == true and .connected == true' "output on plus sunshine active means connected"
expect ipad_status '.latencyAvailable == false and .batteryAvailable == false' "latency and battery are honestly reported as not exposed by the CLI"
await ipad_status '.variants["2x2"] == "Connected sunshine active" and .variants["3x3"] == "Connected sunshine active"' 20 "ipad 2x2 and 3x3 board tiles render the connected state"
shot ipad-connected
read -r ox oy < <(board_origin)
ink=$(region_ink "$shots/ipad-connected.png" "$ox" "$oy" 190 154 120)
[[ $ink -ge 40 ]] || fail "ipad 3x3 board tile paints almost nothing ($ink bright px)"
ok "ipad 3x3 board tile paints $ink bright px of connection state"

echo "== phase 3: toggle and reconnect go through the existing CLI only"
[[ "$(sandbox ipc ipad toggle)" == "sent" ]] || fail "ipad toggle was refused while idle"
await ipad_status '.known and (.output | not) and (.connected | not)' 25 "toggle off reaches the mock CLI"
expect ipad_status '.state == "Off" and .variants["2x2"] == "Off sunshine inactive" and .variants["3x3"] == "Off sunshine inactive"' "ipad big variants follow the off state"
shot ipad-off
grep -qx 'off' "$work/ipad.log" || fail "toggle never called the ipad CLI with off"
if grep -Eq '^(--user )?(start|stop) ' "$work/systemd.log"; then
    fail "the ipad module called systemctl start or stop directly"
fi
ok "toggle used the ipad CLI, no systemctl start or stop issued"
before=$(wc -l < "$work/ipad.log")
[[ "$(sandbox ipc ipad reconnect)" == "sent" ]] || fail "ipad reconnect was refused while idle"
await ipad_status '.connected' 25 "reconnect brings the mock screen back"
calls=$(tail -n 6 "$work/ipad.log" | grep -v '^status$' | paste -sd' ')
[[ $calls == *"off on"* ]] || fail "reconnect did not run off then on through the CLI (calls: $calls)"
ok "reconnect ran ipad off then ipad on through the existing CLI ($calls)"

echo "== phase 4: layout preset tiles select by click"
sleep 0.6
read -r wx wy < <(window_origin ipad-vpn-layout-contract)
expect layout_state '.layoutPreset == "halves"' "fixture starts on the halves preset"
shot layout-before
read -r sx sy < <(sandbox ipc ipadVpnLayout point layout3 Strip true)
read -r tx ty < <(sandbox ipc ipadVpnLayout point layout3 Tabs true)
[[ $sx =~ ^-?[0-9]+$ && $tx =~ ^-?[0-9]+$ ]] || fail "layout preset anchors missing ($sx $sy / $tx $ty)"
sandbox click "$((wx + tx))" "$((wy + ty))"
sleep 0.4
expect layout_state '.layoutPreset == "tabs"' "clicking the Tabs tile selects the tabs preset"
shot layout-after
accent=$(hex_rgb "$(layout_state | jq -r '.accent')")
selected=$(pixel "$shots/layout-after.png" "$((wx + tx))" "$((wy + ty))")
idle=$(pixel "$shots/layout-after.png" "$((wx + sx))" "$((wy + sy))")
[[ $selected == "$accent" ]] || fail "selected preset tile is not accent filled (got $selected, want $accent)"
[[ $idle != "$accent" ]] || fail "the previous halves tile still paints the accent (got $idle)"
ok "layout halves -> tabs by click: accent at Tabs ($selected), idle at Strip ($idle)"

echo "== phase 5: vpn 2x2 speeds without a server list, 3x3 keeps the list"
await vpn_status '.state == "running" and (.servers | length) == 11' 30 "vpn daemon reads the mock clash api"
printf '21000\n' > "$work/tun/statistics/rx_bytes"
printf '11000\n' > "$work/tun/statistics/tx_bytes"
await vpn_status '.rx > 1000 and .tx > 1000' 8 "traffic deltas from the tunnelled interface"
await layout_state '.vpn == "running"' 20 "fixture vpn widgets follow the running daemon"
sleep 0.6
read -r bx by bw bh < <(sandbox ipc ipadVpnLayout box vpn2)
read -r rx ry rw rh < <(sandbox ipc ipadVpnLayout rect vpn2 rxRate)
read -r ux uy uw uh < <(sandbox ipc ipadVpnLayout rect vpn2 txRate)
read -r fx fy fw fh < <(sandbox ipc ipadVpnLayout rect vpn2 footer)
read -r lx ly lw lh < <(sandbox ipc ipadVpnLayout rect vpn3 serverList)
[[ $rw -gt 0 && $uw -gt 0 && $fw -gt 0 ]] || fail "vpn 2x2 speed labels are not rendered (rx $rw, tx $uw, footer $fw)"
[[ $lw -gt 0 ]] || fail "vpn 3x3 server list is not rendered ($lw x $lh)"
shot vpn-speeds
rx_ink=$(region_ink "$shots/vpn-speeds.png" "$((wx + rx))" "$((wy + ry))" "$rw" "$rh" 120)
tx_ink=$(region_ink "$shots/vpn-speeds.png" "$((wx + ux))" "$((wy + uy))" "$uw" "$uh" 120)
[[ $rx_ink -ge 20 ]] || fail "vpn 2x2 rx label paints no digits ($rx_ink bright px)"
[[ $tx_ink -ge 15 ]] || fail "vpn 2x2 tx label paints no digits ($tx_ink bright px)"
bands2=$(ink_bands "$shots/vpn-speeds.png" "$((wx + bx + 8))" "$((wy + ry))" "$((bw - 16))" "$((fy + fh - ry))" 3 90)
bands3=$(ink_bands "$shots/vpn-speeds.png" "$((wx + lx))" "$((wy + ly))" "$lw" "$lh" 3 90)
[[ $bands2 -le 4 ]] || fail "vpn 2x2 body paints list-like text rows ($bands2 bands between the rx label and the footer)"
[[ $bands3 -ge 5 ]] || fail "vpn 3x3 server list paints no row clusters ($bands3 bands)"
ok "vpn 2x2 rx/tx label ink $rx_ink/$tx_ink px with $bands2 body text bands and no server rows; 3x3 list renders $bands3 row clusters"

echo "== phase 6: demo fixtures stay independent of the live mock state"
demo_state() { sandbox ipc ipadVpnLayout demo; }
baseline=$(demo_state)
jq -e '
    length == 3 and all(.[]; length == 4) and
    .[0][2].value == "Connected" and
    .[0][3].grid.rows == 4 and (.[0][3].cells | length) == 8 and
    (.[1][2].capsules | length) == 2 and
    .[1][3].grid.rows == 2 and ([.[1][3].cells[].tone] | index("accent")) != null and
    .[2][2].value == "On" and
    .[2][3].grid.rows == 3 and (.[2][3].cells | length) == 6
' >/dev/null <<<"$baseline" || fail "demo fixture structure is wrong (four sizes per kind, ipad 4x2, layout 2x2 with one accent, vpn 3-row list): $baseline"
ok "demo fixtures carry four sizes per kind and the expected inner grid/capsule structure"
sheet chapman/vpnbon
shot demo-vpn-running
printf 'inactive\n' > "$work/vpn"
await vpn_status '.state == "off"' 20 "vpn daemon follows the mocked unit going inactive"
sheet chapman/vpnbon
shot demo-vpn-off
[[ $(demo_state) == "$baseline" ]] || fail "vpnbon demo fixtures changed with the live vpn state"
ok "vpnbon demo fixtures unchanged while the live vpn unit goes inactive"
printf 'active\n' > "$work/vpn"
await vpn_status '.state == "running"' 20 "vpn daemon recovers"

sheet chapman/ipad
shot demo-ipad-connected
rm -f "$work/ipad.connected"
await ipad_status '.state == "Off"' 20 "ipad daemon follows the mocked screen going off"
sheet chapman/ipad
shot demo-ipad-off
[[ $(demo_state) == "$baseline" ]] || fail "ipad demo fixtures changed with the live mock state"
ok "ipad demo fixtures unchanged while the live mock screen goes off"

sandbox ipc ipadVpnLayout setPreset halves >/dev/null
await layout_state '.layoutPreset == "halves"' 5 "fixture preset back on halves for the independence check"
sheet chapman/layout
shot demo-layout-halves
close_sheet
sandbox ipc ipadVpnLayout setPreset tabs >/dev/null
await layout_state '.layoutPreset == "tabs"' 5 "fixture preset moved to tabs for the independence check"
sheet chapman/layout
shot demo-layout-tabs
[[ $(demo_state) == "$baseline" ]] || fail "layout demo fixtures changed with the selected preset"
ok "layout demo fixtures unchanged while the fixture preset goes halves -> tabs"
close_sheet

echo "== phase 7: teardown stops in-flight polls and their exit callbacks"
printf '3\n' > "$work/ipad.delay"
before=$(wc -l < "$work/ipad.log")
started=0
for ((i = 0; i < 80; i++)); do
    if [[ $(wc -l < "$work/ipad.log") -gt $before ]]; then started=1; break; fi
    sleep 0.1
done
[[ $started == 1 ]] || fail "no ipad status poll started within 8s while the slow knob was set"
printf '%s\n' '{"modules": {"chapman/ipad": {"enabled": false}}}' > "$root/home/.local/state/chapman-shell/config/settings.json"
await ipad_status '(.known | not)' 10 "module teardown clears the ipad state while a slow status is in flight"
sleep 4
rm -f "$work/ipad.delay"
expect ipad_status '(.known | not) and (.output | not) and (.connected | not) and (.state == "Unknown")' "the late status result did not repopulate state after teardown"
ok "a status completing after teardown left the ipad state cleared"

echo "== phase 8: qml errors"
sleep 1
errs=$(journalctl --user -u "$unit" --since "$marker" --no-pager 2>/dev/null \
    | grep -E "ReferenceError|TypeError|is not defined|Cannot read|Cannot assign to non-existent property|Unable to assign|(WARN scene|ERROR).*(chapman-ipad|Ipad|layout/Widget|Vpn2x2|Vpn3x3|Vpnbon|Fixture)" || true)
[[ -z $errs ]] || fail "QML errors during the module run: $errs"
loops=$(journalctl --user -u "$unit" --since "$marker" --no-pager 2>/dev/null | grep -i 'binding loop' || true)
[[ -z $loops ]] || fail "binding loops in the sandbox journal: $loops"
ok "no QML errors and no binding loops in the sandbox journal"

echo "== teardown"
sandbox stop >/dev/null 2>&1 || true
instances=$(qs list --all 2>/dev/null | grep -c '^Instance ' || true)
[[ $instances == "1" ]] || echo "WARN: qs list --all reports $instances instances after teardown" >&2
echo "SUMMARY: $OK_COUNT ok, $SKIP_COUNT skipped"
echo "ALL CONTRACT ASSERTIONS GREEN"
