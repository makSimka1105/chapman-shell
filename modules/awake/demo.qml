import QtQuick

QtObject {
    function demoState(variant) {
        if (variant === "2x1")
            return { glyph: "󰅶", value: "Off", label: "sleep allowed", tone: "dim" };
        if (variant === "2x2")
            return { glyph: "󰅶", value: "On", label: "screen and lid held", tone: "charge", dot: true };
        return { glyph: "󰅶", value: "On", label: "keep awake", tone: "charge", dot: true };
    }
}
