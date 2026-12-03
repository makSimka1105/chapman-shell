import QtQuick

QtObject {
    id: root

    property var items: []
    property int columns: 10
    property int rows: 4
    property real cellWidth: 58
    property real cellHeight: 46
    property real gap: 8
    property var isAvailable: null

    readonly property var slotLayout: layoutFor(items)
    readonly property var occupancy: occupancyFor(items)
    readonly property int contentRows: Math.max(1, ...occupancy.map(tile => tile.row + tile.rows))
    readonly property int contentColumns: Math.max(1, ...occupancy.map(tile => tile.col + tile.cols))
    readonly property real totalHeight: rows > 0 ? rows * cellHeight + (rows - 1) * gap : 0
    readonly property real totalWidth: columns * cellWidth + Math.max(columns - 1, 0) * gap

    function visibleItem(item) {
        return item && item.enabled !== false && (!isAvailable || isAvailable(item));
    }

    function spans(item) {
        return { cols: Math.max(1, Math.min(columns, item.span ?? 1)), rows: Math.max(1, item.rowSpan ?? 1) };
    }

    function rect(col, row, cols, rows) {
        return {
            x: col * (cellWidth + gap),
            y: row * (cellHeight + gap),
            w: cols * cellWidth + (cols - 1) * gap,
            h: rows * cellHeight + (rows - 1) * gap
        };
    }

    function layoutFor(list) {
        const slots = list.map(item => {
            if (!visibleItem(item))
                return null;
            const size = spans(item);
            const col = Math.round(item.col ?? 0);
            const row = Math.round(item.row ?? 0);
            if (col < 0 || row < 0 || col + size.cols > columns || row + size.rows > rows)
                return null;
            return Object.assign({ col: col, row: row, cols: size.cols, rows: size.rows }, rect(col, row, size.cols, size.rows));
        });
        return {
            slots: slots,
            rows: rows,
            columns: columns,
            colW: cellWidth,
            rowUnit: cellHeight,
            gap: gap,
            totalHeight: totalHeight
        };
    }

    function occupancyFor(list) {
        const tiles = [];
        layoutFor(list).slots.forEach((slot, index) => {
            if (slot)
                tiles.push({ index: index, id: list[index].id, col: slot.col, row: slot.row, cols: slot.cols, rows: slot.rows });
        });
        return tiles;
    }

    function cellAt(x, y, cols, rows) {
        return {
            col: Math.max(0, Math.min(columns - cols, Math.floor(x / (cellWidth + gap)))),
            row: Math.max(0, Math.min(root.rows - rows, Math.floor(y / (cellHeight + gap))))
        };
    }

    function intersects(a, b) {
        return a.col < b.col + b.cols && b.col < a.col + a.cols && a.row < b.row + b.rows && b.row < a.row + a.rows;
    }

    function rowBlockers(row) {
        return occupancy.filter(tile => tile.row <= row && row < tile.row + tile.rows);
    }

    function columnBlockers(col) {
        return occupancy.filter(tile => tile.col <= col && col < tile.col + tile.cols);
    }

    function resizeRows(next) {
        if (next >= rows)
            return { ok: true, blockers: [] };
        const blockers = [];
        for (let row = next; row < rows; row++)
            for (const tile of rowBlockers(row))
                if (!blockers.some(entry => entry.index === tile.index))
                    blockers.push(tile);
        return { ok: blockers.length === 0, blockers: blockers };
    }

    function resizeColumns(next) {
        if (next >= columns)
            return { ok: true, blockers: [] };
        const blockers = [];
        for (let col = next; col < columns; col++)
            for (const tile of columnBlockers(col))
                if (!blockers.some(entry => entry.index === tile.index))
                    blockers.push(tile);
        return { ok: blockers.length === 0, blockers: blockers };
    }

    function placeCheck(col, row, cols, rows, excludeIndex) {
        if (col < 0 || row < 0 || col + cols > columns || row + rows > root.rows)
            return { ok: false, blockers: [], outside: true };
        const cell = { col: col, row: row, cols: cols, rows: rows };
        const blockers = occupancy.filter(tile => tile.index !== excludeIndex && intersects(cell, tile));
        return { ok: blockers.length === 0, blockers: blockers, outside: false };
    }

    function freeCellTaken(taken, cols, rows) {
        for (let row = 0; row + rows <= root.rows; row++)
            for (let col = 0; col + cols <= columns; col++)
                if (!taken.some(cell => intersects({ col: col, row: row, cols: cols, rows: rows }, cell)))
                    return { col: col, row: row };
        return null;
    }

    function freeCell(cols, rows, excludeIndex) {
        for (let row = 0; row + rows <= root.rows; row++)
            for (let col = 0; col + cols <= columns; col++)
                if (placeCheck(col, row, cols, rows, excludeIndex).ok)
                    return { col: col, row: row };
        return null;
    }

    function withItems(list) {
        return { items: list, rows: rows, columns: columns };
    }

    function withRows(next) {
        return { items: items, rows: next, columns: columns };
    }

    function withColumns(next) {
        return { items: items, rows: rows, columns: next };
    }
}
