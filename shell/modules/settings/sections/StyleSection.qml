import QtQuick
import qs.core
import qs.services

Section {
    id: root

    key: "style"
    group: "Look"
    title: "Style"
    glyph: "󰸌"
    subtitle: "Accent, surface, spacing and motion of the whole shell"
    groups: [
        {
            title: "Accent",
            key: "accent",
            rows: [
                {
                    type: "swatches",
                    key: "accent",
                    title: "Theme accent",
                    subtitle: "Every theme carries one accent; picking a swatch switches the theme and its colours",
                    searchText: "style accent colour color swatch palette theme",
                    items: () => Themes.themes.map(theme => ({ id: theme.id, color: theme.colors.primary, label: theme.name })),
                    read: () => Theme.name,
                    write: id => Themes.apply(id)
                }
            ]
        },
        {
            title: "Appearance",
            key: "appearance",
            rows: [
                {
                    type: "tiles",
                    key: "mode",
                    preview: "mode",
                    title: "Pane",
                    subtitle: "Light, dark or auto pane preview; the variant itself comes from the active theme",
                    searchText: "style appearance light dark auto mode theme",
                    items: () => [
                        { id: "light", label: "Light" },
                        { id: "dark", label: "Dark" },
                        { id: "auto", label: "Auto" }
                    ],
                    read: () => Settings.get("style.mode") ?? (Theme.light ? "light" : "dark"),
                    write: value => Settings.set("style.mode", value)
                }
            ]
        },
        {
            title: "Widgets",
            key: "widgets",
            rows: [
                {
                    type: "tiles",
                    key: "surface",
                    preview: "surface",
                    title: "Widget surface",
                    subtitle: "Cards behind the settings groups and the widget panels",
                    searchText: "style widget card surface filled tinted outline",
                    items: () => [
                        { id: "filled", label: "Filled" },
                        { id: "tinted", label: "Tinted" },
                        { id: "outline", label: "Outline" }
                    ],
                    read: () => Settings.get("style.surface") ?? "filled",
                    write: value => Settings.set("style.surface", value)
                }
            ]
        },
        {
            title: "Layout",
            key: "layout",
            rows: [
                {
                    type: "slider",
                    key: "spacing",
                    title: "Spacing",
                    subtitle: "Gaps between rows and cards, live on every section",
                    searchText: "style spacing gap density",
                    min: 0.8,
                    max: 1.4,
                    step: 0.05,
                    format: value => Math.round(value * 100) + "%",
                    read: () => Settings.get("style.spacing") ?? 1,
                    write: value => Settings.set("style.spacing", value)
                },
                {
                    type: "slider",
                    key: "radius",
                    title: "Corner radius",
                    subtitle: "Cards, rows and pills of the whole shell",
                    searchText: "style radius corners rounding",
                    min: 0.4,
                    max: 1.6,
                    step: 0.05,
                    format: value => Math.round(value * 100) + "%",
                    read: () => Settings.get("style.radius") ?? 1,
                    write: value => Settings.set("style.radius", value)
                },
                {
                    type: "slider",
                    key: "motion",
                    title: "Motion speed",
                    subtitle: "Animation time scale of every transition",
                    searchText: "style motion speed animation duration",
                    min: 0.5,
                    max: 2,
                    step: 0.1,
                    format: value => value.toFixed(1) + "x",
                    read: () => IslandConfig.get("motion.speed") ?? 1,
                    write: value => IslandConfig.set("motion.speed", value)
                }
            ]
        },
        {
            title: "Reset",
            key: "reset",
            rows: [
                {
                    type: "actions",
                    key: "reset",
                    title: "Reset the style",
                    subtitle: "Back to the shipped spacing, radii, surface and motion",
                    searchText: "style reset default",
                    actions: [{ glyph: "↺", label: "Reset", run: () => root.resetStyle() }]
                }
            ]
        }
    ]

    function resetStyle() {
        Settings.reset("style");
        IslandConfig.reset("motion.speed");
    }
}
