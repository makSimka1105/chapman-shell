import QtQuick
import Quickshell

Section {
    key: "lock"
    group: "System"
    title: "Lock screen"
    glyph: "󰌾"
    subtitle: "Idle timeouts are managed by the swayidle service"
    groups: [{ title: "Idle policy", rows: [
        { type: "info", title: "Screen off", read: () => "3 min" },
        { type: "info", title: "Lock on idle", read: () => "5 min on battery / 20 min on AC" },
        { type: "info", title: "Suspend", read: () => "10 min on battery / 30 min on AC" },
        { type: "actions", title: "Lock screen", actions: [
            { glyph: "", label: "Preview", run: () => Quickshell.execDetached(["qs", "-p", Quickshell.shellDir, "ipc", "call", "lock", "demo"]) },
            { glyph: "󰌾", label: "Lock now", run: () => Quickshell.execDetached(["qs", "-p", Quickshell.shellDir, "ipc", "call", "lock", "lock"]) }
        ] }
    ] }]
}
