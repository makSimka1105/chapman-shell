import QtQuick
import qs.core
import qs.services
import qs.widgets

Column {
    id: root

    required property string picker
    readonly property bool present: true
    readonly property string secondOutput: "HDMI-A-1"
    readonly property bool secondOn: Niri.workspaces.some(workspace => workspace.output === secondOutput)
    readonly property string tilingLabel: ({ halves: "Strip", grid: "Grid", tabs: "Tabs", float: "Float" })[Tiling.preset] ?? "Tiling"
    readonly property var builtin: ({ tiling: tiling, lid: lid, limits: limits, ipad: ipad, settings: settings })
    readonly property var tileIds: (IslandConfig.data.home.tiles ?? []).filter(id => builtin[id] !== undefined || ModuleService.widget(id) !== undefined)

    signal pageRequested(string page)
    signal pickerToggled(string name)

    spacing: Tokens.spacingRelaxed

    Grid {
        columns: 3
        spacing: Tokens.spacingItem

        Repeater {
            model: root.tileIds

            Loader {
                id: slot

                required property var modelData
                readonly property bool isModule: root.builtin[slot.modelData] === undefined
                sourceComponent: root.builtin[slot.modelData] ?? ModuleService.widget(slot.modelData)
                onLoaded: {
                    if (!slot.isModule)
                        return;
                    if (slot.item.moduleId !== undefined)
                        slot.item.moduleId = slot.modelData;
                    if (slot.item.moduleData !== undefined)
                        slot.item.moduleData = Qt.binding(() => ModuleService.data(slot.modelData));
                }
            }
        }
    }

    Component {
        id: tiling

        HomeTile {
            glyph: Tiling.glyph
            caption: root.tilingLabel
            glyphColor: Tiling.preset !== "none" ? Theme.accent : Theme.textDim
            captionColor: Tiling.preset !== "none" ? Theme.text : Theme.textDim
            onClicked: root.pickerToggled("tiling")
        }
    }

    Component {
        id: lid

        HomeTile {
            glyph: "󰛐"
            caption: "Lid"
            glyphColor: LidOpen.active ? Theme.accent : Theme.textDim
            captionColor: LidOpen.active ? Theme.text : Theme.textDim
            onClicked: LidOpen.toggle()
        }
    }

    Component {
        id: limits

        HomeTile {
            glyph: "󰄀"
            caption: "Limits"
            glyphColor: Theme.textDim
            captionColor: Theme.textDim
            onClicked: root.pageRequested("usage")
        }
    }

    Component {
        id: ipad

        HomeTile {
            glyph: "󰍺"
            caption: "iPad"
            glyphColor: root.secondOn ? Theme.accent : Theme.textDim
            captionColor: root.secondOn ? Theme.text : Theme.textDim
            onClicked: Spawn.run([Quickshell.env("HOME") + "/.local/bin/ipad", root.secondOn ? "off" : "on"])
        }
    }

    Component {
        id: settings

        HomeTile {
            glyph: "󰒓"
            caption: "Settings"
            glyphColor: Theme.textDim
            captionColor: Theme.textDim
            onClicked: Spawn.run(["qs", "-p", Quickshell.shellDir, "ipc", "call", "settings", "toggle"])
        }
    }
}
