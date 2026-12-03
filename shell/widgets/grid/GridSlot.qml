import QtQuick
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    required property int index
    required property string json
    required property var grid

    readonly property var tile: JSON.parse(json)
    readonly property var slot: grid.slotLayout.slots[index] ?? null
    readonly property bool dragging: grid.draggingSourceIndex === index
    readonly property bool resizing: grid.sizePreview !== null && grid.sizePreview.index === index
    readonly property bool raised: dragging || resizing
    readonly property int previewSpan: resizing ? grid.sizePreview.changes.span ?? tile.span ?? 1 : tile.span ?? 1
    readonly property int previewRows: resizing ? grid.sizePreview.changes.rowSpan ?? tile.rowSpan ?? 1 : tile.rowSpan ?? 1
    property var dragOrigin: null
    property var resizeOrigin: null

    Component.onCompleted: {
        appearDelay.interval = Math.max(0, index * TileMotion.stagger);
        appearDelay.start();
    }

    Timer {
        id: appearDelay
        onTriggered: appear.start()
    }

    opacity: 0
    scale: TileMotion.appearFrom

    ParallelAnimation {
        id: appear

        NumberAnimation { target: root; property: "opacity"; to: 1; duration: TileMotion.appear; easing.type: Easing.OutBack; easing.overshoot: TileMotion.overshoot }
        NumberAnimation { target: root; property: "scale"; to: 1; duration: TileMotion.appear; easing.type: Easing.OutBack; easing.overshoot: TileMotion.overshoot }
    }
    NumberAnimation { id: landing; target: root; property: "scale"; from: 0.85; to: 1; duration: Tokens.durationMove; easing.type: Easing.OutBack }

    signal removeRequested

    function moveDrag(scenePosition) {
        if (!dragOrigin || !dragging)
            return;
        const point = grid.mapFromItem(null, scenePosition.x, scenePosition.y);
        dragX = dragOrigin.x + point.x - dragOrigin.px;
        dragY = dragOrigin.y + point.y - dragOrigin.py;
        grid.updateDragTarget(point.x, point.y);
    }

    function beginResize(px, py, edge) {
        if (!slot || grid.interacting)
            return;
        const point = mapToItem(null, px, py);
        resizeOrigin = { x: point.x, y: point.y, w: slot.w, h: slot.h, row: slot.row, rows: slot.rows, edge: edge };
        grid.previewSize(index, { span: tile.span ?? 1, rowSpan: tile.rowSpan ?? 1 });
    }

    function resizeTo(px, py) {
        if (!resizeOrigin || !grid.editMode)
            return;
        const point = mapToItem(null, px, py);
        if (resizeOrigin.edge === "right") {
            const width = resizeOrigin.w + point.x - resizeOrigin.x;
            grid.previewSize(index, { span: Math.max(1, Math.round((width + grid.gap) / (grid.cellWidth + grid.gap))) });
        } else if (resizeOrigin.edge === "bottom") {
            const height = resizeOrigin.h + point.y - resizeOrigin.y;
            grid.previewSize(index, { rowSpan: Math.max(1, Math.round((height + grid.gap) / (grid.cellHeight + grid.gap))) });
        } else {
            const grow = Math.round((resizeOrigin.y - point.y) / (grid.cellHeight + grid.gap));
            const rows = Math.max(1, resizeOrigin.rows + grow);
            grid.previewSize(index, { rowSpan: rows, row: resizeOrigin.row - (rows - resizeOrigin.rows) });
        }
    }

    function finishResize() {
        if (!resizeOrigin)
            return;
        grid.commitSize();
        resizeOrigin = null;
    }

    function cancelResize() {
        if (!resizeOrigin)
            return;
        grid.cancelInteraction();
        resizeOrigin = null;
    }

    onDraggingChanged: if (!dragging) dragOrigin = null
    onResizingChanged: if (!resizing) resizeOrigin = null

    visible: slot !== null
    width: slot ? slot.w : 0
    height: slot ? slot.h : 0
    z: raised ? 2 : hoverTracker.hovered ? 1 : 0

    property real dragX: 0
    property real dragY: 0
    x: dragging && dragOrigin ? dragX : slot?.x ?? 0
    y: dragging && dragOrigin ? dragY : slot?.y ?? 0

    Behavior on x {
        enabled: !root.dragging && root.resizeOrigin === null && root.grid.animateLayout
        SpringAnimation {
            spring: TileMotion.spring
            damping: TileMotion.damping
            mass: 0.8
            epsilon: 0.001
        }
    }

    Behavior on y {
        enabled: !root.dragging && root.resizeOrigin === null && root.grid.animateLayout
        SpringAnimation {
            spring: TileMotion.spring
            damping: TileMotion.damping
            mass: 0.8
            epsilon: 0.001
        }
    }

    Behavior on width {
        enabled: !root.dragging && root.resizeOrigin === null && root.grid.animateLayout
        NumberAnimation {
            duration: Tokens.durationFast
            easing.type: Easing.OutCubic
        }
    }

    Behavior on height {
        enabled: !root.dragging && root.resizeOrigin === null && root.grid.animateLayout
        NumberAnimation {
            duration: Tokens.durationFast
            easing.type: Easing.OutCubic
        }
    }

    Loader {
        id: content

        anchors.fill: parent
        sourceComponent: root.grid.delegate
        active: root.slot !== null && root.grid.delegate !== null
        enabled: !root.grid.editMode
        onLoaded: item.tileData = Qt.binding(() => root.grid.layoutItems[root.index] ?? root.tile)
    }

    HoverHandler {
        id: hoverTracker
        enabled: root.grid.editMode
    }

    MouseArea {
        anchors.fill: parent
        z: 1
        visible: root.grid.editMode
        enabled: visible && (root.dragOrigin !== null || !root.grid.interacting)
        acceptedButtons: Qt.NoButton
        hoverEnabled: true
        cursorShape: root.dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        onWheel: wheel => wheel.accepted = true
    }

    WidgetDragHandler {
        enabled: root.grid.editMode && root.grid === DragManager.screens[root.grid.outputName]?.grid && !root.grid.interacting
        payload: ({kind:root.tile.id,span:root.slot?.cols ?? 1,rowSpan:root.slot?.rows ?? 1,from:"grid",index:root.index})
    }
    Connections {
        target: DragManager
        function onSettled(index) { if (index === root.index) landing.restart(); }
    }
    DragHandler {
        target: null
        enabled: root.grid !== DragManager.screens[root.grid.outputName]?.grid && root.grid.editMode && (root.dragOrigin !== null || !root.grid.interacting)
        cursorShape: Qt.ClosedHandCursor

        onGrabChanged: (transition, point) => {
            if (transition === PointerDevice.GrabExclusive) {
                const origin = root.grid.mapFromItem(null, point.scenePressPosition.x, point.scenePressPosition.y);
                root.dragX = root.x;
                root.dragY = root.y;
                root.dragOrigin = { x: root.x, y: root.y, px: origin.x, py: origin.y };
                root.grid.beginDrag(root.index);
                root.moveDrag(point.scenePosition);
            } else if (transition === PointerDevice.UngrabExclusive) {
                if (root.dragging && root.grid.editMode)
                    root.grid.endDrag();
                else if (root.dragging)
                    root.grid.cancelInteraction();
                root.dragOrigin = null;
            } else if (transition === PointerDevice.CancelGrabExclusive) {
                if (root.dragging)
                    root.grid.cancelInteraction();
                root.dragOrigin = null;
            }
        }

        onCentroidChanged: if (active) root.moveDrag(centroid.scenePosition)
    }

    Loader {
        anchors.fill: parent
        z: 2
        active: root.grid.editMode && root.slot !== null

        sourceComponent: GridEditChrome {
            dragging: root.dragging
            resizing: root.resizing
            sizeText: root.previewSpan + "x" + root.previewRows
            onNextSizeRequested: {
                const w = root.slot.cols;
                const h = root.slot.rows;
                root.grid.commitChange(root.index, { span: w === 1 || h === 1 ? 2 : 1, rowSpan: w === 2 && h === 1 ? 2 : 1 });
            }
            onRemoveRequested: root.removeRequested()
            onResizeStarted: (px, py, edge) => root.beginResize(px, py, edge)
            onResizeMoved: (px, py) => root.resizeTo(px, py)
            onResizeEnded: root.finishResize()
            onResizeCanceled: root.cancelResize()
        }
    }
}