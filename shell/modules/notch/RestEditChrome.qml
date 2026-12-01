import QtQuick
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    property real grabX: 0

    signal removeRequested
    signal dragStarted(real sceneX)
    signal dragMoved(real sceneX)
    signal dragEnded
    signal resizeStarted
    signal resizeMoved(real offset)
    signal resizeEnded

    Rectangle {
        anchors.fill: parent
        radius: Tokens.radiusChip
        color: "transparent"
        border.width: 1
        border.color: Theme.faint
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.OpenHandCursor
        onClicked: {}
        onWheel: wheel => wheel.accepted = true

        DragHandler {
            target: null
            xAxis.enabled: true
            yAxis.enabled: false

            onGrabChanged: (transition, point) => {
                if (transition === PointerDevice.GrabExclusive)
                    root.dragStarted(point.scenePosition.x);
                else if (transition === PointerDevice.UngrabExclusive)
                    root.dragEnded();
            }

            onCentroidChanged: if (active)
                root.dragMoved(centroid.scenePosition.x)
        }
    }

    Item {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 10

        HoverHandler {
            cursorShape: Qt.SizeHorCursor
        }

        Rectangle {
            anchors.centerIn: parent
            width: 2
            height: parent.height * 0.55
            radius: 1
            color: Theme.accent
        }

        DragHandler {
            target: null
            xAxis.enabled: true
            yAxis.enabled: false

            onGrabChanged: (transition, point) => {
                if (transition === PointerDevice.GrabExclusive) {
                    root.grabX = point.scenePosition.x;
                    root.resizeStarted();
                } else if (transition === PointerDevice.UngrabExclusive) {
                    root.resizeEnded();
                }
            }

            onCentroidChanged: if (active)
                root.resizeMoved(centroid.scenePosition.x - root.grabX)
        }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.leftMargin: -7
        anchors.topMargin: -7
        width: 16
        height: 16
        radius: 8
        color: Theme.warning

        Glyph {
            anchors.centerIn: parent
            text: "−"
            color: Theme.body
            font.pixelSize: Tokens.fontCaption
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.removeRequested()
        }
    }
}
