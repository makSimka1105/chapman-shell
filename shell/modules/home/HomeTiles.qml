import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.widgets
import qs.widgets.grid

EditableGrid {
    id: root

    required property string picker
    readonly property bool present: true
    readonly property var builtin: ({ settings: settings })
    readonly property var legacy: ({ tiling: "chapman/tiling", lid: "chapman/lid", limits: "chapman/limits", ipad: "chapman/ipad" })
    readonly property var tiles: (IslandConfig.data.home.tiles ?? []).map(tile => Object.assign({}, tile, { id: root.legacy[tile.id] ?? tile.id }))

    signal pageRequested(string page)
    signal pickerToggled(string name)

    editMode: IslandConfig.homeEditing
    sourceItems: root.tiles
    columns: IslandConfig.data.home.columns ?? 3
    cellWidth: IslandConfig.data.home.cell.width ?? 58
    cellHeight: IslandConfig.data.home.cell.height ?? 46
    gap: IslandConfig.data.home.gap ?? 8
    isAvailable: id => root.builtin[id] !== undefined || ModuleService.widget(id) !== undefined
    delegate: tileContent
    commitHandler: items => IslandConfig.set("home.tiles", items)
    onRemoveRequested: index => IslandConfig.set("home.tiles", root.tiles.filter((tile, i) => i !== index))

    Component.onCompleted: IslandConfig.editGrid = root

    Component {
        id: tileContent

        Item {
            id: content

            property var tileData: ({ id: "", span: 1 })
            readonly property bool isModule: root.builtin[content.tileData.id] === undefined

            Loader {
                id: loader

                anchors.fill: parent
                sourceComponent: root.builtin[content.tileData.id] ?? ModuleService.widget(content.tileData.id)
                onLoaded: {
                    if (!content.isModule)
                        return;
                    if (loader.item.moduleId !== undefined)
                        loader.item.moduleId = content.tileData.id;
                    if (loader.item.moduleData !== undefined)
                        loader.item.moduleData = Qt.binding(() => ModuleService.data(content.tileData.id));
                }
            }

            Connections {
                target: loader.item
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