import QtQuick

QtObject {
    function demoState(variant) {
        if (variant === "1x1")
            return { glyph: "󰖂", value: "Off", label: "vpn off", tone: "dim", dot: true };
        if (variant === "2x1")
            return { glyph: "󰖂", value: "Starting", label: "api warming up", tone: "text", dot: true };
        if (variant === "2x2")
            return { glyph: "󰖂", value: "On", label: "de-4 · ↓ 1.2 MB/s", tone: "charge", dot: true };
        return { glyph: "󰖂", value: "Degraded", label: "No API", tone: "warning", dot: true };
    }
}
