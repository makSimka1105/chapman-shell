import QtQuick
import qs.core
import qs.services
import qs.widgets

Rectangle {
    id: root

    property string tileSize: "1x1"
    property bool bg: true
    property string icon: ""
    property string value: ""
    property color iconColor: Theme.text
    property var pulseKey: undefined

    readonly property bool compact: tileSize === "1x1"
    readonly property bool large: tileSize === "2x2"
    readonly property real padding: compact ? Tokens.spacingItem : Tokens.marginInner

    default property alias content: body.data

    clip: true
    radius: Tokens.radiusRow
    color: root.bg ? Theme.card : "transparent"
    scale: press.pressed ? 0.9 : 1

    Behavior on scale {
        SpringAnimation {
            spring: 4.5
            damping: 0.45
            mass: 0.7
            epsilon: 0.001
        }
    }

    onPulseKeyChanged: pulse.restart()

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: Theme.accent
        opacity: 0

        SequentialAnimation on opacity {
            id: pulse
            running: false
            NumberAnimation { from: 0.35; to: 0; duration: Tokens.durationSlow; easing.type: Easing.OutCubic }
        }
    }

    Glyph {
        visible: root.compact
        anchors.centerIn: parent
        text: root.icon
        color: root.iconColor
        font.pixelSize: Tokens.fontIcon
    }

    Item {
        id: body

        visible: !root.compact
        anchors.fill: parent
        anchors.margins: root.padding
    }

    Label {
        visible: !root.compact && !root.large && root.value !== ""
        anchors.right: body.right
        anchors.top: body.top
        text: root.value
        color: Theme.textDim
        elide: Text.ElideRight
        width: Math.min(implicitWidth, 30)
        horizontalAlignment: Text.AlignRight
        font.pixelSize: Tokens.fontCaption
    }

    MouseArea {
        id: press

        anchors.fill: parent
        z: -1
    }
}
