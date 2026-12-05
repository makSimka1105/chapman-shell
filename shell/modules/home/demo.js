const batteryDevices = [
    { icon: "laptop", level: 0.62, charging: true, tone: "charge" },
    { icon: "pod-left", level: 0.41, charging: false, tone: "accent" },
    { icon: "pod-right", level: 1, charging: false, tone: "text" },
    { icon: "pods-case", level: 0.12, charging: false, tone: "warning" },
    { icon: "headphones", level: 0, charging: false, tone: "faint" }
];

const usageWindows = [
    { label: "OR", level: 0.22, tone: "accent" },
    { label: "5h", level: 0.78, tone: "warning" },
    { label: "7d", level: 1, tone: "warning" }
];

function battery(variant) {
    const counts = { "1x1": 1, "2x1": 2, "4x1": 5, "2x2": 4 };
    if (counts[variant] !== undefined)
        return { rings: batteryDevices.slice(0, counts[variant]) };
    if (variant === "percent")
        return { value: "62%", tone: "charge" };
    return { rings: [batteryDevices[0]] };
}

function usage(variant) {
    const shown = { "1x1": [usageWindows[0]], "2x1": [usageWindows[1]], "2x2": [usageWindows[2]] };
    return { bars: shown[variant] ?? usageWindows };
}

function media(variant) {
    if (variant === "1x1" || variant === "icon")
        return { glyph: "󰝚", tone: "accent" };
    return { cover: true, value: "Midnight City", label: "M83", tone: "accent" };
}

function clock(variant) {
    if (variant === "seconds")
        return { value: "14:35:08", tone: "text" };
    if (variant === "date")
        return { value: "Mon 5 Dec", tone: "text" };
    if (variant === "1x2")
        return { value: "14:35", label: "Mon 5 Dec", tone: "text" };
    return { value: "14:35", tone: "text" };
}

function calendarClock(variant) {
    return { value: "14:35", label: "Monday 5", tone: "text" };
}

function calendar(variant) {
    return { value: "5", label: "December", tone: "accent" };
}

function wifi(variant) {
    if (variant === "1x1")
        return { glyph: "󰤨", label: "Wi-Fi", tone: "accent" };
    return { glyph: "󰤨", value: "Wi-Fi", label: "home-5g", tone: "accent" };
}

function bluetooth(variant) {
    return { glyph: "󰂱", value: "BT", label: "AirPods 62%", tone: "accent" };
}

function notifications(variant) {
    return { glyph: "󰂚", value: "2", label: "Signal, Mail", tone: "accent" };
}

function settings(variant) {
    return { glyph: "󰒓", value: "Settings", tone: "dim" };
}
