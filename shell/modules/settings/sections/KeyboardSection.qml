import QtQuick
import qs.core
import qs.services

Section {
    key: "keyboard"
    group: "Hardware"
    title: "Keyboard"
    glyph: "󰌌"
    subtitle: "Input layouts"
    groups: [
        {
            title: "Layout",
            rows: [
                {
                    type: "choice",
                    title: "Keyboard layout",
                    subtitle: "Switched through niri",
                    searchText: "keyboard layout language switch",
                    options: () => Compositor.layouts.map((name, index) => ({ id: String(index), label: name })),
                    read: () => String(Compositor.layoutIndex),
                    write: id => Spawn.run(["niri", "msg", "action", "switch-layout", id])
                }
            ]
        }
    ]
}