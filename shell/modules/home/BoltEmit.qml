import QtQuick
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    property real size: 18
    property real travel: 26
    property real progress: 0

    width: size
    height: size

    function emit() {
        flight.restart();
    }

    Glyph {
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: root.travel * root.progress
        opacity: Math.min(1, root.progress * 5)
        text: "\udb85\udc0b"
        color: Theme.charge
        font.pixelSize: root.size
    }

    SequentialAnimation on progress {
        id: flight
        running: false
        NumberAnimation { from: 0; to: 1; duration: 420; easing.type: Easing.OutCubic }
        PauseAnimation { duration: 1200 }
        NumberAnimation { from: 1; to: 0; duration: 420; easing.type: Easing.InCubic }
    }
}
