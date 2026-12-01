import QtQuick
import qs.core
import qs.services
import qs.widgets
import qs.widgets.grid

Item {
    id: previewRoot

    readonly property real fitScale: width > 0 ? Math.min(1, width / preview.implicitWidth) : 1

    implicitHeight: preview.implicitHeight * fitScale + 12

    Item {
        y: 6
        anchors.horizontalCenter: parent.horizontalCenter
        width: preview.implicitWidth * previewRoot.fitScale
        height: preview.implicitHeight * previewRoot.fitScale

        EditableGrid {
            id: preview

            transform: Scale {
                xScale: previewRoot.fitScale
                yScale: previewRoot.fitScale
            }
            editMode: true
            sourceItems: IslandConfig.homeItems
            columns: IslandConfig.data.home.columns ?? 10
            cellWidth: IslandConfig.data.home.cell.width ?? 58
            cellHeight: IslandConfig.data.home.cell.height ?? 46
            gap: IslandConfig.data.home.gap ?? 8
            isAvailable: item => item.enabled !== false && (item.id !== "media" || Media.active) && (item.id === "settings" || ModuleService.widget(item.id) !== undefined || ["media", "calendarClock", "clock", "battery", "wifi", "bluetooth", "notifications", "usage"].indexOf(item.id) >= 0)
            delegate: previewTile
            commitHandler: items => IslandConfig.setHomeItems(items)
            onRemoveRequested: index => IslandConfig.setHomeItems(IslandConfig.homeItems.filter((item, i) => i !== index))
        }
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
        const names = { media: "Медиа", clock: "Часы", calendarClock: "Часы с датой", battery: "Батарея", wifi: "Wi-Fi", bluetooth: "Bluetooth", notifications: "Уведомления", usage: "Usage", settings: "Settings" };
        if (names[id] !== undefined)
            return names[id];
        const entry = ModuleService.list.find(candidate => candidate.id === id);
        return entry ? entry.name : id;
    }
}