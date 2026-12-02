import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.widgets

SystemTile {
    id: root

    icon: "󰒓"
    iconColor: Theme.textDim
    pulseKey: undefined
    value: ""

    readonly property var links: [
        { section: "appearance", glyph: "󰏘", label: "Look" },
        { section: "island", glyph: "󰍜", label: "Island" },
        { section: "network", glyph: "󰛳", label: "Net" },
        { section: "sound", glyph: "󰕾", label: "Sound" }
    ]

    Column {
        anchors.fill: parent
        spacing: Tokens.spacingCompact

        Row {
            width: root.value !== "" ? Math.max(24, parent.width - 32) : parent.width
            spacing: Tokens.spacingSmall

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                text: "󰒓"
                color: Theme.textDim
                font.pixelSize: root.compact ? Tokens.fontIcon : Tokens.fontSubtitle
            }

            Label {
                anchors.verticalCenter: parent.verticalCenter
                visible: !root.compact
                width: parent.width - 22
                elide: Text.ElideRight
                text: "Settings"
                font.pixelSize: Tokens.fontBody
                font.weight: Font.DemiBold
            }
        }

        Grid {
            visible: root.large
            width: parent.width
            columns: 2
            spacing: Tokens.spacingCompact

            Repeater {
                model: root.large ? root.links : []

                Rectangle {
                    required property var modelData

                    width: Math.max(40, (parent.width - parent.spacing) / 2)
                    height: 24
                    radius: 9
                    color: Theme.fill

                    Row {
                        anchors.centerIn: parent
                        spacing: 4

                        Glyph { anchors.verticalCenter: parent.verticalCenter; text: modelData.glyph; color: Theme.onFill; font.pixelSize: Tokens.fontCaption }
                        Label { anchors.verticalCenter: parent.verticalCenter; text: modelData.label; color: Theme.onFill; font.pixelSize: Tokens.fontCaption }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Spawn.run(["qs", "-p", Quickshell.shellDir, "ipc", "call", "settings", "open", modelData.section])
                    }
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        z: -1
        enabled: !root.large
        cursorShape: Qt.PointingHandCursor
        onClicked: Spawn.run(["qs", "-p", Quickshell.shellDir, "ipc", "call", "settings", "toggle"])
    }
}
