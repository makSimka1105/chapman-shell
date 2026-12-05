import QtQuick

QtObject {
    function demoState(variant) {
        switch (variant) {
        case "2x1":
        case "on":
            return { active: true, remaining: 0, progress: 0, mode: "indefinite", glyph: "󰅶", value: "On", tone: "charge" };
        case "2x2":
        case "running":
            return { active: true, remaining: 754, progress: 0.63, mode: "preset", rings: [{ level: 0.63, tone: "accent", glyph: "󰅶" }] };
        case "3x3":
        case "expired":
            return { active: false, remaining: 0, progress: 0, mode: "expired", glyph: "󰅶", value: "Expired", label: "15 / 30 / 60 / \u221e", tone: "warning" };
        default:
            return { active: false, remaining: 0, progress: 0, mode: "indefinite", glyph: "󰅶", value: "Off", tone: "dim" };
        }
    }
}
