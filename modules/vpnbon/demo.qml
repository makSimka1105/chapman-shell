import QtQuick

QtObject {
    readonly property var servers: [
        { name: "de-4", delay: 24 },
        { name: "nl-1", delay: 31 },
        { name: "fi-2", delay: 56 }
    ]

    function running() {
        return {
            state: "running",
            stateWord: "On",
            serverLabel: "de-4",
            exitIp: "185.12.4.7",
            hint: "",
            trafficText: "↓ 1.2 MB/s ↑ 240 KB/s",
            servers,
            current: "de-4",
            rxRate: 1258291,
            txRate: 245760
        };
    }

    function demoState(variant) {
        const state = running();
        if (variant === "1x1")
            return Object.assign(state, { state: "off", stateWord: "Off", serverLabel: "Off", current: "", servers: [], trafficText: "↓ 0 B/s ↑ 0 B/s", rxRate: 0, txRate: 0, exitIp: "" });
        if (variant === "2x1")
            return Object.assign(state, { state: "starting", stateWord: "Starting", serverLabel: "Starting", hint: "api warming up, up to 20s" });
        if (variant === "2x2" || variant === "3x3")
            return state;
        return Object.assign(state, { state: "degraded", stateWord: "Degraded", serverLabel: "No API", hint: "no API" });
    }
}
