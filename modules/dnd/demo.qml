import QtQuick

QtObject {
    function demoState(variant) {
        if (variant === "2x1")
            return { glyph: "󰂛", value: "On", label: "until 09:00", tone: "warning", dot: true };
        if (variant === "2x2")
            return { glyph: "󰂛", value: "Do not disturb", label: "until 09:00", tone: "warning", dot: true };
        return { glyph: "󰂚", value: "Off", label: "alerts on", tone: "dim" };
    }
}
