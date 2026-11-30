pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

Singleton {
    id: root

    readonly property string tool: "niri-layout"
    readonly property var presets: [
        { id: "halves", label: "Strip", glyph: "󰕴" },
        { id: "grid", label: "Grid", glyph: "󰕮" },
        { id: "tabs", label: "Tabs", glyph: "󰓩" },
        { id: "float", label: "Floating", glyph: "󰖲" }
    ]
    property string preset: "none"
    readonly property int workspaceId: Compositor.workspaces.find(w => w.is_focused)?.id ?? -1
    readonly property string glyph: presets.find(p => p.id === preset)?.glyph ?? "󰕰"

    function run(args) {
        if (!Compositor.supportsWorkspaces)
            return;
        runner.command = [tool].concat(args);
        runner.running = true;
    }

    function apply(id) {
        run(["toggle", id]);
    }

    function restore() {
        run(["restore"]);
    }

    function refresh() {
        if (Compositor.supportsWorkspaces && !status.running)
            status.running = true;
    }

    onWorkspaceIdChanged: settle.restart()

    Connections {
        target: Compositor

        function onWindowsChanged() {
            settle.restart();
        }
    }

    Timer {
        id: settle
        interval: 150
        onTriggered: root.refresh()
    }

    Process {
        id: status
        command: [root.tool, "status"]
        stdout: StdioCollector {
            onStreamFinished: root.preset = text.trim() || "none"
        }
    }

    Process {
        id: runner
        onExited: settle.restart()
    }

    Component.onCompleted: refresh()
}
