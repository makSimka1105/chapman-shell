pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string bin: Quickshell.shellDir + "/../bin/chapman-shell"
    readonly property string runtime: Quickshell.env("CHAPMAN_STATE") || Quickshell.env("HOME") + "/.local/state/chapman-shell"
    readonly property var defaults: ({
        schema_version: 1,
        geometry: {
            corner_radius: 22,
            gap: 20,
            struts: { top: 3, left: 0, right: 0, bottom: 0 },
            border_width: 0,
            focus_ring_width: 1
        },
        glass: { opacity: 0.72, blur: true, blur_radius: 20 }
    })

    property var stored: ({})
    property var edits: ({})
    property bool resetPending: false
    property string notice: ""

    readonly property var data: {
        const geometry = root.stored.geometry ?? ({});
        const glass = root.stored.glass ?? ({});
        const merged = {
            schema_version: root.defaults.schema_version,
            geometry: Object.assign({}, root.defaults.geometry, geometry, {
                struts: Object.assign({}, root.defaults.geometry.struts, geometry.struts ?? ({}))
            }),
            glass: Object.assign({}, root.defaults.glass, glass)
        };
        for (const path in root.edits)
            root.setPath(merged, path, root.edits[path]);
        return merged;
    }

    function setPath(data, path, value) {
        const parts = path.split(".");
        let node = data;
        for (const part of parts.slice(0, -1))
            node = node[part];
        node[parts[parts.length - 1]] = value;
    }

    function value(path) {
        let node = root.data;
        for (const part of path.split("."))
            node = node === undefined ? undefined : node[part];
        return node;
    }

    function set(path, value) {
        root.edits = Object.assign({}, root.edits, { [path]: value });
        applyTimer.restart();
    }

    function reset() {
        applyTimer.stop();
        root.edits = ({});
        if (process.running) {
            root.resetPending = true;
            return;
        }
        root.resetPending = false;
        run(["appearance", "reset"]);
    }

    function run(args) {
        process.command = [root.bin, ...args];
        process.running = true;
    }

    function flush() {
        if (process.running) {
            applyTimer.restart();
            return;
        }
        const args = [];
        for (const path in root.edits)
            args.push(path, String(root.edits[path]));
        if (args.length === 0)
            return;
        root.edits = ({});
        run(["appearance", "set", ...args]);
    }

    Component.onCompleted: store.reload()

    FileView {
        id: store
        path: root.runtime + "/appearance.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                root.stored = JSON.parse(store.text());
            } catch (error) {
                root.stored = ({});
            }
        }
    }

    Timer {
        id: applyTimer
        interval: 300
        onTriggered: root.flush()
    }

    Process {
        id: process
        stderr: StdioCollector {
            id: diagnostics
        }
        onExited: code => {
            const message = diagnostics.text.trim();
            root.notice = code === 0 ? message : (message || "Appearance apply failed");
            store.reload();
            if (root.resetPending)
                root.reset();
        }
    }
}
