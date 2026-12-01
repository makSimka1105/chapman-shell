pragma Singleton
import QtQuick
import Quickshell

Singleton {
    readonly property var categories: ["Clock", "Battery", "Network", "Media", "System", "Island"]
    readonly property var icons: ["󰥔", "󰁹", "󰖩", "󰝚", "󰒓", "󰍜"]
    function kind(id, title, description, category, sizes, restVariant, states = []) {
        return { id, title, description, category, sizes, restVariant, states };
    }
    readonly property var buttons: ["1x1", "2x1", "2x2"]
    readonly property var kinds: [
        kind("clock", "Clock", "Current time", "Clock", ["1x1", "1x2", "2x1"], ["time", "seconds", "date"]),
        kind("calendarClock", "Clock with date", "Time and weekday", "Clock", ["2x2"], []),
        kind("calendar", "Calendar", "Today date", "Clock", ["2x2"], []),
        kind("battery", "Device charge", "Laptop, earbuds and case battery", "Battery", ["1x1", "2x1", "4x1", "2x2"], ["icon", "both", "percent", "ring"], ["charging", "low"]),
        kind("status", "Wi-Fi and charge", "Network and battery level in one slot", "Network", ["1x1", "2x1"], ["icon", "name"], ["charging", "low"]),
        kind("wifi", "Wi-Fi", "Connection and network name", "Network", buttons, ["icon"], ["connected", "disconnected"]),
        kind("bluetooth", "Bluetooth", "Connected devices", "Network", buttons, ["icon"], ["connected", "disconnected"]),
        kind("media", "Media player", "Cover art and current track", "Media", buttons.concat(["4x2"]), ["icon"], ["playing", "paused"]),
        kind("notifications", "Notifications", "Recent events", "System", buttons, ["icon"], ["dnd"]),
        kind("usage", "Limits", "Service usage", "Island", buttons.concat(["3x3"]), []),
        kind("workspaces", "Workspaces", "Workspaces of the active output", "Island", [], ["dots", "numbers"]),
        kind("equalizer", "Equalizer", "Sound level", "Media", [], [""]),
        kind("layout", "Layout", "Keyboard language", "System", [], ["code"]),
        kind("settings", "Settings", "Open shell settings", "System", buttons, [])
    ].concat(ModuleService.list.filter(entry => ModuleService.widget(entry.id)).map(entry => kind(entry.id, entry.name, "Shell module", "System", buttons, [""])))

    function homeComponent(id, span, rows, components) {
        if (!supports(id, true)) return null;
        if (id === "battery") {
            if (span >= 4) return components.batteryRow;
            if (span >= 2 && rows >= 2) return components.batterySquare;
            return span >= 2 ? components.batteryWide : components.batteryIcon;
        }
        if (id === "media" && span <= 2) return components.smallMedia;
        if (id === "usage" && span <= 2) return components.smallUsage;
        return components[id] ?? ModuleService.widget(id);
    }

    function find(id) { return kinds.find(entry => entry.id === id); }
    function supports(id, home) {
        const entry = find(id);
        return entry && (home ? entry.sizes : entry.restVariant).length > 0;
    }
}
