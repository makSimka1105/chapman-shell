import QtQuick

QtObject {
    readonly property var month: ({ year: 2026, month: 11, day: 5, event: 11, weekend: [0, 6] })

    function weekday(day) {
        return new Date(month.year, month.month, day).getDay();
    }

    function weekTones() {
        const monday = month.day - ((weekday(month.day) + 6) % 7);
        const tones = [];
        for (let offset = 0; offset < 7; offset++) {
            const day = monday + offset;
            if (day === month.day)
                tones.push({ active: true, tone: "accent" });
            else if (month.weekend.includes(weekday(day)))
                tones.push({ tone: "faint" });
            else
                tones.push({ tone: "dim" });
        }
        return tones;
    }

    function demoState(variant) {
        if (variant === "2x1")
            return { capsules: weekTones() };
        if (variant === "2x2")
            return { rings: [{ glyph: String(month.day), level: 1, tone: "accent" }] };
        return { glyph: "󰃭", value: String(month.day), label: new Date(month.year, month.month, month.day).toLocaleDateString(Qt.locale(), "MMM"), tone: "accent", dot: month.event > 0 };
    }
}
