import QtQuick

QtObject {
    function demoState(variant) {
        if (variant === "2x1")
            return { glyph: "󰌌", value: "RU", label: "ЙЦУКЕН", tone: "accent" };
        if (variant === "2x2")
            return { capsules: [{ active: true, tone: "accent" }, { tone: "dim" }] };
        return { glyph: "󰌌", value: "EN", label: "qwerty", tone: "accent" };
    }
}
