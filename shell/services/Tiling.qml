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

    readonly property int columns: new Set(Object.values(Compositor.windows)
        .filter(w => w.workspace_id === workspaceId && !w.is_floating && w.layout?.pos_in_scrolling_layout)
        .map(w => w.layout.pos_in_scrolling_layout[0])).size
    readonly property bool canArrange: Compositor.supportsWorkspaces && Compositor.focusedWindow !== null && !runner.running
    readonly property bool canMoveColumn: canArrange && !Compositor.focusedWindow.is_floating

    function launch(command) {
        if (!canArrange)
            return;
        runner.command = command;
        runner.running = true;
    }

    function run(args) {
        launch([tool].concat(args));
    }

    function swap() {
        const column = Compositor.focusedWindow?.layout?.pos_in_scrolling_layout?.[0];
        if (canMoveColumn && column && columns > 1)
            launch(["niri", "msg", "action", column > 1 ? "move-column-left" : "move-column-right"]);
    }

    function makeMaster() {
        if (canMoveColumn)
            launch(["niri", "msg", "action", "move-column-to-first"]);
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
