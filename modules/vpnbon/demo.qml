import QtQuick

QtObject {
    function demoState(variant) {
        if (variant === "1x1")
            return { glyph: "󰖂", value: "Off", label: "vpn off", tone: "dim", dot: true };
        if (variant === "2x1")
            return { glyph: "󰖂", value: "Starting", label: "api warming up", tone: "text", dot: true };
        if (variant === "2x2")
            return { glyph: "󰖂", value: "On", label: "↓ 1.2 MB/s · ↑ 240 KB/s", tone: "charge", dot: true };
        if (variant === "3x3")
            return {
                grid: { rows: 3, columns: 2 },
                cells: [
                    { text: "de-4", tone: "accent" }, { text: "24 ms", tone: "faint" },
                    { text: "nl-1", tone: "dim" }, { text: "31 ms", tone: "faint" },
                    { text: "↓ 1.2 MB/s", tone: "text" }, { text: "↑ 240 KB/s", tone: "text" }
                ]
            };
        return { glyph: "󰖂", value: "Degraded", label: "No API", tone: "warning", dot: true };
    }
}
