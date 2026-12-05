import QtQuick

QtObject {
    function demoState(variant) {
        switch (variant) {
        case "2x2":
        case "on-timed":
        case "timed":
            return { active: true, remaining: 1114, progress: 0.62, mode: "preset", bypassCount: 2, rings: [{ level: 0.62, tone: "accent", glyph: "󰂛" }] };
        case "2x1":
        case "3x3":
        case "indefinite":
            return { active: true, remaining: 0, progress: 0, mode: "indefinite", bypassCount: 0, glyph: "󰂛", value: "Indefinite", tone: "warning" };
        default:
            return { active: false, remaining: 0, progress: 0, mode: "indefinite", bypassCount: 0, glyph: "󰂚", value: "Off", tone: "dim" };
        }
    }
}
