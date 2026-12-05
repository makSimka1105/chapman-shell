pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string apiBase: (Quickshell.env("CHAPMAN_CLASH_URL") || "http://127.0.0.1:9090").replace(/\/+$/, "")
    readonly property string tunDir: Quickshell.env("CHAPMAN_VPN_TUN") || "/sys/class/net/vpn-tun"
    readonly property string glyph: "󰖂"
    readonly property int pollInterval: 3000
    readonly property int exitInterval: 30000
    readonly property int startupBudget: 20000

    property bool hosted: false
    property bool active: false
    property bool switching: false
    property bool apiReachable: false
    property double activeSince: 0
    property double clock: Date.now()
    property double lastPoll: 0
    property double lastExit: 0
    property string current: ""
    property var servers: []
    property string exitIp: ""
    property real rxRate: 0
    property real txRate: 0
    property var samples: ({})
    property var variants: ({})
    property var indicators: ({})
    property var rows: ({})

    readonly property string state: !active ? "off" : apiReachable ? "running" : (clock - activeSince < startupBudget ? "starting" : "degraded")
    readonly property string stateWord: state === "running" ? "On" : state === "starting" ? "Starting" : state === "degraded" ? "Degraded" : "Off"
    readonly property string serverLabel: state === "running" ? (current || "-") : state === "starting" ? "Starting" : state === "degraded" ? "No API" : "Off"
    readonly property string trafficText: "↓ " + formatRate(rxRate) + " ↑ " + formatRate(txRate)
    readonly property bool busy: state === "starting" || switching
    readonly property string hint: state === "starting" ? "api warming up, up to " + Math.round(startupBudget / 1000) + "s" : state === "degraded" ? "no API" : ""

    function formatRate(bytes) {
        const units = ["B/s", "KB/s", "MB/s", "GB/s"];
        let value = Math.max(0, bytes);
        let unit = 0;
        while (value >= 1024 && unit < units.length - 1) {
            value /= 1024;
            unit++;
        }
        return value.toFixed(unit === 0 || value >= 100 ? 0 : 1) + " " + units[unit];
    }

    function tick() {
        clock = Date.now();
        if (!probe.running)
            probe.running = true;
        if (active) {
            rxFile.reload();
            txFile.reload();
        }
        if (active && clock - lastPoll >= pollInterval) {
            lastPoll = clock;
            pollProxies();
        }
        if (state === "running" && clock - lastExit >= exitInterval) {
            lastExit = clock;
            queryExitIp();
        }
    }

    function applyActive(value) {
        if (value === active)
            return;
        active = value;
        activeSince = Date.now();
        if (value) {
            lastPoll = 0;
            pollProxies();
            return;
        }
        clear();
    }

    function clear() {
        apiReachable = false;
        switching = false;
        switchGuard.stop();
        current = "";
        servers = [];
        exitIp = "";
        samples = ({});
        rxRate = 0;
        txRate = 0;
    }

    function pollProxies() {
        if (!proxies.running)
            proxies.running = true;
    }

    function applyProxies(code, text) {
        if (!active)
            return;
        let payload = null;
        if (code === 0) {
            try {
                payload = JSON.parse(text);
            } catch (error) {
                payload = null;
            }
        }
        const group = payload === null ? null : (payload.proxies ?? {}).proxy ?? null;
        if (group === null || !Array.isArray(group.all)) {
            apiReachable = false;
            current = "";
            servers = [];
            exitIp = "";
            lastExit = 0;
            return;
        }
        apiReachable = true;
        current = group.now ?? "";
        servers = group.all.map(name => ({ name: name, delay: lastDelay(payload, name) }));
    }

    function lastDelay(payload, name) {
        const history = (payload.proxies[name] ?? {}).history;
        if (!Array.isArray(history) || history.length === 0)
            return -1;
        return history[history.length - 1].delay ?? -1;
    }

    function canSelect(name) {
        return servers.some(server => server.name === name);
    }

    function select(name) {
        if (!canSelect(name))
            return "rejected";
        if (switcher.running)
            return "busy";
        switching = true;
        switchGuard.restart();
        switcher.command = ["curl", "--silent", "--max-time", "2", "--request", "PUT", "--data", JSON.stringify({ name: name }), apiBase + "/proxies/proxy"];
        switcher.running = true;
        return "sent";
    }

    function queryExitIp() {
        if (!ipFetcher.running)
            ipFetcher.running = true;
    }

    function toggle() {
        if (toggler.running)
            return;
        toggler.command = ["systemctl", active ? "stop" : "start", "vpn"];
        toggler.running = true;
    }

    function sampleRate(direction, bytes) {
        const stamp = Date.now();
        const previous = samples[direction];
        const span = previous === undefined ? 0 : (stamp - previous.stamp) / 1000;
        const rate = span > 0 ? Math.max(0, (bytes - previous.bytes) / span) : 0;
        samples = Object.assign({}, samples, { [direction]: { bytes: bytes, stamp: stamp } });
        if (direction === "rx")
            rxRate = rate;
        else
            txRate = rate;
    }

    function resetRate(direction) {
        const rest = Object.assign({}, samples);
        delete rest[direction];
        samples = rest;
        if (direction === "rx")
            rxRate = 0;
        else
            txRate = 0;
    }

    function reportVariant(size, text) {
        if (variants[size] === text)
            return;
        variants = Object.assign({}, variants, { [size]: text });
    }

    function reportIndicator(size, phase) {
        if (indicators[size] === phase)
            return;
        indicators = Object.assign({}, indicators, { [size]: phase });
    }

    function reportRows(size, count) {
        if (rows[size] === count)
            return;
        rows = Object.assign({}, rows, { [size]: count });
    }

    function snapshot() {
        return {
            state: state,
            active: active,
            api: apiReachable,
            now: current,
            servers: servers.map(server => server.name),
            delays: servers.map(server => server.delay),
            rx: Math.round(rxRate),
            tx: Math.round(txRate),
            exitIp: exitIp,
            hint: hint,
            switching: switching,
            busy: busy,
            variants: variants,
            indicators: indicators,
            rows: rows
        };
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.hosted
        triggeredOnStart: true
        onTriggered: root.tick()
    }

    onHostedChanged: {
        if (hosted)
            return;
        active = false;
        lastPoll = 0;
        lastExit = 0;
        clear();
    }

    Timer {
        id: switchGuard

        interval: 3000
        onTriggered: root.switching = false
    }

    Process {
        id: probe
        command: ["systemctl", "is-active", "vpn"]
        onExited: code => root.applyActive(code === 0)
    }

    Process {
        id: proxies
        command: ["curl", "--silent", "--max-time", "2", root.apiBase + "/proxies"]
        stdout: StdioCollector {
            id: proxiesOut
        }
        onExited: code => root.applyProxies(code, proxiesOut.text)
    }

    Process {
        id: switcher
        onExited: code => {
            switchGuard.stop();
            root.switching = false;
            if (code !== 0 || !root.active)
                return;
            root.lastPoll = 0;
            root.pollProxies();
        }
    }

    Process {
        id: ipFetcher
        command: ["curl", "--silent", "--max-time", "6", "https://api.ipify.org"]
        stdout: StdioCollector {
            id: ipOut
        }
        onExited: code => {
            if (code === 0)
                root.exitIp = ipOut.text.trim();
        }
    }

    Process {
        id: toggler
        onExited: root.tick()
    }

    FileView {
        id: rxFile
        path: root.tunDir + "/statistics/rx_bytes"
        printErrors: false
        onLoaded: root.sampleRate("rx", Number(rxFile.text().trim()))
        onLoadFailed: root.resetRate("rx")
    }

    FileView {
        id: txFile
        path: root.tunDir + "/statistics/tx_bytes"
        printErrors: false
        onLoaded: root.sampleRate("tx", Number(txFile.text().trim()))
        onLoadFailed: root.resetRate("tx")
    }

    IpcHandler {
        target: "vpnbon"

        function status(): string {
            return JSON.stringify(root.snapshot());
        }

        function select(name: string): string {
            return root.select(name);
        }
    }
}