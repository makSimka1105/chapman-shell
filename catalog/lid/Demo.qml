import QtQuick

QtObject {
    function demoState(variant) {
        const policy = ({ "1x1": "suspend", "2x1": "lock", "2x2": "ignore", "3x3": "lock" })[variant] ?? variant;
        return {
            policy,
            active: policy === "ignore",
            inhibitor: policy === "ignore" ? "active" : "inactive",
            glyph: "󰛐",
            value: policy,
            label: "Lid policy",
            tone: policy === "ignore" ? "accent" : "dim"
        };
    }
}
