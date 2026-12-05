const batteryDevices = [
    { icon: "laptop", level: 0.62, state: "charging", tone: "charge", charging: true },
    { icon: "pod-left", level: 0.41, state: "discharging", tone: "accent" },
    { icon: "pod-right", level: 1, state: "full", tone: "text" },
    { icon: "pods-case", level: 0.12, state: "low", tone: "warning" },
    { icon: "headphones", level: 0, state: "offline", tone: "dim", dashed: true }
];

const batteryCounts = { "1x1": 1, "2x1": 2, "2x2": 4, "3x3": 5, "4x1": 5 };

const usageWindows = [
    { label: "OR", level: 0.22, tone: "accent" },
    { label: "5h", level: 0.78, tone: "warning" },
    { label: "7d", level: 1, tone: "warning" }
];

function battery(variant) {
    if (variant === "percent")
        return { value: "62%", tone: "charge" };
    return { rings: batteryDevices.slice(0, batteryCounts[variant] ?? 1) };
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
    if (variant === "time")
        return { value: "14:35", tone: "text" };
    const [size, flag] = variant.split(":");
    return { date: new Date(2026, 11, 5, 14, 35), size, withDate: flag !== "without-date" };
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
    if (variant === "2x2" || variant === "3x3") {
        return { size: variant, entries: [
            { glyph: "󰍨", title: "Signal", body: "Mira sent a message\nMeet by the station?", urgency: "normal" },
            { glyph: "󰇮", title: "Mail", body: "The weekly report is ready\nThree updates to review", urgency: "low" },
            { glyph: "󰀪", title: "Backups", body: "The backup did not finish\nReconnect the drive", urgency: "critical" }
        ] };
    }
    return { glyph: "󰂚", value: "2", label: "Signal, Mail", tone: "accent", bg: variant !== "2x1" };
}

const settingsLinks = [
    { section: "wifi", glyph: "󰤨", label: "Wi-Fi" },
    { section: "bluetooth", glyph: "󰂯", label: "Bluetooth" },
    { section: "displays", glyph: "󰍹", label: "Displays" },
    { section: "sound", glyph: "󰕾", label: "Sound" },
    { section: "battery", glyph: "󰁹", label: "Battery" },
    { section: "appearance", glyph: "󰏘", label: "Appearance" }
];

function settings(variant) {
    if (variant === "2x2" || variant === "3x3")
        return { size: variant, links: settingsLinks };
    return { glyph: "󰒓", value: "Settings", tone: "dim", bg: variant !== "2x1" };
}
