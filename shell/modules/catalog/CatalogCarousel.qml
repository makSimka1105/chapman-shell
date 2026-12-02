import QtQuick
import qs.core
import qs.services
import qs.widgets

Column {
    id: root

    required property var items
    required property var current
    required property string label
    property int index: 0

    signal moved(int index)

    spacing: 10

    Label {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: root.label
        elide: Text.ElideRight
        font.pixelSize: Tokens.fontMedium
        font.weight: Font.DemiBold
    }

    Item {
        width: parent.width
        height: Math.max(80, root.height - 56)

        CatalogPreview {
            id: preview
            anchors.centerIn: parent
            item: root.current
            interactive: false
        }

        Timer {
            id: holdTimer
            interval: 250
            onTriggered: gesture.hold()
        }

        MouseArea {
            id: gesture

            anchors.fill: parent
            property real origin
            property bool moved: false
            property bool held: false

            function point(x, y) {
                return DragManager.globalPoint(preview, x, y, true);
            }

            function hold() {
                if (!pressed || moved || !root.current)
                    return;
                held = true;
                const payload = ({ kind: root.current.kind.id, span: root.current.span, rowSpan: root.current.rowSpan, rest: root.current.rest, variant: root.current.variant, from: "catalog" });
                const p = point(origin, height / 2);
                DragManager.start(payload, preview, p.x, p.y);
            }

            onPressed: mouse => {
                origin = mouse.x;
                moved = false;
                held = false;
                holdTimer.restart();
            }
            onPositionChanged: mouse => {
                if (!pressed)
                    return;
                if (held) {
                    const p = point(mouse.x, mouse.y);
                    DragManager.move(p.x, p.y);
                    return;
                }
                if (Math.abs(mouse.x - origin) > 12) {
                    moved = true;
                    holdTimer.stop();
                }
            }
            onReleased: mouse => {
                holdTimer.stop();
                if (held) {
                    held = false;
                    DragManager.drop();
                    return;
                }
                const dx = mouse.x - origin;
                if (!moved)
                    return;
                if (dx < -40)
                    root.moved(1);
                else if (dx > 40)
                    root.moved(-1);
            }
            onCanceled: {
                holdTimer.stop();
                if (held) {
                    held = false;
                    DragManager.cancel();
                }
            }
        }
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 6

        Repeater {
            model: root.items.length
            Rectangle {
                required property int index
                width: index === root.index ? 16 : 6
                height: 6
                radius: 3
                color: index === root.index ? Theme.accent : Theme.faint
            }
        }
    }
}
