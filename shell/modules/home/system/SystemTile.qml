import QtQuick
import qs.core
import qs.services
import qs.widgets

Rectangle {
    id: root

    property string tileSize: "1x1"
    readonly property bool compact: tileSize === "1x1"
    readonly property bool large: tileSize === "2x2"

    default property alias content: body.data

    radius: Tokens.radiusRow
    color: Theme.card

    Item {
        id: body

        anchors.fill: parent
        anchors.margins: root.compact ? Tokens.spacingItem : Tokens.marginInner
    }
}
