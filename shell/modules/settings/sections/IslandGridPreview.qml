import QtQuick
import qs.core
import qs.services
import qs.widgets
import qs.widgets.grid

Item {
    id: previewRoot

    readonly property var legacy: ({ tiling: "chapman/tiling", lid: "chapman/lid", limits: "chapman/limits", ipad: "chapman/ipad" })

    implicitHeight: preview.implicitHeight + 12

    function tileName(id) {
        if (id === "settings")
            return "Settings";
        const entry = ModuleService.list.find(candidate => candidate.id === id);
        return entry ? entry.name : id;
    }

    EditableGrid {
        id: preview

        y: 6
        anchors.horizontalCenter: parent.horizontalCenter
        editMode: true
        sourceItems: (IslandConfig.data.home.tiles ?? []).map(tile => Object.assign({}, tile, { id: previewRoot.legacy[tile.id] ?? tile.id }))
        columns: IslandConfig.data.home.columns ?? 3
        cellWidth: IslandConfig.data.home.cell.width ?? 58
        cellHeight: IslandConfig.data.home.cell.height ?? 46
        gap: IslandConfig.data.home.gap ?? 8
        isAvailable: id => id === "settings" || ModuleService.widget(id) !== undefined
        delegate: previewTile
        commitHandler: items => IslandConfig.set("home.tiles", items)
        onRemoveRequested: index => IslandConfig.set("home.tiles", sourceItems.filter((tile, i) => i !== index))
    }

    Component {
        id: previewTile

        Rectangle {
            property var tileData: ({ id: "", span: 1 })

            radius: Tokens.radiusRow
            color: Theme.card

            Label {
                anchors.centerIn: parent
                width: parent.width - Tokens.spacingItem
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: previewRoot.tileName(parent.tileData.id)
                color: Theme.textDim
                font.pixelSize: Tokens.fontCaption
            }
        }
    }
}