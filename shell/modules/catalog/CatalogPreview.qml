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
    property real reservedWidth: -1
    property real reservedHeight: -1

    readonly property bool rest: item ? item.rest : false
    readonly property real cellWidth: IslandConfig.data.home.cell?.width ?? 58
    readonly property real cellHeight: IslandConfig.data.home.cell?.height ?? 46
    readonly property real gap: IslandConfig.data.home.gap
    readonly property var fixture: root.item ? WidgetCatalog.demoState(root.item.kind.id, root.rest ? root.item.variant : root.item.size, root.rest) : null
    readonly property bool nativeRest: root.rest && restWidgets.owns(root.item.kind.id)
    readonly property real naturalWidth: content.item ? content.item.implicitWidth : 0
    readonly property real naturalHeight: content.item ? content.item.implicitHeight : 0

    signal clicked

    width: root.rest ? (root.nativeRest ? Math.max(56, root.naturalWidth) : root.cellWidth) : (root.reservedWidth >= 0 ? root.reservedWidth : (item.span ?? 1) * (cellWidth + gap) - gap)
    height: root.rest ? (root.nativeRest ? Math.max(36, root.naturalHeight) : root.cellHeight) : (root.reservedHeight >= 0 ? root.reservedHeight : (item.rowSpan ?? 1) * (cellHeight + gap) - gap)

    HomeWidgets {
        id: homeWidgets
    }

    RestWidgets {
        id: restWidgets

        output: ""
    }

    Item {
        anchors.fill: parent

        CatalogDemo {
            anchors.fill: parent

            Loader {
                id: content

                anchors.centerIn: parent
                width: root.nativeRest ? implicitWidth : parent.width
                height: root.nativeRest ? implicitHeight : parent.height
                sourceComponent: root.rest ? restWidgets.component(root.item.kind.id) : homeWidgets.delegate
                onLoaded: {
                    if (root.rest) {
                        if ("variant" in item)
                            item.variant = Qt.binding(() => root.item.variant);
                        if ("fixture" in item)
                            item.fixture = Qt.binding(() => root.fixture);
                        return;
                    }
                    item.tileData = Qt.binding(() => ({ id: root.item.kind.id, span: root.item.span, rowSpan: root.item.rowSpan, variant: root.item.variant, bg: false, fixture: root.fixture, moduleData: ({}) }));
                }
            }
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
