import QtQuick

QtObject {
    function demoState(variant) {
        if (variant === "2x2")
            return { glyph: "󰍺", value: "Connected", label: "HDMI-A-1 1.5x · sunshine active", tone: "charge" };
        if (variant === "3x3")
            return {
                grid: { rows: 4, columns: 2 },
                cells: [
                    { text: "Sunshine", tone: "dim" }, { text: "active", tone: "charge" },
                    { text: "Output", tone: "dim" }, { text: "on", tone: "text" },
                    { text: "Latency", tone: "dim" }, { text: "12 ms", tone: "accent" },
                    { text: "Battery", tone: "dim" }, { text: "74%", tone: "text" }
                ]
            };
        if (variant === "1x1")
            return { glyph: "󰍺", value: "Off", label: "iPad", tone: "dim" };
        return { glyph: "󰍺", value: "Disconnected", label: "sunshine inactive", tone: "warning" };
    }
}
