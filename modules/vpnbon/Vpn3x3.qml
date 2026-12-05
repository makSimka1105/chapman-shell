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

                onPhaseChanged: Vpnbon.reportIndicator("3x3", phase)
            }

            Label {
                anchors.left: parent.left
                anchors.leftMargin: Tokens.fontCaption + Tokens.spacingSnug
                anchors.right: exitLabel.left
                anchors.rightMargin: Tokens.spacingSnug
                anchors.verticalCenter: parent.verticalCenter
                text: Vpnbon.stateWord + " · " + Vpnbon.trafficText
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

            Label {
                id: hintLabel

                anchors.fill: parent
                text: Vpnbon.hint
                visible: text !== ""
                color: root.tint
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.pixelSize: Tokens.fontMicro
            }

            ListView {
                id: list

                objectName: "serverList"
                anchors.fill: parent
                visible: hintLabel.text === ""
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: Vpnbon.servers

                delegate: Rectangle {
                    id: entry

                    required property var modelData

                    width: list.width
                    height: Tokens.fontBody + Tokens.spacingTight
                    radius: Tokens.radiusThin
                    color: area.containsMouse ? Qt.alpha(Theme.text, 0.08) : "transparent"

                    Label {
                        anchors.left: parent.left
                        anchors.leftMargin: Tokens.spacingTight
                        anchors.right: delay.left
                        anchors.rightMargin: Tokens.spacingTight
                        anchors.verticalCenter: parent.verticalCenter
                        text: entry.modelData.name
                        color: entry.modelData.name === Vpnbon.current ? Theme.accent : Theme.textDim
                        elide: Text.ElideRight
                        font.pixelSize: Tokens.fontMicro
                    }

                    Label {
                        id: delay
                        anchors.right: parent.right
                        anchors.rightMargin: Tokens.spacingTight
                        anchors.verticalCenter: parent.verticalCenter
                        text: entry.modelData.delay >= 0 ? entry.modelData.delay + " ms" : "-"
                        color: Theme.faint
                        font.pixelSize: Tokens.fontMicro
                    }

                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Vpnbon.select(entry.modelData.name)
                    }
                }
            }
        }

        Label {
            id: footer

            width: parent.width
            text: Vpnbon.current !== "" ? Vpnbon.current : Vpnbon.serverLabel
            color: Theme.textDim
            elide: Text.ElideRight
            font.pixelSize: Tokens.fontMicro
        }
    }

    Component.onCompleted: {
        Vpnbon.reportVariant("3x3", Vpnbon.stateWord + " " + Vpnbon.servers.length + " " + Vpnbon.trafficText);
        Vpnbon.reportRows("3x3", Vpnbon.servers.length);
        Vpnbon.reportIndicator("3x3", spinner.phase);
    }

    Connections {
        target: Vpnbon

        function onStateWordChanged() {
            Vpnbon.reportVariant("3x3", Vpnbon.stateWord + " " + Vpnbon.servers.length + " " + Vpnbon.trafficText);
        }

        function onServersChanged() {
            Vpnbon.reportVariant("3x3", Vpnbon.stateWord + " " + Vpnbon.servers.length + " " + Vpnbon.trafficText);
            Vpnbon.reportRows("3x3", Vpnbon.servers.length);
        }

        function onTrafficTextChanged() {
            Vpnbon.reportVariant("3x3", Vpnbon.stateWord + " " + Vpnbon.servers.length + " " + Vpnbon.trafficText);
        }
    }
}
