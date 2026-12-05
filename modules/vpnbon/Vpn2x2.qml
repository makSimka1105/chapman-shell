import QtQuick
import qs.core
import qs.services
import qs.widgets
import "."

Rectangle {
    id: root

    readonly property color tint: Vpnbon.state === "running" ? Theme.accent : Vpnbon.state === "off" ? Theme.textDim : Theme.warning

    radius: Tokens.radiusRow
    color: Vpnbon.state === "degraded" ? Qt.alpha(Theme.warning, 0.1) : Theme.card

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
                text: Vpnbon.glyph
                color: Vpnbon.busy ? "transparent" : root.tint
                font.pixelSize: Tokens.fontCaption
            }

            Indicator {
                id: spinner

                anchors.centerIn: mark
                width: Tokens.fontCaption
                height: Tokens.fontCaption
                color: root.tint
                running: Vpnbon.busy

                onPhaseChanged: Vpnbon.reportIndicator("2x2", phase)
            }

            Label {
                anchors.left: parent.left
                anchors.leftMargin: Tokens.fontCaption + Tokens.spacingSnug
                anchors.right: exitLabel.left
                anchors.rightMargin: Tokens.spacingSnug
                anchors.verticalCenter: parent.verticalCenter
                text: Vpnbon.stateWord
                color: root.tint
                elide: Text.ElideRight
                font.pixelSize: Tokens.fontCaption
            }

            Label {
                id: exitLabel

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: Vpnbon.exitIp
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
                visible: Vpnbon.hint === ""
                spacing: 0

                Label {
                    objectName: "rxRate"
                    width: parent.width
                    text: "↓ " + Vpnbon.formatRate(Vpnbon.rxRate)
                    color: Theme.text
                    elide: Text.ElideRight
                    font.pixelSize: Math.min(Tokens.fontHeading, body.height * 0.32)
                    font.weight: Font.DemiBold
                }

                Label {
                    objectName: "txRate"
                    width: parent.width
                    text: "↑ " + Vpnbon.formatRate(Vpnbon.txRate)
                    color: Theme.textDim
                    elide: Text.ElideRight
                    font.pixelSize: Math.min(Tokens.fontBody, body.height * 0.22)
                }
            }

            Label {
                anchors.fill: parent
                text: Vpnbon.hint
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
            text: Vpnbon.serverLabel
            color: Theme.textDim
            elide: Text.ElideRight
            font.pixelSize: Tokens.fontMicro
        }
    }

    Component.onCompleted: {
        Vpnbon.reportVariant("2x2", Vpnbon.stateWord + " " + Vpnbon.servers.length + " " + Vpnbon.trafficText);
        Vpnbon.reportRows("2x2", 0);
        Vpnbon.reportIndicator("2x2", spinner.phase);
    }

    Connections {
        target: Vpnbon

        function onStateWordChanged() {
            Vpnbon.reportVariant("2x2", Vpnbon.stateWord + " " + Vpnbon.servers.length + " " + Vpnbon.trafficText);
        }

        function onServersChanged() {
            Vpnbon.reportVariant("2x2", Vpnbon.stateWord + " " + Vpnbon.servers.length + " " + Vpnbon.trafficText);
        }

        function onTrafficTextChanged() {
            Vpnbon.reportVariant("2x2", Vpnbon.stateWord + " " + Vpnbon.servers.length + " " + Vpnbon.trafficText);
        }
    }
}
