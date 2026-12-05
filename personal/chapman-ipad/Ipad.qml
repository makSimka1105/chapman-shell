pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string tool: Quickshell.env("CHAPMAN_IPAD_TOOL") || (Quickshell.env("HOME") + "/.local/bin/ipad")
    readonly property int pollInterval: 5000
    readonly property int actionGuard: 15000

    property bool hosted: false
    property bool known: false
    property bool outputOn: false
    property bool sunshineActive: false
    property bool busy: false
    property bool switching: false
    property bool reconnecting: false
    property int generation: 0
    property int statusToken: -1
    property int actionToken: -1
    property string mode: ""
    property string scale: ""
    property string side: ""
    property string logical: ""
    property var variants: ({})
    property var indicators: ({})

    readonly property bool reachable: known && outputOn
    readonly property bool connected: reachable && sunshineActive
    readonly property string stateWord: !known ? "Unknown" : connected ? "Connected" : !outputOn ? "Off" : "No stream"
    readonly property string sunshineWord: !known ? "unknown" : sunshineActive ? "active" : "inactive"
    readonly property string outputText: !known || !outputOn ? "-" : mode + " " + scale + "x " + side + " " + logical

    function applyStatus(code, text, token) {
        if (!hosted || token !== generation)
            return;
        const match = code === 0 ? /^(\S+)\s+(\S+)\s+scale\s+(\S+)\s+(\S+)\s+logical\s+(\S+)\s+sunshine\s+(\S+)/.exec(text.trim()) : null;
        if (match === null) {
            known = false;
            outputOn = false;
            sunshineActive = false;
            mode = "";
            scale = "";
            side = "";
            logical = "";
            return;
        }
        known = true;
        outputOn = match[1] === "on";
        mode = match[2];
        scale = match[3];
        side = match[4];
        logical = match[5];
        sunshineActive = match[6] === "active";
    }

    function refresh() {
        if (!hosted || status.running)
            return;
        statusToken = generation;
        status.running = true;
    }

    function startAction(command) {
        if (busy || !hosted)
            return false;
        busy = true;
        switching = true;
        guard.restart();
        actionToken = generation;
        action.command = command;
        action.running = true;
        return true;
    }

    function toggle() {
        if (!hosted)
            return "rejected";
        if (busy)
            return "busy";
        reconnecting = false;
        return startAction([tool, outputOn ? "off" : "on"]) ? "sent" : "busy";
    }

    function reconnect() {
        if (!hosted)
            return "rejected";
        if (busy)
            return "busy";
        reconnecting = true;
        if (startAction([tool, "off"]))
            return "sent";
        reconnecting = false;
        return "busy";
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

    function snapshot() {
        return {
            known: known,
            state: stateWord,
            output: outputOn,
            reachable: reachable,
            connected: connected,
            sunshine: sunshineActive,
            outputText: outputText,
            mode: mode,
            scale: scale,
            side: side,
            logical: logical,
            latencyAvailable: false,
            batteryAvailable: false,
            busy: busy,
            switching: switching,
            variants: variants,
            indicators: indicators
        };
    }

    onHostedChanged: {
        if (!hosted) {
            clear();
            return;
        }
        refresh();
    }

    function clear() {
        generation += 1;
        status.running = false;
        action.running = false;
        known = false;
        outputOn = false;
        sunshineActive = false;
        busy = false;
        switching = false;
        reconnecting = false;
        guard.stop();
    }

    Timer {
        interval: root.pollInterval
        repeat: true
        running: root.hosted
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Timer {
        id: guard

        interval: root.actionGuard
        onTriggered: {
            root.busy = false;
            root.switching = false;
        }
    }

    Process {
        id: status
        command: [root.tool]
        stdout: StdioCollector {
            id: statusOut
        }
        onExited: code => root.applyStatus(code, statusOut.text, statusToken)
    }

    Process {
        id: action
        onExited: code => {
            if (!root.hosted || actionToken !== root.generation)
                return;
            if (root.reconnecting && code === 0 && action.command[1] === "off") {
                action.command = [root.tool, "on"];
                action.running = true;
                return;
            }
            root.reconnecting = false;
            root.busy = false;
            root.switching = false;
            guard.stop();
            root.refresh();
        }
    }

    IpcHandler {
        target: "ipad"

        function status(): string {
            return JSON.stringify(root.snapshot());
        }

        function toggle(): string {
            return root.toggle();
        }

        function reconnect(): string {
            return root.reconnect();
        }
    }
}
