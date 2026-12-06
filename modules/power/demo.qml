import QtQuick

QtObject {
    readonly property var profiles: [
        { glyph: "󰌪", tone: "dim" },
        { glyph: "󰾅", tone: "accent" },
        { glyph: "󱐋", tone: "warning" }
    ]

    function demoState(variant) {
        const current = ({ "2x1": 1, "2x2": 2 })[variant] ?? 0;
        return { profiles, current };
    }
}
