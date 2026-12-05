import QtQuick
import qs.core
import qs.services

Item {
    id: root

    property color color: Theme.warning
    property bool running: false

    readonly property int phase: running ? Math.floor((rotation % 360) / 45) : -1

    implicitWidth: Tokens.fontIcon
    implicitHeight: Tokens.fontIcon

    RotationAnimation on rotation {
        running: root.running
        loops: Animation.Infinite
        from: 0
        to: 360
        duration: Tokens.durationRing
    }

    Canvas {
        id: arc

        anchors.fill: parent
        visible: root.running
        antialiasing: true
        onWidthChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const line = Math.max(1, Math.round(Math.min(width, height) / 8));
            ctx.lineWidth = line;
            ctx.lineCap = "round";
            ctx.strokeStyle = root.color;
            ctx.beginPath();
            ctx.arc(width / 2, height / 2, (Math.min(width, height) - line) / 2, 0, 2 * Math.PI);
            ctx.globalAlpha = 0.25;
            ctx.stroke();
            ctx.globalAlpha = 1;
            ctx.beginPath();
            ctx.arc(width / 2, height / 2, (Math.min(width, height) - line) / 2, -Math.PI / 2, Math.PI * 0.75);
            ctx.stroke();
        }
    }

    onColorChanged: arc.requestPaint()
}
