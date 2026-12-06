import QtQuick
import qs.core
import qs.services
import qs.widgets
import "."

Rectangle {
    id: root

    required property var source

    readonly property color tint: root.source.state === "running" ? Theme.accent : root.source.state === "off" ? Theme.textDim : Theme.warning
    readonly property string headline: root.source.switching ? "Connecting…" : root.source.serverLabel
    readonly property bool bg: root.source.bg

    radius: Tokens.radiusRow
    color: root.source.state === "degraded" ? Qt.alpha(Theme.warning, 0.1) : root.bg ? Theme.card : "transparent"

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
                text: "󰖂"
                color: root.source.busy ? "transparent" : root.tint
                font.pixelSize: Tokens.fontSubtitle
            }

            Indicator {
                id: spinner

                anchors.centerIn: parent
                width: Tokens.fontSubtitle
                height: Tokens.fontSubtitle
                color: root.tint
                running: root.source.busy

                onPhaseChanged: if (!root.source.fixture) Vpnbon.reportIndicator("2x1", phase)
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

    onHeadlineChanged: if (!root.source.fixture) Vpnbon.reportVariant("2x1", headline)

    Component.onCompleted: {
        if (root.source.fixture)
            return;
        Vpnbon.reportVariant("2x1", headline);
        Vpnbon.reportIndicator("2x1", spinner.phase);
    }
}
