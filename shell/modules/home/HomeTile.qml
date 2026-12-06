import QtQuick
import qs.core
import qs.services
import qs.widgets

Rectangle {
    id: root

    required property string glyph
    required property string caption
    required property color glyphColor
    required property color captionColor

    signal clicked

    property string tileSize: "1x1"
    property bool bg: true
    readonly property string displayName: ("moduleId" in root ? ModuleService.entries[root.moduleId]?.name : null) ?? caption

    width: 58
    height: 46
    radius: Tokens.radiusRow
    color: hover.hovered ? Qt.alpha(Theme.text, TileMotion.hoverOverlay) : (root.bg ? Theme.card : "transparent")
    scale: pointer.pressed ? TileMotion.pressScale : hover.hovered ? TileMotion.hoverScale : 1
    transformOrigin: Item.Center

    Behavior on scale {
        NumberAnimation {
            duration: pointer.pressed ? TileMotion.press : TileMotion.release
            easing.type: pointer.pressed ? Easing.InQuad : Easing.OutBack
            easing.overshoot: TileMotion.overshoot
        }
    }

    Behavior on color {
        ColorAnimation {
            duration: TileMotion.hover
            easing.type: Easing.OutCubic
        }
    }

    TileMotionContent {
        anchors.centerIn: parent
        maxWidth: root.width - Tokens.spacingSmall
        glyph: root.glyph
        glyphColor: root.glyphColor
        caption: root.tileSize === "1x1" ? root.caption : root.displayName
        captionColor: root.captionColor
        glyphSize: Tokens.fontIcon
        captionSize: Tokens.fontCaption
    }

    HoverHandler {
        id: hover
    }

    MouseArea {
        id: pointer

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
