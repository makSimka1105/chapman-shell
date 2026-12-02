import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.widgets

SystemTile {
    id: root

    icon: "󰍺"
    iconColor: root.connected ? Theme.accent : Theme.textDim
    pulseKey: root.connected
    value: root.connected ? "on" : "off"

    readonly property string output: "HDMI-A-1"
    readonly property bool connected: Niri.workspaces.some(workspace => workspace.output === output)
    readonly property string tool: Quickshell.env("HOME") + "/.local/bin/ipad"

    Column {
        anchors.fill: parent
        spacing: Tokens.spacingCompact

        Row {
            width: parent.width - (root.value !== "" ? 40 : 0)
            spacing: Tokens.spacingSmall

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                text: "󰍺"
                color: root.connected ? Theme.accent : Theme.textDim
                font.pixelSize: root.compact ? Tokens.fontIcon : Tokens.fontSubtitle
            }

            Label {
                anchors.verticalCenter: parent.verticalCenter
                visible: !root.compact
                width: parent.width - 22
                elide: Text.ElideRight
                text: root.connected ? "Connected" : "iPad off"
                color: root.connected ? Theme.text : Theme.textDim
                font.pixelSize: Tokens.fontBody
                font.weight: Font.DemiBold
            }
        }


        Row {
            visible: root.large
            spacing: Tokens.spacingSmall

            Rectangle {
                width: Math.max(56, parent.width)
                height: 24
                radius: 12
                color: root.connected ? Theme.fill : Theme.accent

                Label { anchors.centerIn: parent; text: root.connected ? "Disconnect" : "Connect"; color: root.connected ? Theme.onFill : Theme.onAccent; font.pixelSize: Tokens.fontCaption }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Spawn.run([root.tool, root.connected ? "off" : "on"])
                }
            }
        }

        Label {
            width: parent.width
            visible: root.large
            text: root.connected ? "Second screen active" : "Use the iPad as a second screen"
            color: Theme.textDim
            wrapMode: Text.Wrap
            font.pixelSize: Tokens.fontMicro
        }
    }

    MouseArea {
        anchors.fill: parent
        z: -1
        enabled: !root.large
        cursorShape: Qt.PointingHandCursor
        onClicked: Spawn.run([root.tool, root.connected ? "off" : "on"])
    }
}
