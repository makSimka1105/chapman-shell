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

    property string tileSize: "1x1"
    readonly property string displayName: ("moduleId" in root ? ModuleService.entries[root.moduleId]?.name : null) ?? caption

    signal clicked

    property string shownGlyph: ""
    property string leavingGlyph: ""
    property bool leaving: false

    width: 58
    height: 46
    radius: Tokens.radiusRow
    color: Theme.card
    scale: pointer.pressed ? 0.9 : 1

    Component.onCompleted: shownGlyph = glyph

    onGlyphChanged: {
        if (shownGlyph === "") {
            shownGlyph = glyph;
            return;
        }
        leavingGlyph = shownGlyph;
        shownGlyph = glyph;
        leaving = true;
        leaveTimer.restart();
        enter.restart();
    }

    Behavior on scale {
        SpringAnimation {
            spring: 4
            damping: 0.5
            mass: 0.8
            epsilon: 0.001
        }
    }

    Grid {
        columns: root.tileSize === "2x1" ? 2 : 1
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter
        anchors.centerIn: parent
        spacing: Tokens.spacingHairline

        Item {
            implicitWidth: Math.max(shown.implicitWidth, leavingGlyphItem.implicitWidth)
            implicitHeight: Math.max(shown.implicitHeight, leavingGlyphItem.implicitHeight)

            Glyph {
                id: leavingGlyphItem

                anchors.centerIn: parent

                text: root.leavingGlyph
                color: root.glyphColor
                font.pixelSize: Tokens.fontIcon
                visible: root.leaving
                scale: root.leaving ? 0 : 1
                opacity: root.leaving ? 0 : 1

                Behavior on scale {
                    NumberAnimation {
                        duration: Tokens.durationFast
                        easing.type: Easing.InBack
                    }
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: Tokens.durationFast
                    }
                }
            }

            Glyph {
                id: shown

                anchors.centerIn: parent

                text: root.shownGlyph
                color: root.glyphColor
                font.pixelSize: Tokens.fontIcon
            }
        }

        Label {
            width: Math.min(implicitWidth, root.width - (root.tileSize === "2x1" ? 34 : 8))
            elide: Text.ElideRight
            visible: root.tileSize !== "1x1"
            text: root.tileSize === "1x1" ? root.caption : root.displayName
            color: root.captionColor
            font.pixelSize: Tokens.fontCaption
            font.weight: Font.DemiBold
        }
    }

    Timer {
        id: leaveTimer

        interval: Tokens.durationFast
        onTriggered: root.leaving = false
    }

    NumberAnimation {
        id: enter

        target: shown
        property: "scale"
        from: 0
        to: 1
        duration: Tokens.durationFast
        easing.type: Easing.OutBack
    }

    MouseArea {
        id: pointer

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
