import QtQuick
import qs.core
import qs.services
import qs.widgets

Rectangle {
    id: root

    property var options: []
    property string current
    property real segmentWidth: Tokens.settingsSegmentWidth
    property string key

    signal picked(string id)

    readonly property int currentIndex: options.findIndex(option => option.id === current)

    implicitWidth: options.length * segmentWidth + 2 * Tokens.spacingTight
    implicitHeight: Tokens.settingsSegmentHeight + 2 * Tokens.spacingTight
    radius: height / 2
    color: Qt.alpha(Theme.text, 0.08)

    Rectangle {
        x: Tokens.spacingTight + Math.max(0, root.currentIndex) * root.segmentWidth
        y: Tokens.spacingTight
        width: root.segmentWidth
        height: Tokens.settingsSegmentHeight
        radius: height / 2
        color: Theme.accent
        visible: root.currentIndex >= 0

        Behavior on x {
            NumberAnimation {
                duration: Tokens.durationMove
                easing.type: Easing.OutBack
                easing.overshoot: Tokens.overshootSoft
            }
        }
    }

    Row {
        x: Tokens.spacingTight
        y: Tokens.spacingTight

        Repeater {
            model: root.options

            Item {
                id: segment

                required property var modelData
                readonly property bool selected: modelData.id === root.current

                objectName: root.key === "" ? "" : root.key + "-" + modelData.id
                width: root.segmentWidth
                height: Tokens.settingsSegmentHeight

                Label {
                    anchors.centerIn: parent
                    text: segment.modelData.label
                    font.pixelSize: Tokens.fontBody
                    font.weight: segment.selected ? Font.DemiBold : Font.Normal
                    color: segment.selected ? Theme.onAccent : Theme.textDim
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.picked(segment.modelData.id)
                }
            }
        }
    }
}
