import QtQuick
import qs.services

Section {
    key: "notifications"
    group: "System"
    title: "Notifications"
    glyph: "󰂚"
    subtitle: "Do not disturb, history and display time"
    groups: [
        {
            title: "Mode",
            rows: [
                {
                    type: "toggle",
                    path: "notifications.dnd",
                    title: "Do not disturb",
                    subtitle: "Critical notifications always arrive",
                    searchText: "dnd do not disturb silence notifications"
                }
            ]
        },
        {
            title: "History",
            rows: [
                {
                    type: "info",
                    title: "Notifications in history",
                    searchText: "notification history counter",
                    read: () => String(Notifications.history.length)
                },
                {
                    type: "actions",
                    title: "Clear history",
                    subtitle: "Remove all saved notifications",
                    searchText: "clear history remove",
                    actions: [
                        { glyph: "󰆴", label: "Clear", run: () => Notifications.clear() }
                    ]
                }
            ]
        },
        {
            title: "Display time",
            rows: [
                {
                    type: "slider",
                    path: "notifications.timeout.low",
                    title: "Low urgency",
                    searchText: "timeout display time low notifications",
                    min: 500,
                    max: 10000,
                    step: 250,
                    format: value => (value / 1000).toFixed(1) + " s"
                },
                {
                    type: "slider",
                    path: "notifications.timeout.normal",
                    title: "Normal urgency",
                    searchText: "timeout display time normal notifications",
                    min: 500,
                    max: 10000,
                    step: 250,
                    format: value => (value / 1000).toFixed(1) + " s"
                },
                {
                    type: "slider",
                    path: "notifications.timeout.critical",
                    title: "Critical urgency",
                    searchText: "timeout display time critical notifications",
                    min: 500,
                    max: 10000,
                    step: 250,
                    format: value => (value / 1000).toFixed(1) + " s"
                }
            ]
        }
    ]
}