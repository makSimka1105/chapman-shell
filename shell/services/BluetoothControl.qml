pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth

Singleton {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool powered: adapter?.enabled ?? false
    readonly property var devices: adapter?.devices.values ?? []
    readonly property bool busy: operation.running
    property string message: ""

    function run(args) {
        if (busy)
            return;
        message = "";
        operation.command = ["bluetoothctl", "--timeout", "10", ...args];
        operation.running = true;
    }

    Process {
        id: operation
        onExited: code => root.message = code === 0 ? "" : "Bluetooth command failed"
    }
}
