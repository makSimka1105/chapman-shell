import QtQuick
import qs.core
import qs.services
import qs.widgets

Column {
    id: root

    property var options: []
    property string current

    signal picked(string id)

    spacing: Tokens.spacingHairline

    Repeater {
        model: root.options

        Item {
            id: option

            required property var modelData
            readonly property bool chosen: modelData.id === root.current

            width: root.width
            height: Tokens.choiceHeight

            Rectangle {
                anchors.fill: parent
                radius: Tokens.radiusChip
                color: Qt.alpha(Theme.text, 0.05)
                opacity: area.containsMouse && !option.chosen ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: Tokens.durationHover
                    }
                }
            }

            Rectangle {
                id: ring

                anchors.left: parent.left
                anchors.leftMargin: Tokens.spacingTight
                anchors.verticalCenter: parent.verticalCenter
                width: Tokens.fontLabel
                height: width
                radius: width / 2
                color: "transparent"
                border.width: option.chosen ? Tokens.radiusBar + 2 : 1
                border.color: option.chosen ? Theme.accent : Theme.textDim

                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width / 2
                    height: width
                    radius: width / 2
                    color: Theme.accent
                    visible: option.chosen
                }
            }

            Label {
                anchors.left: ring.right
                anchors.leftMargin: Tokens.spacingMedium
                anchors.right: parent.right
                anchors.rightMargin: Tokens.marginMedium
                anchors.verticalCenter: parent.verticalCenter
                text: option.modelData.label
                elide: Text.ElideRight
                font.pixelSize: Tokens.fontBody
                color: option.chosen ? Theme.text : Theme.textDim
            }

            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                onClicked: root.picked(option.modelData.id)
            }
        }
    }
}
