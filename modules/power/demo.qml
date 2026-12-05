import QtQuick

QtObject {
    function demoState(variant) {
        if (variant === "2x1")
            return { glyph: "󰾅", value: "Balanced", label: "power profile", tone: "accent" };
        if (variant === "2x2")
            return { glyph: "󱐋", value: "Performance", label: "plugged in", tone: "warning", dot: true };
        return { glyph: "󰌪", value: "Saver", label: "on battery", tone: "dim" };
    }
}
