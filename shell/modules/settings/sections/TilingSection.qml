import QtQuick
import qs.services

Section {
    key: "tiling"
    group: "Desktop"
    title: "Tiling"
    glyph: "󰭮"
    subtitle: "Window layout presets"
    groups: [
        {
            title: "Layout",
            rows: [
                {
                    type: "choice",
                    title: "Preset of the current workspace",
                    subtitle: "Picking it again restores the previous windows",
                    searchText: "tiling layout preset windows strip grid tabs float",
                    options: () => Tiling.presets,
                    read: () => Tiling.preset,
                    write: id => Tiling.apply(id)
                },
                {
                    type: "actions",
                    title: "Restore windows",
                    searchText: "restore reset window layout",
                    actions: [
                        { glyph: "↺", label: "Restore", run: () => Tiling.restore() }
                    ]
                }
            ]
        }
    ]
}