pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string stateDir: Quickshell.env("CHAPMAN_STATE") || Quickshell.env("HOME") + "/.local/state/chapman-shell"
    property bool active: flag.text().trim() === "1"

    readonly property bool headless: Quickshell.env("WLR_BACKENDS") === "headless"
    property string configuredPolicy: "unknown"
    property string inhibitor: "unknown"
    readonly property string policy: inhibitor === "active" ? "ignore" : configuredPolicy
    readonly property bool switching: switcher.running

    function toggle() {
        if (switching)
            return;
        if (headless) {
            active = !active;
            flag.setText(active ? "1" : "");
            inhibitor = active ? "active" : "inactive";
            return;
        }
        switcher.command = ["codex-lid", active ? "off" : "on"];
        switcher.running = true;
    }

    function readPolicy(text) {
        const [normal, external, docked, isDocked, onExternal] = text.trim().split("\n").map(line => JSON.parse(line).data);
        configuredPolicy = (isDocked ? docked : onExternal && external ? external : normal) || "unknown";
    }

    Process {
        id: switcher
        onExited: {
            flag.reload();
            inhibitors.running = true;
        }
    }

    Process {
        id: logind
        command: ["busctl", "--system", "--json=short", "get-property", "org.freedesktop.login1", "/org/freedesktop/login1", "org.freedesktop.login1.Manager", "HandleLidSwitch", "HandleLidSwitchExternalPower", "HandleLidSwitchDocked", "Docked", "OnExternalPower"]
        stdout: StdioCollector {
            onStreamFinished: if (text.trim()) root.readPolicy(text)
        }
        onExited: code => { if (code !== 0) root.configuredPolicy = "unknown"; }
    }

    Process {
        id: inhibitors
        command: ["systemd-inhibit", "--list", "--json=short"]
        stdout: StdioCollector {
            onStreamFinished: if (text.trim()) {
                root.inhibitor = JSON.parse(text).some(entry => entry.mode === "block" && entry.what.split(":").includes("handle-lid-switch")) ? "active" : "inactive";
            }
        }
        onExited: code => { if (code !== 0) root.inhibitor = "unknown"; }
    }

    Timer {
        running: !root.headless
        triggeredOnStart: true
        repeat: true
        interval: 5000
        onTriggered: {
            logind.running = true;
            inhibitors.running = true;
        }
    }

    FileView {
        id: flag
        path: root.stateDir + "/lid-open"
        blockLoading: true
        blockWrites: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.active = text().trim() === "1"
        onLoadFailed: root.active = false
        printErrors: false
    }
}
