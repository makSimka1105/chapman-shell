import QtQuick
import qs.core
import qs.services
import qs.widgets

SystemTile {
    id: root

    icon: "󰌌"
    iconColor: Theme.accent
    pulseKey: Compositor.layoutCode

    Column {
        anchors.fill: parent
        spacing: Tokens.spacingCompact

        Row {
            width: parent.width
            spacing: Tokens.spacingSmall

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                text: "󰌌"
                color: Theme.accent
                font.pixelSize: root.compact ? Tokens.fontIcon : Tokens.fontSubtitle
            }

            Label {
                anchors.verticalCenter: parent.verticalCenter
                visible: !root.compact
                text: Compositor.layoutCode || "??"
                font.pixelSize: Tokens.fontBody
                font.weight: Font.DemiBold
            }

            Label {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.tileSize === "2x1"
                text: Compositor.layouts[Compositor.layoutIndex] ?? ""
                color: Theme.textDim
                elide: Text.ElideRight
                font.pixelSize: Tokens.fontCaption
            }
        }

        Row {
            visible: root.large
            width: parent.width
            spacing: Tokens.spacingTight

            Repeater {
                model: root.large ? Compositor.layouts.slice(0, 4) : []

                Rectangle {
                    required property var modelData
                    required property int index

                    width: 46
                    height: 24
                    radius: 8
                    color: Compositor.layoutIndex === index ? Theme.accent : Theme.fill

                    Label {
                        anchors.centerIn: parent
                        text: modelData.slice(0, 2).toUpperCase()
                        color: Compositor.layoutIndex === index ? Theme.onAccent : Theme.onFill
                        font.pixelSize: Tokens.fontCaption
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Spawn.run(["niri", "msg", "action", "switch-layout", String(index)])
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
        onClicked: Spawn.run(["niri", "msg", "action", "switch-layout", String((Compositor.layoutIndex + 1) % Math.max(1, Compositor.layouts.length))])
    }
}
