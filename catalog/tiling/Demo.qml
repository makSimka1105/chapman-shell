import QtQuick

QtObject {
    readonly property var presets: [
        { id: "halves", label: "Strip", glyph: "󰕴", columns: 3 },
        { id: "grid", label: "Grid", glyph: "󰕮", columns: 2 },
        { id: "tabs", label: "Tabs", glyph: "󰓩", columns: 1 },
        { id: "float", label: "Floating", glyph: "󰖲", columns: 0 }
    ]

    function demoState(variant) {
        const id = ({ "1x1": "halves", "2x1": "tabs", "2x2": "grid", "3x3": "float" })[variant] ?? variant;
        const preset = presets.find(entry => entry.id === id) ?? presets[0];
        return {
            preset: preset.id,
            columns: preset.columns,
            presets,
            glyph: preset.glyph,
            value: preset.label,
            label: preset.columns + " col",
            tone: "accent"
        };
    }
}
