import QtQuick
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    required property var tiles
    property int index: 0

    signal moved(int index)

    readonly property var current: tiles[index] ?? null
    readonly property string label: current ? current.kind.title + (current.rest ? (current.variant === "" ? "" : " · " + current.variant) : " · " + current.size) : ""

    ListView {
        id: list

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: footer.top
        anchors.bottomMargin: 8
        orientation: ListView.Horizontal
        snapMode: ListView.SnapOneItem
        flickDeceleration: 1200
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        model: root.tiles
        currentIndex: root.index
        onCurrentIndexChanged: if (root.index !== currentIndex) root.index = currentIndex

        delegate: Item {
            required property var modelData
            required property int index

            width: list.width
            height: list.height

            CatalogPreview {
                id: preview

                anchors.centerIn: parent
                item: modelData
                interactive: false
            }

            Timer {
                id: holdTimer
                interval: 250
                onTriggered: hold.fire()
            }

            MouseArea {
                id: hold

                anchors.fill: parent
                preventStealing: armed
                property bool armed: false
                property point origin

                function fire() {
                    if (!pressed || armed || !modelData)
                        return;
                    armed = true;
                    const payload = ({ kind: modelData.kind.id, span: modelData.span, rowSpan: modelData.rowSpan, rest: modelData.rest, variant: modelData.variant, from: "catalog" });
                    const p = DragManager.globalPoint(preview, origin.x, origin.y, true);
                    DragManager.start(payload, preview, p.x, p.y);
                }

                onPressed: mouse => {
                    origin = Qt.point(mouse.x, mouse.y);
                    holdTimer.restart();
                }
                onPositionChanged: mouse => {
                    if (!pressed || !armed)
                        return;
                    const p = DragManager.globalPoint(preview, mouse.x, mouse.y, true);
                    DragManager.move(p.x, p.y);
                }
                onReleased: {
                    holdTimer.stop();
                    if (!armed)
                        return;
                    armed = false;
                    DragManager.drop();
                }
                onCanceled: {
                    holdTimer.stop();
                    if (!armed)
                        return;
                    armed = false;
                    DragManager.cancel();
                }
            }
        }
    }

    Column {
        id: footer

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        spacing: 8

        Label {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: root.label
            color: Theme.textDim
            font.pixelSize: Tokens.fontBody
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6

            Repeater {
                model: root.tiles.length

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

    onIndexChanged: if (list.currentIndex !== index) list.currentIndex = index
}
