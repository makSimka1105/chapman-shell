import QtQuick

QtObject {
    readonly property var connected: ({
            known: true,
            connected: true,
            outputOn: true,
            busy: false,
            stateWord: "Connected",
            sunshineWord: "active",
            outputText: "HDMI-A-1 1.5x right 1920x1200"
        })
    readonly property var idle: ({
            known: true,
            connected: false,
            outputOn: false,
            busy: false,
            stateWord: "Off",
            sunshineWord: "inactive",
            outputText: "-"
        })

    function demoState(variant) {
        return variant === "1x1" ? idle : connected;
    }
}
