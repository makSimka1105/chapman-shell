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
            Rectangle {
                anchors.fill: parent
                radius: Tokens.radiusRow
                color: zone.containsDrag ? Qt.alpha(Theme.accent, 0.16) : Theme.card
                border.width: zone.containsDrag ? 1 : 0
                border.color: Theme.accent
            }
            Column {
                id: column
                x: 8; y: 8; width: parent.width - 16
                Label { text: ["Left", "Center", "Right"][zone.index] }
                Repeater {
                    model: zone.items
                    Item {
                        id: entry
                        required property int index
                        required property var modelData
                        width: column.width; height: 28
                        Label {
                            id: chip
                            readonly property string zoneName: zone.modelData
                            readonly property int itemIndex: entry.index
                            x: 6
                            anchors.verticalCenter: parent.verticalCenter
                            text: entry.modelData.id
                            opacity: mouse.drag.active ? 0.35 : 1
                            Drag.active: mouse.drag.active
                            Drag.hotSpot.x: width / 2
                            Drag.hotSpot.y: height / 2
                            Rectangle {
                                parent: chip
                                anchors.fill: parent
                                anchors.margins: -4
                                z: -1
                                radius: Tokens.radiusChip
                                color: hover.hovered ? Qt.alpha(Theme.text, 0.1) : Theme.card
                                border.width: 1
                                border.color: Qt.alpha(Theme.text, 0.08)
                            }
                            HoverHandler { id: hover }
                            MouseArea {
                                id: mouse
                                anchors.fill: parent
                                anchors.margins: -4
                                cursorShape: Qt.PointingHandCursor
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
