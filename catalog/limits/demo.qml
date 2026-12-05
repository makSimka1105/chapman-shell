import QtQuick

QtObject {
    readonly property var shares: ({ ok: 0.22, warn: 0.78, exhausted: 1 })
    readonly property var sizes: ({ "1x1": "ok", "2x1": "warn", "2x2": "exhausted" })

    function demoState(variant) {
        const name = sizes[variant] ?? variant;
        if (name === "exhausted")
            return { bars: [{ label: "OR", level: shares.exhausted, tone: "warning" }, { label: "gateway dead", level: 0, tone: "warning" }] };
        if (name === "warn")
            return { bars: [{ label: "OR", level: shares.warn, tone: "warning" }] };
        return { bars: [{ label: "OR", level: shares.ok, tone: "accent" }] };
    }
}