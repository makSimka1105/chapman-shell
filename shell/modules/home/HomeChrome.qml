import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    readonly property bool editing: IslandConfig.homeEditing
    readonly property int columns: IslandConfig.get("home.columns") ?? 10
    readonly property int rows: IslandConfig.get("home.rows") ?? 4

    readonly property alias rightChrome: rightSide
    readonly property alias bottomChrome: bottomRow

    visible: editing

    component Pill: Rectangle {
        id: pill

        property int value
        property int minimum: 1
        property int maximum: 16
        property bool vertical: false
        property var apply

        scale: area.pressed ? TileMotion.pressScale : 1
        transformOrigin: Item.Center

        Behavior on scale {
            NumberAnimation {
                duration: area.pressed ? TileMotion.press : TileMotion.release
                easing.type: area.pressed ? Easing.InQuad : Easing.OutBack
                easing.overshoot: TileMotion.overshoot
            }
        }

        implicitWidth: vertical ? 24 : cells.implicitWidth + Tokens.spacingSmall
        implicitHeight: vertical ? cells.implicitHeight + Tokens.spacingSmall : 24
        radius: 12
        color: "black"
        border.width: 1
        border.color: Qt.alpha(Theme.text, 0.18)

        MouseArea {
            id: area

            anchors.fill: parent
            z: -1
        }

        Grid {
            id: cells

            anchors.centerIn: parent
            columns: pill.vertical ? 1 : 3
            rows: pill.vertical ? 3 : 1
            spacing: 2

            Item {
                width: 18
                height: 22

                Label {
                    anchors.centerIn: parent
                    text: "−"
                    color: pill.value > pill.minimum ? Theme.text : Theme.textDim
                    opacity: pill.value > pill.minimum ? 1 : 0.35
                    font.pixelSize: Tokens.fontBody
                    font.weight: Font.DemiBold
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: pill.value > pill.minimum
                    cursorShape: Qt.PointingHandCursor
                    onClicked: pill.apply(Math.max(pill.minimum, pill.value - 1))
                }
            }

            Label {
                width: 18
                height: 22
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: String(pill.value)
                color: Theme.accent
                font.pixelSize: Tokens.fontCaption
                font.weight: Font.DemiBold
            }

            Item {
                width: 18
                height: 22

                Label {
                    anchors.centerIn: parent
                    text: "+"
                    color: pill.value < pill.maximum ? Theme.text : Theme.textDim
                    opacity: pill.value < pill.maximum ? 1 : 0.35
                    font.pixelSize: Tokens.fontBody
                    font.weight: Font.DemiBold
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: pill.value < pill.maximum
                    cursorShape: Qt.PointingHandCursor
                    onClicked: pill.apply(Math.min(pill.maximum, pill.value + 1))
                }
            }
        }
    }

    Item {
        id: rightSide

        x: root.width + 8
        width: 28
        height: columnsPill.height + plus.height + 8

        Rectangle {
            id: plus

            anchors.horizontalCenter: parent.horizontalCenter
            y: 0
            width: 28
            height: 28
            radius: 14
            color: "black"
            border.width: 1
            border.color: Qt.alpha(Theme.text, 0.18)

            Label {
                anchors.centerIn: parent
                text: "+"
                color: Theme.text
                font.pixelSize: 18
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Spawn.run(["qs", "-p", Quickshell.shellDir, "ipc", "call", "catalog", "open", "home"])
            }
        }

        Pill {
            id: columnsPill

            anchors.horizontalCenter: parent.horizontalCenter
            y: plus.height + 8
            vertical: true
            value: root.columns
            minimum: 1
            apply: count => root.applyColumns(count)
        }
    }

    Binding {
        target: rightSide
        property: "y"
        value: (root.height - rightSide.height) / 2
        restoreMode: Binding.RestoreNone
    }

    Item {
        id: bottomRow

        y: root.height + 8
        x: (root.width - width) / 2
        width: rowsPill.width
        height: rowsPill.height

        Pill {
            id: rowsPill

            anchors.centerIn: parent
            value: root.rows
            minimum: 1
            apply: count => root.applyRows(count)
        }
    }

    Label {
        id: blockLabel

        y: root.height + 8 + bottomRow.height + 6
        anchors.horizontalCenter: parent.horizontalCenter
        visible: IslandConfig.layoutBlockReason !== ""
        text: IslandConfig.layoutBlockReason
        color: Theme.warning
        font.pixelSize: Tokens.fontCaption
        font.weight: Font.DemiBold
    }

    Timer {
        id: blockClear

        interval: 2600
        onTriggered: IslandConfig.layoutBlockReason = ""
    }

    Connections {
        target: IslandConfig
        function onLayoutBlockReasonChanged() {
            if (IslandConfig.layoutBlockReason !== "")
                blockClear.restart();
        }
    }

    function tileName(id) {
        return WidgetCatalog.find(id)?.title ?? id;
    }

    function blockReason(axis, next, verdict) {
        return (axis === "row" ? "Row " : "Column ") + (next + 1) + " in use by " + verdict.blockers.map(tile => root.tileName(tile.id)).join(", ");
    }

    function applyRows(count) {
        const verdict = IslandConfig.layout.resizeRows(count);
        if (verdict.ok) {
            IslandConfig.layoutBlockReason = "";
            IslandConfig.saveLayout(IslandConfig.layout.withRows(count));
        } else
            IslandConfig.layoutBlockReason = root.blockReason("row", count, verdict);
    }

    function applyColumns(count) {
        const verdict = IslandConfig.layout.resizeColumns(count);
        if (verdict.ok) {
            IslandConfig.layoutBlockReason = "";
            IslandConfig.saveLayout(IslandConfig.layout.withColumns(count));
        } else
            IslandConfig.layoutBlockReason = root.blockReason("column", count, verdict);
    }
}
