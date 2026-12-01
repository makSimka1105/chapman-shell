import QtQuick
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    property bool dragging: false
    property bool resizing: false
    property string sizeText: ""

    signal nextSizeRequested
    signal removeRequested
    signal resizeStarted(real px, real py, string edge)
    signal resizeMoved(real px, real py)
    signal resizeEnded
    signal resizeCanceled

    component ResizeBand: MouseArea {
        property string edge: "right"

        enabled: !root.dragging
        preventStealing: true
        onPressed: mouse => {
            const point = mapToItem(root, mouse.x, mouse.y);
            root.resizeStarted(point.x, point.y, edge);
        }
        onPositionChanged: mouse => {
            if (!pressed)
                return;
            const point = mapToItem(root, mouse.x, mouse.y);
            root.resizeMoved(point.x, point.y);
        }
        onReleased: root.resizeEnded()
        onCanceled: root.resizeCanceled()
    }

    Rectangle {
        anchors.fill: parent
        radius: Tokens.radiusRow
        color: root.dragging || root.resizing ? Qt.alpha(Theme.accent, 0.16) : "transparent"
        border.width: 1
        border.color: root.dragging || root.resizing ? Theme.accent : Theme.faint
    }

    Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: -2
        anchors.verticalCenter: parent.verticalCenter
        width: 4
        height: 16
        radius: 2
        color: Theme.accent
        visible: !root.dragging
    }

    Rectangle {
        anchors.top: parent.top
        anchors.topMargin: -2
        anchors.horizontalCenter: parent.horizontalCenter
        width: 16
        height: 4
        radius: 2
        color: Theme.accent
        visible: !root.dragging
    }

    Rectangle {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: -2
        anchors.horizontalCenter: parent.horizontalCenter
        width: 16
        height: 4
        radius: 2
        color: Theme.accent
        visible: !root.dragging
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        onClicked: root.nextSizeRequested()
    }

    ResizeBand {
        anchors.right: parent.right
        anchors.rightMargin: -6
        anchors.verticalCenter: parent.verticalCenter
        width: 12
        height: parent.height
        cursorShape: Qt.SizeHorCursor
        edge: "right"
    }

    ResizeBand {
        anchors.top: parent.top
        anchors.topMargin: -6
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width
        height: 12
        cursorShape: Qt.SizeVerCursor
        edge: "top"
    }

    ResizeBand {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: -6
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width
        height: 12
        cursorShape: Qt.SizeVerCursor
        edge: "bottom"
    }

    Rectangle {
        x: -6
        y: -6
        width: 18
        height: 18
        radius: 9
        color: Theme.warning

        Label {
            anchors.centerIn: parent
            text: "-"
            color: Theme.body
            font.pixelSize: Tokens.fontMedium
            font.weight: Font.Bold
        }

        MouseArea {
            anchors.fill: parent
            anchors.margins: -4
            cursorShape: Qt.PointingHandCursor
            enabled: !root.dragging && !root.resizing
            onClicked: root.removeRequested()
        }
    }

    Rectangle {
        anchors.centerIn: parent
        visible: root.resizing && root.sizeText !== ""
        width: sizeLabel.implicitWidth + Tokens.marginInner * 2
        height: 20
        radius: 10
        color: Theme.accent

        Label {
            id: sizeLabel
            anchors.centerIn: parent
            text: root.sizeText
            color: Theme.onAccent
            font.pixelSize: Tokens.fontCaption
            font.weight: Font.DemiBold
        }
    }
}