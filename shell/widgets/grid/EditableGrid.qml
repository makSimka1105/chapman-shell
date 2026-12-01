pragma ComponentBehavior: Bound

import QtQuick
import qs.core
import qs.services
import "GridLayout.js" as GridUtils

Item {
    id: root

    property bool editMode: false
    property var sourceItems: []
    property int columns: 3
    property real cellWidth: 58
    property real cellHeight: 46
    property real gap: 8
    property Component delegate: null
    property var isAvailable: null
    property var commitHandler: null
    property int draggingSourceIndex: -1
    property var dragCell: null
    property var sizePreview: null
    property var pinnedCells: null
    property real heldHeight: 0
    property bool animateLayout: false

    readonly property alias tileModel: tiles
    readonly property bool interacting: draggingSourceIndex >= 0 || sizePreview !== null
    readonly property int interactingIndex: draggingSourceIndex >= 0 ? draggingSourceIndex : (sizePreview ? sizePreview.index : -1)
    readonly property var placementOrder: {
        const order = sourceItems.map((item, i) => i);
        if (interactingIndex < 0)
            return order;
        order.splice(interactingIndex, 1);
        order.unshift(interactingIndex);
        return order;
    }
    readonly property var layoutItems: {
        const changes = sizePreview ? sizePreview.changes : dragCell;
        if (interactingIndex < 0 || !changes)
            return sourceItems;
        const anchor = sizePreview && pinnedCells ? pinnedCells[interactingIndex] : null;
        const merged = Object.assign({}, anchor ? { col: anchor.col, row: anchor.row } : {}, changes);
        if (merged.span !== undefined)
            merged.span = Math.max(1, Math.min(columns - merged.col, merged.span));
        if (merged.rowSpan !== undefined) {
            merged.rowSpan = Math.max(1, merged.rowSpan);
            if (merged.row < 0) {
                merged.rowSpan = Math.max(1, merged.rowSpan + merged.row);
                merged.row = 0;
            }
        }
        return sourceItems.map((item, i) => i === interactingIndex ? Object.assign({}, item, merged) : item);
    }
    readonly property var slotLayout: GridUtils.packSlots(layoutItems, placementOrder, columns, cellWidth, cellHeight, gap, isAvailable)

    signal removeRequested(int index)

    implicitWidth: columns * cellWidth + Math.max(columns - 1, 0) * gap
    implicitHeight: interacting ? Math.max(heldHeight, slotLayout.totalHeight) : slotLayout.totalHeight
    width: implicitWidth
    height: implicitHeight

    function pin() {
        pinnedCells = slotLayout.slots.slice();
        heldHeight = slotLayout.totalHeight;
    }

    function cancelInteraction() {
        draggingSourceIndex = -1;
        dragCell = null;
        sizePreview = null;
        pinnedCells = null;
        heldHeight = 0;
    }

    function beginDrag(sourceIndex) {
        if (!editMode || interacting || !sourceItems[sourceIndex])
            return;
        pin();
        draggingSourceIndex = sourceIndex;
    }

    function updateDragTarget(x, y) {
        const slot = draggingSourceIndex >= 0 ? slotLayout.slots[draggingSourceIndex] : null;
        if (!slot)
            return;
        const cell = GridUtils.cellAt(slotLayout, x, y, slot.cols);
        if (dragCell && dragCell.col === cell.col && dragCell.row === cell.row)
            return;
        dragCell = cell;
    }

    function endDrag() {
        if (draggingSourceIndex < 0)
            return;
        const items = GridUtils.orderedItems(layoutItems, slotLayout.slots);
        const moved = pinnedCells.some((cell, i) => cell && slotLayout.slots[i] && (cell.col !== slotLayout.slots[i].col || cell.row !== slotLayout.slots[i].row));
        cancelInteraction();
        if (moved && commitHandler)
            commitHandler(items);
    }

    function previewSize(index, changes) {
        if (!editMode || draggingSourceIndex >= 0 || !sourceItems[index])
            return;
        if (sizePreview && sizePreview.index === index && JSON.stringify(sizePreview.changes) === JSON.stringify(changes))
            return;
        if (!pinnedCells)
            pin();
        sizePreview = { index: index, changes: changes };
    }

    function commitSize() {
        if (!sizePreview)
            return;
        const item = sourceItems[sizePreview.index];
        const changed = item && Object.keys(sizePreview.changes).some(key => item[key] !== sizePreview.changes[key]);
        const items = GridUtils.orderedItems(layoutItems, slotLayout.slots);
        cancelInteraction();
        if (changed && commitHandler)
            commitHandler(items);
    }

    function commitChange(index, changes) {
        previewSize(index, changes);
        commitSize();
    }

    function syncTiles() {
        cancelInteraction();
        const seen = {};
        const keys = sourceItems.map(item => {
            const base = String(item.id ?? "");
            const count = seen[base] || 0;
            seen[base] = count + 1;
            return base + "#" + count;
        });
        for (let i = tiles.count - 1; i >= 0; i--)
            if (keys.indexOf(tiles.get(i).key) < 0)
                tiles.remove(i);
        for (let p = 0; p < keys.length; p++) {
            const json = JSON.stringify(sourceItems[p]);
            let current = -1;
            for (let j = p; j < tiles.count; j++)
                if (tiles.get(j).key === keys[p]) {
                    current = j;
                    break;
                }
            if (current < 0) {
                tiles.insert(p, { key: keys[p], json: json });
                continue;
            }
            if (current !== p)
                tiles.move(current, p, 1);
            if (tiles.get(p).json !== json)
                tiles.setProperty(p, "json", json);
        }
    }

    onSourceItemsChanged: syncTiles()
    onEditModeChanged: if (!editMode) cancelInteraction()
    Component.onCompleted: syncTiles()

    Timer {
        interval: 0
        running: root.width > 0 && !root.animateLayout
        onTriggered: root.animateLayout = true
    }

    ListModel {
        id: tiles
    }

    Repeater {
        model: root.editMode ? root.columns * Math.max(root.slotLayout.rows, 1) : 0

        Rectangle {
            required property int index

            x: (index % root.columns) * (root.cellWidth + root.gap)
            y: Math.floor(index / root.columns) * (root.cellHeight + root.gap)
            width: root.cellWidth
            height: root.cellHeight
            radius: Tokens.radiusRow
            color: "transparent"
            border.width: 1
            border.color: Theme.faint
        }
    }

    Rectangle {
        readonly property var slot: root.draggingSourceIndex >= 0 ? root.slotLayout.slots[root.draggingSourceIndex] ?? null : null

        visible: slot !== null
        x: slot ? slot.x : 0
        y: slot ? slot.y : 0
        width: slot ? slot.w : 0
        height: slot ? slot.h : 0
        radius: Tokens.radiusRow
        color: Qt.alpha(Theme.accent, 0.16)

        Behavior on x {
            NumberAnimation {
                duration: Tokens.durationFast
                easing.type: Easing.OutCubic
            }
        }
        Behavior on y {
            NumberAnimation {
                duration: Tokens.durationFast
                easing.type: Easing.OutCubic
            }
        }
    }

    Repeater {
        model: tiles

        GridSlot {
            grid: root
            onRemoveRequested: root.removeRequested(index)
        }
    }
}