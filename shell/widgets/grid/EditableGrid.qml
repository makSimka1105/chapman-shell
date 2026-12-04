pragma ComponentBehavior: Bound

import QtQuick
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    property string outputName
    property bool editMode: false
    property var sourceItems: []
    property var model: IslandConfig.layout
    readonly property int columns: model.columns
    readonly property int rows: model.rows
    readonly property real cellWidth: model.cellWidth
    readonly property real cellHeight: model.cellHeight
    readonly property real gap: model.gap
    property Component delegate: null
    property var commitHandler: null
    property int draggingSourceIndex: -1
    property var dragCell: null
    property var sizePreview: null
    property var pinnedCells: null
    property bool animateLayout: false

    readonly property alias tileModel: tiles
    readonly property bool interacting: draggingSourceIndex >= 0 || sizePreview !== null
    readonly property var layoutItems: {
        if (root === DragManager.receiver?.grid && DragManager.preview) return DragManager.preview;
        const changes = sizePreview ? sizePreview.changes : null;
        const index = sizePreview ? sizePreview.index : -1;
        if (index < 0 || !changes)
            return sourceItems;
        const merged = Object.assign({}, sourceItems[index], changes);
        if (merged.span !== undefined)
            merged.span = Math.max(1, Math.min(columns - merged.col, merged.span));
        if (merged.rowSpan !== undefined) {
            merged.rowSpan = Math.max(1, Math.min(rows - merged.row, merged.rowSpan));
            if (merged.row < 0) {
                merged.rowSpan = Math.max(1, merged.rowSpan + merged.row);
                merged.row = 0;
            }
        }
        return sourceItems.map((item, i) => i === index ? merged : item);
    }
    readonly property var slotLayout: model.layoutFor(layoutItems)

    signal removeRequested(int index)

    property var ghost: null

    function fadeOut(index) {
        const slot = slotLayout.slots[index];
        if (!slot)
            return;
        ghost = { x: slot.x, y: slot.y, w: slot.w, h: slot.h };
        ghostTimer.restart();
    }

    Timer {
        id: ghostTimer
        interval: TileMotion.disappear
        onTriggered: root.ghost = null
    }

    implicitWidth: columns * cellWidth + Math.max(columns - 1, 0) * gap
    implicitHeight: slotLayout.totalHeight
    width: implicitWidth
    height: implicitHeight

    function pin() {
        pinnedCells = model.layoutFor(sourceItems).slots;
    }

    function cancelInteraction() {
        draggingSourceIndex = -1;
        dragCell = null;
        sizePreview = null;
        pinnedCells = null;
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
        const cell = model.cellAt(x, y, slot.cols, slot.rows);
        if (dragCell && dragCell.col === cell.col && dragCell.row === cell.row)
            return;
        dragCell = cell;
    }

    function endDrag() {
        if (draggingSourceIndex < 0)
            return;
        const origin = pinnedCells[draggingSourceIndex];
        const target = dragCell;
        const items = sourceItems.slice();
        let moved = false;
        if (target !== null && (target.col !== origin.col || target.row !== origin.row)) {
            const targetRect = { col: target.col, row: target.row, cols: origin.cols, rows: origin.rows };
            const others = model.occupancyFor(sourceItems).filter(tile => tile.index !== draggingSourceIndex);
            const overlaps = others.filter(tile => model.intersects(targetRect, tile));
            const taken = others.filter(tile => overlaps.every(entry => entry.index !== tile.index));
            taken.push(targetRect);
            const displaced = [];
            let fits = true;
            for (const entry of overlaps) {
                if (overlaps.length === 1 && entry.cols <= origin.cols && entry.rows <= origin.rows && !taken.some(cell => model.intersects({ col: origin.col, row: origin.row, cols: entry.cols, rows: entry.rows }, cell))) {
                    displaced.push({ index: entry.index, col: origin.col, row: origin.row });
                    continue;
                }
                const free = model.freeCellTaken(taken, entry.cols, entry.rows);
                if (free === null) {
                    IslandConfig.layoutBlockReason = "No space for " + tileName(entry.id);
                    fits = false;
                    break;
                }
                taken.push({ col: free.col, row: free.row, cols: entry.cols, rows: entry.rows });
                displaced.push({ index: entry.index, col: free.col, row: free.row });
            }
            if (fits) {
                items[draggingSourceIndex] = Object.assign({}, sourceItems[draggingSourceIndex], { col: target.col, row: target.row });
                for (const entry of displaced)
                    items[entry.index] = Object.assign({}, sourceItems[entry.index], { col: entry.col, row: entry.row });
                moved = true;
            }
        }
        cancelInteraction();
        if (moved && commitHandler) {
            IslandConfig.layoutBlockReason = "";
            commitHandler(items);
        }
    }

    function tileName(id) {
        return WidgetCatalog.find(id)?.title ?? id;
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
        const index = sizePreview.index;
        const item = sourceItems[index];
        const changed = item && Object.keys(sizePreview.changes).some(key => item[key] !== sizePreview.changes[key]);
        const items = layoutItems.slice();
        const merged = items[index];
        const verdict = changed ? model.placeCheck(merged.col ?? 0, merged.row ?? 0, merged.span ?? 1, merged.rowSpan ?? 1, index) : { ok: true };
        cancelInteraction();
        if (!verdict.ok) {
            IslandConfig.layoutBlockReason = verdict.outside ? "Outside the grid" : "In use by " + verdict.blockers.map(tile => tileName(tile.id)).join(", ");
            return;
        }
        if (changed && commitHandler) {
            IslandConfig.layoutBlockReason = "";
            commitHandler(items);
        }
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
        readonly property var origin: root.draggingSourceIndex >= 0 ? root.slotLayout.slots[root.draggingSourceIndex] ?? null : null
        readonly property var target: origin && root.dragCell ? root.model.rect(root.dragCell.col, root.dragCell.row, origin.cols, origin.rows) : null

        visible: target !== null
        x: target ? target.x : 0
        y: target ? target.y : 0
        width: target ? target.w : 0
        height: target ? target.h : 0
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

    Rectangle {
        readonly property var dropRect: root === DragManager.receiver?.grid && DragManager.cell !== null ? root.model.rect(DragManager.cell.col, DragManager.cell.row, DragManager.payload?.span ?? 1, DragManager.payload?.rowSpan ?? 1) : null

        visible: dropRect !== null
        x: dropRect ? dropRect.x : 0
        y: dropRect ? dropRect.y : 0
        width: dropRect ? dropRect.w : 0
        height: dropRect ? dropRect.h : 0
        radius: Tokens.radiusRow; color: Qt.alpha(Theme.accent,0.22); border.color: Theme.accent
    }

    Rectangle {
        id: ghostTile

        readonly property var ghostRect: root.ghost

        visible: ghostRect !== null
        x: ghostRect ? ghostRect.x : 0
        y: ghostRect ? ghostRect.y : 0
        width: ghostRect ? ghostRect.w : 0
        height: ghostRect ? ghostRect.h : 0
        radius: Tokens.radiusRow
        color: Theme.card
        scale: visible ? 1 : 0.85
        opacity: visible ? 1 : 0

        onVisibleChanged: if (visible) {
            scale = 1;
            opacity = 1;
            fade.restart();
        }

        ParallelAnimation {
            id: fade
            NumberAnimation { target: ghostTile; property: "opacity"; to: 0; duration: TileMotion.disappear; easing.type: Easing.OutQuad }
            NumberAnimation { target: ghostTile; property: "scale"; to: 0.85; duration: TileMotion.disappear; easing.type: Easing.OutQuad }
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