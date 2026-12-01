import QtQuick
import qs.core
import qs.services
import qs.widgets

Row {
    id: root
    spacing: Tokens.spacingItem
    Repeater {
        model: ["left", "center", "right"]
        DropArea {
            id: zone
            required property string modelData
            required property int index
            readonly property var items: IslandConfig.get("rest." + modelData + ".items") ?? []
            width: (root.width - 2 * root.spacing) / 3
            height: Math.max(100, column.height + 16)
            onDropped: event => {
                const source = event.source;
                if (source.zoneName === modelData)
                    return;
                const rest = Object.assign({}, IslandConfig.get("rest"));
                const from = rest[source.zoneName];
                rest[modelData] = Object.assign({}, rest[modelData], { items: [...items, from.items[source.itemIndex]] });
                rest[source.zoneName] = Object.assign({}, from, { items: from.items.filter((item, i) => i !== source.itemIndex) });
                Qt.callLater(() => IslandConfig.set("rest", rest));
            }
            Rectangle { anchors.fill: parent; radius: Tokens.radiusRow; color: zone.containsDrag ? Theme.faint : Theme.card }
            Column {
                id: column
                x: 8; y: 8; width: parent.width - 16
                Label { text: ["Слева", "Центр", "Справа"][zone.index] }
                Repeater {
                    model: zone.items
                    Item {
                        id: entry
                        required property int index
                        required property var modelData
                        width: column.width; height: 30
                        Label {
                            id: chip
                            readonly property string zoneName: zone.modelData
                            readonly property int itemIndex: entry.index
                            text: entry.modelData.id
                            Drag.active: mouse.drag.active
                            Drag.hotSpot.x: width / 2
                            Drag.hotSpot.y: height / 2
                            MouseArea {
                                id: mouse
                                anchors.fill: parent
                                drag.target: chip
                                onReleased: { chip.Drag.drop(); chip.x = 0; chip.y = 0; }
                            }
                        }
                    }
                }
            }
        }
    }
}
