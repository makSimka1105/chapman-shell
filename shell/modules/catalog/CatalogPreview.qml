import QtQuick
import qs.core
import qs.widgets

Item {
    id: root

    required property var item
    property bool interactive: true

    readonly property bool rest: item ? item.rest : false
    readonly property real cellWidth: IslandConfig.data.home.cell?.width ?? 58
    readonly property real cellHeight: IslandConfig.data.home.cell?.height ?? 46
    readonly property real gap: IslandConfig.data.home.gap
    readonly property var state: root.item ? WidgetCatalog.demoState(root.item.kind.id, root.rest ? root.item.variant : root.item.size, root.rest) : null

    signal clicked

    width: rest ? 56 : (item.span ?? 1) * (cellWidth + gap) - gap
    height: rest ? 36 : (item.rowSpan ?? 1) * (cellHeight + gap) - gap

    Item {
        anchors.fill: parent
        clip: true

        CatalogDemo {
            anchors.fill: parent
            state: root.state
        }
    }

    WidgetDragHandler {
        enabled: root.interactive
        payload: ({ kind: root.item.kind.id, span: root.item.span, rowSpan: root.item.rowSpan, rest: root.item.rest, variant: root.item.variant, from: "catalog" })
    }

    scale: hoverArea.pressed ? TileMotion.pressScale : hover.hovered ? TileMotion.hoverScale : 1
    transformOrigin: Item.Center

    Behavior on scale {
        NumberAnimation {
            duration: hoverArea.pressed ? TileMotion.press : TileMotion.release
            easing.type: hoverArea.pressed ? Easing.InQuad : Easing.OutBack
            easing.overshoot: TileMotion.overshoot
        }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: -6
        radius: Tokens.radiusChip
        color: hover.hovered && root.interactive ? Qt.alpha(Theme.text, 0.06) : "transparent"
    }

    HoverHandler {
        id: hover
        enabled: root.interactive
    }

    MouseArea {
        id: hoverArea

        anchors.fill: parent
        enabled: root.interactive
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
