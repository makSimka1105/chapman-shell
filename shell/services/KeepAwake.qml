pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

Singleton {
    id: root

    readonly property string stateDir: Quickshell.env("CHAPMAN_STATE") || Quickshell.env("HOME") + "/.local/state/chapman-shell"
    property bool active: flag.text().trim() === "1"

    readonly property var timerState: Settings.get("keepAwake.timer") ?? ({})
    readonly property double expiry: timerState.expiry ?? 0
    readonly property string mode: timerState.mode ?? "indefinite"
    property double now: Date.now()
    readonly property int remaining: active ? Math.max(0, Math.ceil((expiry - now) / 1000)) : 0
    readonly property real progress: remaining ? remaining / Math.ceil(timerState.duration / 1000) : 0

    function setActive(value) {
        if (value === active)
            return;
        active = value;
        flag.setText(value ? "1" : "");
        if (Quickshell.env("WLR_BACKENDS") !== "headless")
            syncIdle();
    }

    function syncIdle() {
        if (switcher.running)
            return;
        switcher.command = ["systemctl", "--user", active ? "stop" : "start", "chapman-shell-idle"];
        switcher.running = true;
    }

    function startTimer(duration, mode) {
        if (!(Settings.get("features.idle") ?? true))
            return;
        now = Date.now();
        Settings.set("keepAwake.timer", { expiry: duration ? now + duration : 0, duration, mode });
        setActive(true);
    }

    function stop() {
        setActive(false);
        Settings.reset("keepAwake.timer");
    }

    function toggle() {
        if (active)
            stop();
        else
            startTimer(0, "indefinite");
    }

    function tick() {
        now = Date.now();
        if (active && expiry > 0 && expiry <= now)
            stop();
    }

    Timer {
        running: root.active && root.expiry > 0
        repeat: true
        triggeredOnStart: true
        interval: 1000
        onTriggered: root.tick()
    }

    Process {
        id: switcher
        property bool requested: false
        onStarted: requested = command[2] === "stop"
        onExited: if (requested !== root.active) root.syncIdle()
    }

    FileView {
        id: flag
        path: root.stateDir + "/awake"
        blockLoading: true
        blockWrites: true
        printErrors: false
    }
}
