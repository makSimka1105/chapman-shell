import QtQuick
import Quickshell.Widgets
import qs.core
import qs.services
import qs.widgets

Rectangle {
    id: root

    property var fixture: null
    property bool bg: true
    readonly property bool live: root.fixture === null

    radius: Tokens.radiusMedia
    color: root.bg ? Theme.card : "transparent"

    Timer {
        running: root.live && root.visible && Media.playing
        interval: 1000
        repeat: true
        onTriggered: Media.player.positionChanged()
    }

    MouseArea {
        anchors.left: parent.left
        anchors.right: controls.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        enabled: root.live && Media.player !== null
        cursorShape: Qt.PointingHandCursor
        onClicked: Media.focusSource()
    }

    ClippingRectangle {
        id: cover
        anchors.left: parent.left
        anchors.leftMargin: Tokens.marginInner
        anchors.top: parent.top
        anchors.topMargin: Tokens.marginInner
        width: 44
        height: width
        radius: 10
        color: Theme.faint
        opacity: (root.live ? Media.playing : root.fixture.playing) ? 1 : 0.55

        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.durationNormal
            }
        }

        Image {
            anchors.fill: parent
            source: root.live ? Media.art : ""
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(width * 2, height * 2)
        }
    }

    Column {
        anchors.left: cover.right
        anchors.leftMargin: Tokens.marginInner
        anchors.right: controls.left
        anchors.rightMargin: Tokens.marginInner
        anchors.verticalCenter: cover.verticalCenter
        spacing: Tokens.spacingTight

        Row {
            width: parent.width
            spacing: Tokens.spacingSmall

            Label {
                id: title
                width: Math.min(implicitWidth, parent.width - (equalizer.visible ? equalizer.width + parent.spacing : 0))
                text: root.live ? Media.title || "Nothing playing" : root.fixture.title
                color: root.live ? Media.player ? Theme.text : Theme.textDim : Theme.text
                elide: Text.ElideRight
                font.pixelSize: Tokens.fontBody
                font.weight: Font.DemiBold
            }

            Equalizer {
                id: equalizer
                anchors.verticalCenter: title.verticalCenter
                active: root.live && Media.playing
                visible: root.live && Media.player !== null
            }
        }

        Label {
            width: parent.width
            visible: text !== ""
            text: root.live ? Media.artist : root.fixture.artist
            color: Theme.textDim
            elide: Text.ElideRight
            font.pixelSize: Tokens.fontCaption
        }
    }

    Row {
        id: controls
        anchors.right: parent.right
        anchors.rightMargin: Tokens.marginMedium
        anchors.verticalCenter: cover.verticalCenter
        spacing: Tokens.spacingItem
        visible: root.live && Media.player !== null

        MediaButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: Media.player?.canGoPrevious ?? false
            glyph: "󰒮"
            onClicked: Media.player.previous()
        }

        Rectangle {
            width: 32
            height: 32
            radius: Tokens.radiusMedia
            color: Theme.fill

            TileMotionContent {
                anchors.centerIn: parent
                glyph: root.live ? Media.playing ? "󰏤" : "󰐊" : root.fixture.playing ? "󰏤" : "󰐊"
                glyphColor: Theme.onFill
                glyphSize: Tokens.fontSubtitle
            }

            MouseArea {
                anchors.fill: parent
                enabled: root.live && (Media.player?.canTogglePlaying ?? false)
                cursorShape: Qt.PointingHandCursor
                onClicked: Media.player.togglePlaying()
            }
        }

        MediaButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: Media.player?.canGoNext ?? false
            glyph: "󰒭"
            onClicked: Media.player.next()
        }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Tokens.marginInner
        height: 3
        radius: Tokens.radiusHairline
        color: Theme.faint
        visible: root.live ? Media.player !== null : true

        Rectangle {
            width: parent.width * (root.live ? Media.progress : root.fixture.progress)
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
