import QtQuick
import qs.core
import qs.services
import qs.modules.home
import qs.modules.notch
import qs.widgets

Item {
    id: root

    required property var item
    property bool interactive: true

    readonly property bool rest: item ? item.rest : false
    readonly property real cellWidth: IslandConfig.data.home.cell.width
    readonly property real cellHeight: IslandConfig.data.home.cell.height
    readonly property real gap: IslandConfig.data.home.gap

    signal clicked

    width: rest ? Math.max(56, natural.width) : (item.span ?? 1) * (cellWidth + gap) - gap
    height: rest ? 36 : (item.rowSpan ?? 1) * (cellHeight + gap) - gap

    HomeWidgets { id: homeWidgets }
    RestWidgets { id: restWidgets; output: Compositor.focusedOutput }

    Loader {
        anchors.fill: parent
        enabled: false
        active: !root.rest && root.item !== null
        sourceComponent: homeWidgets.delegate
        onLoaded: item.tileData = Qt.binding(() => ({ id: root.item.kind.id, span: root.item.span, rowSpan: root.item.rowSpan }))
    }

    Loader {
        id: natural
        anchors.centerIn: parent
        enabled: false
        active: root.rest && root.item !== null
        sourceComponent: active ? restWidgets.component(root.item.kind.id) : null
        onLoaded: {
            if ("variant" in item)
                item.variant = Qt.binding(() => root.item.variant);
            if ("moduleId" in item)
                item.moduleId = root.item.kind.id;
        }
    }

    WidgetDragHandler {
        enabled: root.interactive
        payload: ({ kind: root.item.kind.id, span: root.item.span, rowSpan: root.item.rowSpan, rest: root.item.rest, variant: root.item.variant, from: "catalog" })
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
        anchors.fill: parent
        enabled: root.interactive
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
