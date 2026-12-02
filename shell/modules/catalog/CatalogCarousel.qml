import QtQuick
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    required property var tiles
    property int index: 0

    signal moved(int index)

    property alias flickable: list
    readonly property int previewWidth: Math.round(width * 0.72)

    readonly property int position: list ? Math.max(0, Math.min(tiles.length - 1, Math.round((list.contentX + list.leftMargin) / Math.max(1, previewWidth)))) : 0

    readonly property var current: tiles[position] ?? tiles[index] ?? null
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
        flickDeceleration: 700
        maximumFlickVelocity: 6000
        cacheBuffer: root.previewWidth * 2
        leftMargin: Math.round((width - root.previewWidth) / 2)
        rightMargin: leftMargin
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        model: root.tiles
        property bool syncing: false

        onCurrentIndexChanged: if (!syncing && root.index !== currentIndex) root.index = currentIndex
        onMovementEnded: if (!syncing && root.index !== root.position) root.index = root.position

        delegate: Item {
            required property var modelData
            required property int index

            width: root.previewWidth
            height: list.height

            Item {
                anchors.fill: parent

                CatalogPreview {
                    id: preview

                    anchors.centerIn: parent
                    item: modelData
                    interactive: false
                    scale: 1.25
                }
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
                    width: index === root.position ? 16 : 6
                    height: 6
                    radius: 3
                    color: index === root.position ? Theme.accent : Theme.faint
                }
            }
        }
    }

    function syncTo(value) {
        if (!list)
            return;
        list.syncing = true;
        list.currentIndex = value;
        list.positionViewAtIndex(value, ListView.Center);
        list.syncing = false;
    }

    onIndexChanged: if (list.currentIndex !== index) syncTo(index)
    Component.onCompleted: syncTo(index)
}
