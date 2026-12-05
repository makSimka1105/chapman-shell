function clock(variant) {
    if (variant === "with-date" || variant === "without-date")
        return { date: new Date(2026, 11, 5, 14, 35), withDate: variant === "with-date", rest: true };
    return null;
}

function status(variant) {
    return { rings: [{ glyph: "󰤨", level: 0.41, tone: "accent" }] };
}

function workspaces(variant) {
    return { capsules: [{ active: true, tone: "accent" }, { tone: "dim" }, { tone: "faint" }] };
}

function equalizer(variant) {
    return { levels: [0.35, 0.8, 0.55, 0.9] };
}

function layout(variant) {
    return { value: "EN", tone: "dim" };
}
