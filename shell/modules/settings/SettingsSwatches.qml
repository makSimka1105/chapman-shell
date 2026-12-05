import QtQuick
import qs.core
import qs.services
import qs.widgets

Row {
    id: root

    property var items: []
    property string current
    property string key: "swatch"

    signal picked(string id)

    readonly property var chosen: items.find(entry => entry.id === root.current)

    spacing: Tokens.spacingRelaxed

    Repeater {
        model: root.items

        Item {
            id: swatch

            required property var modelData
            readonly property bool selected: modelData.id === root.current

            width: Tokens.settingsSwatchSize + 2 * Tokens.settingsSwatchRing
            height: width

            Rectangle {
                objectName: root.key + "-" + swatch.modelData.id
                anchors.fill: parent
                radius: width / 2
                color: "transparent"
                border.width: 2
                border.color: swatch.selected ? Theme.accent : "transparent"

                Behavior on border.color {
                    ColorAnimation {
                        duration: Tokens.durationFast
                    }
                }
            }

            Rectangle {
                anchors.centerIn: parent
                width: Tokens.settingsSwatchSize
                height: width
                radius: width / 2
                color: swatch.modelData.color
                scale: swatch.selected ? 1 : 0.82

                Behavior on scale {
                    NumberAnimation {
                        duration: Tokens.durationNormal
                        easing.type: Easing.OutBack
                        easing.overshoot: Tokens.overshootSnappy
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: root.picked(swatch.modelData.id)
            }
        }
    }

    Label {
        objectName: root.key + "-name"
        anchors.verticalCenter: parent.verticalCenter
        text: root.chosen ? root.chosen.label : ""
        font.pixelSize: Tokens.fontBody
        color: Theme.textDim
    }
}
