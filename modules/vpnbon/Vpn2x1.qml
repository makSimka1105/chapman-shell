import QtQuick
import qs.core
import qs.services
import qs.widgets
import "."

Rectangle {
    id: root

    readonly property color tint: Vpnbon.state === "running" ? Theme.accent : Vpnbon.state === "off" ? Theme.textDim : Theme.warning

    radius: Tokens.radiusRow
    color: Theme.card

    Row {
        anchors.fill: parent
        anchors.leftMargin: Tokens.marginInner
        anchors.rightMargin: Tokens.marginInner
        spacing: Tokens.marginInner

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            text: Vpnbon.glyph
            color: root.tint
            font.pixelSize: Tokens.fontSubtitle
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - parent.spacing - Tokens.fontSubtitle
            spacing: 0

            Label {
                width: parent.width
                text: "VPN"
                color: root.tint
                elide: Text.ElideRight
                font.pixelSize: Tokens.fontBody
                font.weight: Font.DemiBold
            }

            Label {
                width: parent.width
                text: Vpnbon.serverLabel
                color: Theme.textDim
                elide: Text.ElideRight
                font.pixelSize: Tokens.fontCaption
            }
        }
    }

    Component.onCompleted: Vpnbon.reportVariant("2x1", Vpnbon.serverLabel)

    Connections {
        target: Vpnbon

        function onServerLabelChanged() {
            Vpnbon.reportVariant("2x1", Vpnbon.serverLabel);
        }
    }
}