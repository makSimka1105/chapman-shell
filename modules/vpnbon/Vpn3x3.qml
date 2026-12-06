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

                onPhaseChanged: if (!root.source.fixture) Vpnbon.reportIndicator("3x3", phase)
            }

            Label {
                anchors.left: parent.left
                anchors.leftMargin: Tokens.fontCaption + Tokens.spacingSnug
                anchors.right: exitLabel.left
                anchors.rightMargin: Tokens.spacingSnug
                anchors.verticalCenter: parent.verticalCenter
                text: root.source.stateWord + " · " + root.source.trafficText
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

            Label {
                id: hintLabel

                anchors.fill: parent
                text: root.source.hint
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
                model: root.source.servers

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
                        color: entry.modelData.name === root.source.current ? Theme.accent : Theme.textDim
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
                        onClicked: if (!root.source.fixture) Vpnbon.select(entry.modelData.name)
                    }
                }
            }
        }

        Label {
            id: footer

            width: parent.width
            text: root.source.current !== "" ? root.source.current : root.source.serverLabel
            color: Theme.textDim
            elide: Text.ElideRight
            font.pixelSize: Tokens.fontMicro
        }
    }

    Component.onCompleted: {
        if (root.source.fixture)
            return;
        Vpnbon.reportVariant("3x3", Vpnbon.stateWord + " " + Vpnbon.servers.length + " " + Vpnbon.trafficText);
        Vpnbon.reportRows("3x3", Vpnbon.servers.length);
        Vpnbon.reportIndicator("3x3", spinner.phase);
    }

    Connections {
        target: Vpnbon

        function onStateWordChanged() {
            if (!root.source.fixture)
                Vpnbon.reportVariant("3x3", Vpnbon.stateWord + " " + Vpnbon.servers.length + " " + Vpnbon.trafficText);
        }

        function onServersChanged() {
            if (root.source.fixture)
                return;
            Vpnbon.reportVariant("3x3", Vpnbon.stateWord + " " + Vpnbon.servers.length + " " + Vpnbon.trafficText);
            Vpnbon.reportRows("3x3", Vpnbon.servers.length);
        }

        function onTrafficTextChanged() {
            if (!root.source.fixture)
                Vpnbon.reportVariant("3x3", Vpnbon.stateWord + " " + Vpnbon.servers.length + " " + Vpnbon.trafficText);
        }
    }
}
