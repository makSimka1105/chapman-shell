import QtQuick
import "month.js" as Month

QtObject {
    readonly property var month: ({ year: 2026, month: 11, day: 5, event: 11, weekend: [0, 6] })
    readonly property var dates: Month.cells(month.year, month.month)
    readonly property int rows: Math.ceil(dates.length / 7)

    function weekday(day) {
        return new Date(month.year, month.month, day).getDay();
    }

    function weekend(day) {
        return month.weekend.includes(weekday(day));
    }

    function tone(day, bars) {
        if (day === month.day)
            return "accent";
        if (weekend(day))
            return bars ? "faint" : "dim";
        return bars ? "dim" : "text";
    }

    function bars() {
        return dates.map(day => day === 0 ? ({}) : ({ tone: tone(day, true) }));
    }

    function days() {
        return dates.map(day => day === 0 ? ({}) : ({ tone: tone(day, false), text: String(day), ring: day === month.day, dot: day === month.event, dotTone: "warning" }));
    }

    property Component extra: Component { CalendarExtra {} }
    readonly property var extraVariants: ({ "2x1:week": "week", "2x2:agenda": "agenda", "3x3": "year" })

    function demoComponent(variant) {
        return extraVariants[variant] ? extra : null;
    }

    function demoState(variant) {
        if (extraVariants[variant])
            return { variant: extraVariants[variant], date: new Date(month.year, month.month, month.day), events: ["Design review", "Train to Espoo", "Team lunch"] };
        if (variant === "2x1")
            return { grid: { rows: rows, columns: 7, bar: true }, cells: bars() };
        if (variant === "2x2")
            return { grid: { rows: rows, columns: 7 }, header: Month.weekdays(), cells: days() };
        return { glyph: "󰃭", value: String(month.day), label: new Date(month.year, month.month, month.day).toLocaleDateString(Qt.locale(), "MMM"), tone: "accent", dot: month.event > 0 };
    }
}
