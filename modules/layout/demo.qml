import QtQuick

QtObject {
    function demoState(variant) {
        if (variant === "2x1")
            return { glyph: "󰌌", value: "RU", label: "ЙЦУКЕН", tone: "accent" };
        if (variant === "2x2")
            return { capsules: [{ active: true, tone: "accent" }, { tone: "dim" }] };
        if (variant === "3x3")
            return {
                grid: { rows: 2, columns: 2 },
                cells: [
                    { text: "Strip", tone: "accent" }, { text: "Grid", tone: "dim" },
                    { text: "Tabs", tone: "dim" }, { text: "Float", tone: "dim" }
                ]
            };
        return { glyph: "󰌌", value: "EN", label: "qwerty", tone: "accent" };
    }
}
