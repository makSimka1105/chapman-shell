import QtQuick
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    property string glyph: ""
    property color glyphColor: Theme.text
    property string caption: ""
    property color captionColor: Theme.textDim
    property real glyphSize: Tokens.fontIcon
    property real captionSize: Tokens.fontCaption
    property real maxWidth: Infinity

    readonly property real motion: 1

    property string shownGlyph: glyph
    property bool swapping: false

    implicitWidth: Math.max(label.implicitWidth, icon.width)
    implicitHeight: icon.height + label.height

    function swap() {
        if (shownGlyph === root.glyph && !root.swapping)
            return;
        if (timeline.running) {
            timeline.stop();
            root.swapping = false;
            glyphItem.scale = 1;
            glyphItem.opacity = 1;
            root.shownGlyph = root.glyph;
            return;
        }
        timeline.restart();
    }

    onGlyphChanged: root.swap()

    SequentialAnimation {
        id: timeline

        onStarted: root.swapping = true
        onFinished: root.swapping = false

        ParallelAnimation {
            NumberAnimation { target: glyphItem; property: "scale"; to: 0; duration: 120; easing.type: Easing.InQuad }
            NumberAnimation { target: glyphItem; property: "opacity"; to: 0; duration: 120; easing.type: Easing.InQuad }
            NumberAnimation { target: label; property: "opacity"; to: 0; duration: 120; easing.type: Easing.InQuad }
        }

        ScriptAction {
            script: root.shownGlyph = root.glyph
        }

        ParallelAnimation {
            NumberAnimation { target: glyphItem; property: "scale"; to: 1; duration: 180; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
            NumberAnimation { target: glyphItem; property: "opacity"; to: 1; duration: 180; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
            NumberAnimation { target: label; property: "opacity"; to: 1; duration: 180; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
        }
    }

    Column {
        id: content

        anchors.centerIn: parent
        spacing: Tokens.spacingHairline

        Item {
            id: icon

            anchors.horizontalCenter: parent.horizontalCenter
            implicitWidth: glyphItem.implicitWidth
            implicitHeight: glyphItem.implicitHeight

            Glyph {
                id: glyphItem

                anchors.centerIn: parent
                text: root.shownGlyph
                color: root.glyphColor
                font.pixelSize: root.glyphSize
            }
        }

        Label {
            id: label

            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(implicitWidth, root.maxWidth)
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: root.caption
            color: root.captionColor
            font.pixelSize: root.captionSize
            font.weight: Font.DemiBold
        }
    }
}
