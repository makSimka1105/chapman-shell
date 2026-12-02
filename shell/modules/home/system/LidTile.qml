import QtQuick
import qs.core
import qs.services
import qs.widgets

SystemTile {
    id: root

    icon: "󰌾"
    iconColor: LidOpen.active ? Theme.accent : Theme.textDim
    pulseKey: LidOpen.active
    value: LidOpen.active ? "clamshell" : "normal"

    Column {
        anchors.fill: parent
        spacing: Tokens.spacingCompact

        Row {
            width: root.value !== "" ? Math.max(24, parent.width - 32) : parent.width
            spacing: Tokens.spacingSmall

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                text: "󰌾"
                color: LidOpen.active ? Theme.accent : Theme.textDim
                font.pixelSize: root.compact ? Tokens.fontIcon : Tokens.fontSubtitle
            }

            Label {
                anchors.verticalCenter: parent.verticalCenter
                visible: !root.compact
                width: parent.width - 22
                elide: Text.ElideRight
                text: LidOpen.active ? "Lid" : "Laptop"
                color: LidOpen.active ? Theme.text : Theme.textDim
                font.pixelSize: Tokens.fontBody
                font.weight: Font.DemiBold
            }
        }

        Row {
            visible: root.large
            spacing: Tokens.spacingTight

            Repeater {
                model: [true, false]

                Rectangle {
                    required property var modelData

                    width: (parent.width - parent.spacing) / 2
                    height: 22
                    radius: 11
                    color: LidOpen.active === modelData ? Theme.accent : Theme.fill

                    Label {
                        anchors.centerIn: parent
                        text: modelData ? "Clamshell" : "Normal"
                        color: LidOpen.active === modelData ? Theme.onAccent : Theme.onFill
                        font.pixelSize: Tokens.fontCaption
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (LidOpen.active !== modelData) LidOpen.toggle()
                    }
                }
            }
        }

        Label {
            width: parent.width
            visible: root.large
            text: LidOpen.active ? "Closing the lid keeps the screen on" : "Closing the lid sleeps the laptop"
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
        onClicked: LidOpen.toggle()
    }
}
