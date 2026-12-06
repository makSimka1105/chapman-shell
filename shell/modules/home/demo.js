// the demo day is today so a preview and the live board can be compared band for band on any
// date: the time of day is fixed, the digits are tabular, so the digits keep their width
const demoMoment = new Date();
demoMoment.setHours(14, 35, 0, 0);

const batteryDevices = [
    { icon: "laptop", level: 0.62, state: "charging", tone: "charge", charging: true },
    { icon: "pod-left", level: 0.41, state: "discharging", tone: "accent" },
    { icon: "pod-right", level: 1, state: "full", tone: "text" },
    { icon: "pods-case", level: 0.12, state: "low", tone: "warning" },
    { icon: "headphones", level: 0, state: "offline", tone: "dim", dashed: true },
    { icon: "", level: 0, state: "offline", tone: "dim" }
];

const batteryCounts = { "1x1": 1, "2x1": 1, "2x2": 4, "3x3": 6, "4x1": 5 };

const usageSources = { codex: [0.22, 0.92], openrouter: [10, 46], gateway: "active" };

const settingsLinks = [
    { section: "wifi", glyph: "󰤨", label: "Wi-Fi" },
    { section: "bluetooth", glyph: "󰂯", label: "Bluetooth" },
    { section: "displays", glyph: "󰍹", label: "Displays" },
    { section: "sound", glyph: "󰕾", label: "Sound" },
    { section: "battery", glyph: "󰁹", label: "Battery" },
    { section: "appearance", glyph: "󰏘", label: "Appearance" }
];

function battery(variant) {
    const rings = batteryDevices.slice(0, batteryCounts[variant] ?? 1);
    return { rings, value: "62%", detail: "1h 20m" };
}

function usage(variant) {
    const resets = demoMoment.getTime() + 2 * 3600000;
    return {
        sources: {
            codex: { live: { windows: [{ id: "five_hour", used: usageSources.codex[0], resets_at: resets }, { id: "seven_day", used: usageSources.codex[1], resets_at: resets }] } },
            openrouter: { live: { spend: usageSources.openrouter[0], limit: usageSources.openrouter[1] } },
            "qwen-token-plan": { live: { state: usageSources.gateway, models: 4 } }
        }
    };
}

function media(variant) {
    return { title: "Midnight City", artist: "M83", playing: true, progress: 0.42 };
}

function clock(variant) {
    const [size, flag] = variant.split(":");
    return { date: demoMoment, size, withDate: flag !== "without-date" };
}

function calendarClock(variant) {
    return { date: demoMoment, size: "2x2", calendar: true };
}

function calendar(variant) {
    return { date: demoMoment };
}

function wifi(variant) {
    return { active: true, glyph: "󰤨", label: "Wi-Fi", title: "Wi-Fi", caption: "home-5g" };
}

function bluetooth(variant) {
    return { active: true, glyph: "󰂱", label: "BT", title: "Bluetooth", caption: "AirPods 62%" };
}

function notifications(variant) {
    if (variant === "2x2" || variant === "3x3") {
        return { size: variant, entries: [
            { glyph: "󰍨", title: "Signal", body: "Mira sent a message\nMeet by the station?", urgency: "normal" },
            { glyph: "󰇮", title: "Mail", body: "The weekly report is ready\nThree updates to review", urgency: "low" },
            { glyph: "󰀪", title: "Backups", body: "The backup did not finish\nReconnect the drive", urgency: "critical" }
        ] };
    }
    return { active: true, glyph: "󰂚", label: "2", title: "2 new", caption: "Signal, Mail" };
}

function settings(variant) {
    if (variant === "2x2" || variant === "3x3")
        return { size: variant, links: settingsLinks };
    return { glyph: "󰒓", caption: "Settings" };
}
