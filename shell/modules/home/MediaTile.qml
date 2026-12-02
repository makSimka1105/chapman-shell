import QtQuick
import Quickshell.Widgets
import qs.core
import qs.services
import qs.widgets

Rectangle {
    id: root

    property string tileSize: "1x1"
    readonly property string size: tileSize

    readonly property bool compact: size === "1x1"
    readonly property bool hasPlayer: Media.player !== null && Media.player !== undefined
    readonly property bool large: size === "2x2"

    radius: Tokens.radiusRow
    color: hover.hovered ? Qt.alpha(Theme.text, TileMotion.hoverOverlay) : Theme.card
    scale: press.pressed ? TileMotion.pressScale : hover.hovered ? TileMotion.hoverScale : 1
    transformOrigin: Item.Center

    Behavior on scale {
        NumberAnimation {
            duration: press.pressed ? TileMotion.press : TileMotion.release
            easing.type: press.pressed ? Easing.InQuad : Easing.OutBack
            easing.overshoot: TileMotion.overshoot
        }
    }

    HoverHandler {
        id: hover
    }

    MouseArea {
        id: press

        anchors.fill: parent
        enabled: root.hasPlayer
        cursorShape: Qt.PointingHandCursor
        onClicked: Media.focusSource()
    }

    Column {
        anchors.centerIn: parent
        visible: !root.hasPlayer
        spacing: 2

        Glyph { anchors.horizontalCenter: parent.horizontalCenter; text: "󰝚"; color: Theme.faint; font.pixelSize: root.large ? Tokens.fontHeading : Tokens.fontIcon }
        Label { visible: root.large; text: "Nothing playing"; color: Theme.faint; font.pixelSize: Tokens.fontCaption }
    }

    ClippingRectangle {
        id: cover
        visible: root.hasPlayer

        x: root.size === "2x1" ? Tokens.marginTight : (parent.width - width) / 2
        y: root.large ? Tokens.marginTight : (parent.height - height) / 2
        width: Math.min(parent.width, parent.height * (root.large ? 0.45 : 0.75))
        height: width
        radius: root.compact ? Tokens.radiusChip : Tokens.radiusMedia
        color: Theme.faint
        opacity: Media.playing ? 1 : 0.55

        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.durationNormal
            }
        }

        Image {
            anchors.fill: parent
            source: Media.art
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(width * 2, height * 2)
        }
    }

    Column {
        anchors.left: cover.right
        anchors.leftMargin: Tokens.spacingSmall
        anchors.right: parent.right
        anchors.rightMargin: Tokens.marginInner
        anchors.verticalCenter: cover.verticalCenter
        visible: root.size === "2x1" && root.hasPlayer
        spacing: 0

        Row {
            width: parent.width
            spacing: Tokens.spacingTight

            Label {
                width: Math.min(implicitWidth, parent.width - (equalizer.visible ? equalizer.width + parent.spacing : 0))
                text: Media.title || "Nothing playing"
                color: Media.player ? Theme.text : Theme.textDim
                elide: Text.ElideRight
                font.pixelSize: Tokens.fontBody
                font.weight: Font.DemiBold
            }

            Equalizer {
                id: equalizer
                anchors.verticalCenter: parent.verticalCenter
                active: Media.playing
                visible: root.hasPlayer
            }
        }

        Label {
            width: parent.width
            visible: text !== ""
            text: Media.artist
            color: Theme.textDim
            elide: Text.ElideRight
            font.pixelSize: Tokens.fontCaption
        }
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: cover.bottom
        anchors.topMargin: Tokens.spacingSmall
        width: parent.width - 2 * Tokens.marginInner
        visible: root.large && root.hasPlayer
        spacing: Tokens.spacingHairline

        Label {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: Media.title || "Nothing playing"
            color: Media.player ? Theme.text : Theme.textDim
            elide: Text.ElideRight
            font.pixelSize: Tokens.fontBody
            font.weight: Font.DemiBold
        }

        Label {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: Media.artist
            visible: text !== ""
            color: Theme.textDim
            elide: Text.ElideRight
            font.pixelSize: Tokens.fontCaption
        }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Tokens.marginTight
        height: 3
        radius: Tokens.radiusHairline
        color: Theme.faint
        visible: root.large && root.hasPlayer

        Rectangle {
            width: parent.width * Media.progress
            height: parent.height
            radius: parent.radius
            color: Theme.accent

            Behavior on width {
                NumberAnimation {
                    duration: 1000
                }
            }
        }
    }
}
