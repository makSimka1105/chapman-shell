import QtQuick
import qs.core
import qs.services
import qs.widgets
import "."

Rectangle {
    id: root

    readonly property color tint: Vpnbon.state === "running" ? Theme.accent : Vpnbon.state === "off" ? Theme.textDim : Theme.warning
    readonly property string headline: Vpnbon.switching ? "Connecting…" : Vpnbon.serverLabel

    radius: Tokens.radiusRow
    color: Vpnbon.state === "degraded" ? Qt.alpha(Theme.warning, 0.1) : Theme.card

    Row {
        anchors.fill: parent
        anchors.leftMargin: Tokens.marginInner
        anchors.rightMargin: Tokens.marginInner
        spacing: Tokens.marginInner

        Item {
            id: mark

            anchors.verticalCenter: parent.verticalCenter
            width: Tokens.fontSubtitle
            height: Tokens.fontSubtitle

            Glyph {
                anchors.centerIn: parent
                text: Vpnbon.glyph
                color: Vpnbon.busy ? "transparent" : root.tint
                font.pixelSize: Tokens.fontSubtitle
            }

            Indicator {
                id: spinner

                anchors.centerIn: parent
                width: Tokens.fontSubtitle
                height: Tokens.fontSubtitle
                color: root.tint
                running: Vpnbon.busy

                onPhaseChanged: Vpnbon.reportIndicator("2x1", phase)
            }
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
                text: root.headline
                color: Theme.textDim
                elide: Text.ElideRight
                font.pixelSize: Tokens.fontCaption
            }
        }
    }

    onHeadlineChanged: Vpnbon.reportVariant("2x1", headline)

    Component.onCompleted: {
        Vpnbon.reportVariant("2x1", headline);
        Vpnbon.reportIndicator("2x1", spinner.phase);
    }
}