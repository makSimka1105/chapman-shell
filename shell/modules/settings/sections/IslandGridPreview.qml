import QtQuick
import qs.core
import qs.services
import qs.widgets
import qs.widgets.grid

Item {
    id: previewRoot

    implicitHeight: preview.implicitHeight + 12

    EditableGrid {
        id: preview

        y: 6
        anchors.horizontalCenter: parent.horizontalCenter
        editMode: true
        sourceItems: IslandConfig.homeItems
        columns: IslandConfig.data.home.columns ?? 10
        cellWidth: IslandConfig.data.home.cell.width ?? 58
        cellHeight: IslandConfig.data.home.cell.height ?? 46
        gap: IslandConfig.data.home.gap ?? 8
        isAvailable: item => item.enabled !== false && (item.id === "settings" || ModuleService.widget(item.id) !== undefined || ["media", "clock", "battery", "links", "usage"].indexOf(item.id) >= 0)
        delegate: previewTile
        commitHandler: items => IslandConfig.setHomeItems(items)
        onRemoveRequested: index => IslandConfig.setHomeItems(IslandConfig.homeItems.filter((item, i) => i !== index))
    }

    Component {
        id: previewTile

        Rectangle {
            property var tileData: ({ id: "", span: 1, rowSpan: 1 })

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

    function tileName(id) {
        const names = { media: "Медиа", clock: "Часы", battery: "Батарея", links: "Ссылки", usage: "Usage", settings: "Settings" };
        if (names[id] !== undefined)
            return names[id];
        const entry = ModuleService.list.find(candidate => candidate.id === id);
        return entry ? entry.name : id;
    }
}
