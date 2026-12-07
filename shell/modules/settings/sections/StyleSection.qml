import QtQuick
import qs.core
import qs.services

Section {
    id: root

    key: "style"
    group: "Look"
    title: "Style"
    glyph: "󰸌"
    subtitle: "Accent, surface, geometry, glass and motion of the whole shell"
    pages: [
        {
            key: "shell",
            title: "Shell",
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
                    title: "Widgets",
                    key: "widgets",
                    rows: [
                        {
                            type: "tiles",
                            key: "surface",
                            path: "style.surface",
                            fallback: "filled",
                            title: "Widget surface",
                            subtitle: "Cards behind the settings groups and the widget panels",
                            searchText: "style widget card surface filled tinted outline",
                            items: () => [
                                { id: "filled", label: "Filled" },
                                { id: "tinted", label: "Tinted" },
                                { id: "outline", label: "Outline" }
                            ]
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
                            path: "style.spacing",
                            fallback: 1,
                            title: "Row density",
                            subtitle: "Scales the shell rows and cards on top of the window gaps from Geometry",
                            searchText: "style spacing gap density rows shell",
                            min: 0.8,
                            max: 1.4,
                            step: 0.05,
                            format: value => Math.round(value * 100) + "%"
                        },
                        {
                            type: "slider",
                            key: "radius",
                            path: "style.radius",
                            fallback: 1,
                            title: "Card rounding",
                            subtitle: "Scales the shell cards on top of the window corner radius from Geometry",
                            searchText: "style radius corners rounding cards shell",
                            min: 0.4,
                            max: 1.6,
                            step: 0.05,
                            format: value => Math.round(value * 100) + "%"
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
        },
        {
            key: "geometry",
            title: "Geometry",
            groups: [
                {
                    title: "Geometry",
                    key: "geometry",
                    rows: [
                        {
                            type: "slider",
                            key: "corner-radius",
                            title: "Corner radius",
                            subtitle: "Window corners in niri and the cards of the shell",
                            searchText: "style geometry corner radius rounding window",
                            min: 0,
                            max: 32,
                            step: 1,
                            format: value => Math.round(value) + " px",
                            read: () => Appearance.value("geometry.corner_radius"),
                            write: value => Appearance.set("geometry.corner_radius", value)
                        },
                        {
                            type: "slider",
                            key: "window-gap",
                            title: "Gaps",
                            subtitle: "Space between windows and between windows and the screen edges",
                            searchText: "style geometry gaps spacing windows",
                            min: 0,
                            max: 64,
                            step: 1,
                            format: value => Math.round(value) + " px",
                            read: () => Appearance.value("geometry.gap"),
                            write: value => Appearance.set("geometry.gap", value)
                        },
                        {
                            type: "slider",
                            key: "strut-top",
                            title: "Top strut",
                            subtitle: "Extra margin at the top edge on top of the gaps",
                            searchText: "style geometry strut top margin",
                            min: 0,
                            max: 48,
                            step: 1,
                            format: value => Math.round(value) + " px",
                            read: () => Appearance.value("geometry.struts.top"),
                            write: value => Appearance.set("geometry.struts.top", value)
                        },
                        {
                            type: "slider",
                            key: "strut-left",
                            title: "Left strut",
                            subtitle: "Extra margin at the left edge on top of the gaps",
                            searchText: "style geometry strut left margin",
                            min: 0,
                            max: 48,
                            step: 1,
                            format: value => Math.round(value) + " px",
                            read: () => Appearance.value("geometry.struts.left"),
                            write: value => Appearance.set("geometry.struts.left", value)
                        },
                        {
                            type: "slider",
                            key: "strut-right",
                            title: "Right strut",
                            subtitle: "Extra margin at the right edge on top of the gaps",
                            searchText: "style geometry strut right margin",
                            min: 0,
                            max: 48,
                            step: 1,
                            format: value => Math.round(value) + " px",
                            read: () => Appearance.value("geometry.struts.right"),
                            write: value => Appearance.set("geometry.struts.right", value)
                        },
                        {
                            type: "slider",
                            key: "strut-bottom",
                            title: "Bottom strut",
                            subtitle: "Extra margin at the bottom edge on top of the gaps",
                            searchText: "style geometry strut bottom margin",
                            min: 0,
                            max: 48,
                            step: 1,
                            format: value => Math.round(value) + " px",
                            read: () => Appearance.value("geometry.struts.bottom"),
                            write: value => Appearance.set("geometry.struts.bottom", value)
                        },
                        {
                            type: "slider",
                            key: "border-width",
                            title: "Window border",
                            subtitle: "Outline around every window, off at zero",
                            searchText: "style geometry border outline width",
                            min: 0,
                            max: 4,
                            step: 1,
                            format: value => Math.round(value) + " px",
                            read: () => Appearance.value("geometry.border_width"),
                            write: value => Appearance.set("geometry.border_width", value)
                        },
                        {
                            type: "slider",
                            key: "focus-ring-width",
                            title: "Focus ring",
                            subtitle: "Ring around the focused window",
                            searchText: "style geometry focus ring width",
                            min: 0,
                            max: 4,
                            step: 1,
                            format: value => Math.round(value) + " px",
                            read: () => Appearance.value("geometry.focus_ring_width"),
                            write: value => Appearance.set("geometry.focus_ring_width", value)
                        }
                    ]
                }
            ]
        },
        {
            key: "glass",
            title: "Glass",
            groups: [
                {
                    title: "Glass",
                    key: "glass",
                    rows: [
                        {
                            type: "slider",
                            key: "glass-opacity",
                            title: "Glass opacity",
                            subtitle: "Background transparency of the glass windows, the terminal and the shell cards",
                            searchText: "style glass opacity transparency alpha",
                            min: 0.2,
                            max: 1,
                            step: 0.02,
                            format: value => Math.round(value * 100) + "%",
                            read: () => Appearance.value("glass.opacity"),
                            write: value => Appearance.set("glass.opacity", value)
                        },
                        {
                            type: "toggle",
                            key: "glass-blur",
                            title: "Blur behind glass",
                            subtitle: "Windows and the terminal; the shell paints translucent cards without a blur",
                            searchText: "style glass blur background",
                            read: () => Appearance.value("glass.blur"),
                            write: value => Appearance.set("glass.blur", value)
                        },
                        {
                            type: "slider",
                            key: "glass-blur-radius",
                            title: "Blur intensity",
                            subtitle: "Reaches the terminal; niri keeps the blur passes of the theme and has no radius",
                            searchText: "style glass blur radius reach intensity",
                            min: 0,
                            max: 48,
                            step: 1,
                            format: value => Math.round(value) + " px",
                            read: () => Appearance.value("glass.blur_radius"),
                            write: value => Appearance.set("glass.blur_radius", value)
                        }
                    ]
                },
                {
                    title: "Reset",
                    key: "appearance-reset",
                    rows: [
                        {
                            type: "actions",
                            key: "appearance-reset",
                            title: "Reset geometry and glass",
                            subtitle: "Back to the shipped corners, gaps, struts, borders and glass",
                            searchText: "style appearance reset default geometry glass",
                            actions: [{ glyph: "󰑓", label: "Reset appearance", run: () => Appearance.reset() }]
                        },
                        {
                            type: "info",
                            key: "appearance-notice",
                            title: "Last apply",
                            subtitle: "Every change renders niri, the terminal and the other theme targets",
                            searchText: "style appearance schema targets reload notice",
                            read: () => Appearance.notice === "" ? "In sync" : Appearance.notice
                        }
                    ]
                }
            ]
        }
    ]

    function resetStyle() {
        Settings.reset("style");
        IslandConfig.reset("motion.speed");
    }
}