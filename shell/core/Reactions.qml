pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property int defaultTimeout: 2200
    readonly property bool any: Object.keys(pending).length > 0
    property var pending: ({})
    property int revision: 0

    signal triggered(string name)

    function trigger(name, timeout) {
        const next = Object.assign({}, pending);
        next[name] = Date.now() + (timeout ?? defaultTimeout);
        pending = next;
        revision++;
        triggered(name);
    }

    function until(name) {
        return pending[name] ?? 0;
    }

    function active(name) {
        return until(name) > Date.now();
    }

    function clear() {
        pending = ({});
        revision++;
    }

    Timer {
        interval: 200
        repeat: true
        running: Object.keys(root.pending).length > 0

        onTriggered: {
            const now = Date.now();
            const next = {};
            for (const key of Object.keys(root.pending))
                if (root.pending[key] > now)
                    next[key] = root.pending[key];
            if (Object.keys(next).length === Object.keys(root.pending).length)
                return;
            root.pending = next;
            root.revision++;
        }
    }
}
