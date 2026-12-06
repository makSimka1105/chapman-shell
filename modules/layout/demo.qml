import QtQuick

QtObject {
    readonly property var presets: [
        { id: "halves", label: "Strip", glyph: "󰕴" },
        { id: "grid", label: "Grid", glyph: "󰕮" },
        { id: "tabs", label: "Tabs", glyph: "󰓩" },
        { id: "float", label: "Floating", glyph: "󰖲" }
    ]
    readonly property var codes: ({ "1x1": "EN", "2x1": "RU", "2x2": "EN", "3x3": "EN" })

    function demoState(variant) {
        const preset = variant === "3x3" ? "grid" : "halves";
        return { code: codes[variant] ?? "EN", preset, presets, choose() {} };
    }
}
