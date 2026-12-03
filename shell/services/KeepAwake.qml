pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

Singleton {
    id: root

    readonly property string stateDir: Quickshell.env("CHAPMAN_STATE") || Quickshell.env("HOME") + "/.local/state/chapman-shell"
    property bool active: flag.text().trim() === "1"

    function toggle() {
        if (!(Settings.get("features.idle") ?? true))
            return;
        active = !active;
        flag.setText(active ? "1" : "");
        switcher.command = ["systemctl", "--user", active ? "stop" : "start", "chapman-shell-idle"];
        switcher.running = true;
    }

    Process {
        id: switcher
    }

    FileView {
        id: flag
        path: root.stateDir + "/awake"
        blockLoading: true
        blockWrites: true
        printErrors: false
    }
}
