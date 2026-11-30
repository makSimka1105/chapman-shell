import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.widgets

Column {
    id: root

    required property string picker
    readonly property bool present: true
    readonly property var builtin: ({ settings: settings })
    readonly property var legacy: ({ tiling: "chapman/tiling", lid: "chapman/lid", limits: "chapman/limits", ipad: "chapman/ipad" })
    readonly property var tileIds: (IslandConfig.data.home.tiles ?? []).map(id => legacy[id] ?? id).filter(id => builtin[id] !== undefined || ModuleService.widget(id) !== undefined)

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

                Connections {
                    target: slot.item
                    ignoreUnknownSignals: true
                    function onPickerToggled(name) {
                        root.pickerToggled(name);
                    }
                    function onPageRequested(page) {
                        root.pageRequested(page);
                    }
                }
            }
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
