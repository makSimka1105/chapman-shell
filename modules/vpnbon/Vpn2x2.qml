import QtQuick
import qs.core
import qs.services
import qs.widgets
import "."

Rectangle {
    id: root

    required property var source

    readonly property color tint: root.source.state === "running" ? Theme.accent : root.source.state === "off" ? Theme.textDim : Theme.warning

    radius: Tokens.radiusRow
    color: root.source.state === "degraded" ? Qt.alpha(Theme.warning, 0.1) : root.source.bg ? Theme.card : "transparent"

    Column {
        anchors.fill: parent
        anchors.margins: Tokens.spacingItem
        spacing: Tokens.spacingHairline

        Item {
            id: header

            width: parent.width
            height: Tokens.fontCaption + Tokens.spacingHairline

            Glyph {
                id: mark

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "󰖂"
                color: root.source.busy ? "transparent" : root.tint
                font.pixelSize: Tokens.fontCaption
            }

            Indicator {
                id: spinner

                anchors.centerIn: mark
                width: Tokens.fontCaption
                height: Tokens.fontCaption
                color: root.tint
                running: root.source.busy

                onPhaseChanged: if (!root.source.fixture) Vpnbon.reportIndicator("2x2", phase)
            }

            Label {
                anchors.left: parent.left
                anchors.leftMargin: Tokens.fontCaption + Tokens.spacingSnug
                anchors.right: exitLabel.left
                anchors.rightMargin: Tokens.spacingSnug
                anchors.verticalCenter: parent.verticalCenter
                text: root.source.stateWord
                color: root.tint
                elide: Text.ElideRight
                font.pixelSize: Tokens.fontCaption
            }

            Label {
                id: exitLabel

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: root.source.exitWord
                visible: text !== ""
                color: Theme.textDim
                font.pixelSize: Tokens.fontMicro
            }
        }

        Item {
            id: body

            width: parent.width
            height: parent.height - header.height - footer.height - 2 * Tokens.spacingHairline

            Column {
                anchors.fill: parent
                anchors.topMargin: Tokens.spacingTight
                visible: root.source.hint === ""
                spacing: 0

                Label {
                    objectName: "rxRate"
                    width: parent.width
                    text: "↓ " + Vpnbon.formatRate(root.source.rxRate)
                    color: Theme.text
                    elide: Text.ElideRight
                    font.pixelSize: Math.min(Tokens.fontHeading, body.height * 0.32)
                    font.weight: Font.DemiBold
                }

                Label {
                    objectName: "txRate"
                    width: parent.width
                    text: "↑ " + Vpnbon.formatRate(root.source.txRate)
                    color: Theme.textDim
                    elide: Text.ElideRight
                    font.pixelSize: Math.min(Tokens.fontBody, body.height * 0.22)
                }
            }

            Label {
                anchors.fill: parent
                text: root.source.hint
                visible: text !== ""
                color: root.tint
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.pixelSize: Tokens.fontMicro
            }
        }

        Label {
            id: footer

            objectName: "footer"
            width: parent.width
            text: root.source.serverLabel
            color: Theme.textDim
            elide: Text.ElideRight
            font.pixelSize: Tokens.fontMicro
        }
    }

    Component.onCompleted: {
        if (root.source.fixture)
            return;
        Vpnbon.reportVariant("2x2", Vpnbon.stateWord + " " + Vpnbon.servers.length + " " + Vpnbon.trafficText);
        Vpnbon.reportRows("2x2", 0);
        Vpnbon.reportIndicator("2x2", spinner.phase);
    }

    Connections {
        target: Vpnbon

        function onStateWordChanged() {
            if (!root.source.fixture)
                Vpnbon.reportVariant("2x2", Vpnbon.stateWord + " " + Vpnbon.servers.length + " " + Vpnbon.trafficText);
        }

        function onServersChanged() {
            if (!root.source.fixture)
                Vpnbon.reportVariant("2x2", Vpnbon.stateWord + " " + Vpnbon.servers.length + " " + Vpnbon.trafficText);
        }

        function onTrafficTextChanged() {
            if (!root.source.fixture)
                Vpnbon.reportVariant("2x2", Vpnbon.stateWord + " " + Vpnbon.servers.length + " " + Vpnbon.trafficText);
        }
    }
}
