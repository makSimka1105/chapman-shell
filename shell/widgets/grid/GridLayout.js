function packCells(cards, order, columns, isAvailable) {
    const cells = [];
    const taken = [];
    let rows = 0;
    for (let p = 0; p < order.length; p++) {
        const sourceIndex = order[p];
        const card = cards[sourceIndex];
        if (!card)
            continue;
        if (isAvailable && !isAvailable(card.id)) {
            cells[sourceIndex] = null;
            continue;
        }
        const w = Math.max(1, Math.min(columns, card.span ?? 1));
        const h = Math.max(1, card.rowSpan ?? 1);
        const cell = positioned(card) ? settle(taken, Math.max(0, Math.min(columns - w, card.col)), Math.max(0, card.row), w, h) : firstFit(taken, columns, w, h);
        taken.push(cell);
        cells[sourceIndex] = cell;
    }
    for (let i = 0; i < cells.length; i++) {
        const cell = cells[i];
        if (!cell)
            continue;
        rows = Math.max(rows, cell.y + cell.h);
        cells[i] = { col: cell.x, row: cell.y, cols: cell.w, rows: cell.h };
    }
    return { cells: cells, rows: rows };
}

function positioned(card) {
    return Number.isFinite(card.col) && Number.isFinite(card.row);
}

function overlaps(taken, x, y, w, h) {
    return taken.some(cell => x < cell.x + cell.w && cell.x < x + w && y < cell.y + cell.h && cell.y < y + h);
}

function settle(taken, x, y, w, h) {
    while (overlaps(taken, x, y, w, h))
        y++;
    return { x: x, y: y, w: w, h: h };
}

function firstFit(taken, columns, w, h) {
    const ceiling = taken.reduce((top, cell) => Math.max(top, cell.y + cell.h), 0);
    for (let y = 0; y < ceiling; y++)
        for (let x = 0; x + w <= columns; x++)
            if (!overlaps(taken, x, y, w, h))
                return { x: x, y: y, w: w, h: h };
    return { x: 0, y: ceiling, w: w, h: h };
}

function packSlots(cards, order, columns, cellWidth, cellHeight, gap, isAvailable) {
    const packed = packCells(cards, order, columns, isAvailable);
    const layout = {
        slots: [],
        rows: packed.rows,
        totalHeight: packed.rows > 0 ? packed.rows * cellHeight + (packed.rows - 1) * gap : 0,
        columns: columns,
        colW: cellWidth,
        rowUnit: cellHeight,
        gap: gap
    };
    layout.slots = packed.cells.map(cell => cell ? Object.assign(slotRect(layout, cell.col, cell.row, cell.cols, cell.rows), cell) : null);
    return layout;
}

function slotRect(layout, col, row, cols, rows) {
    return {
        x: col * (layout.colW + layout.gap),
        y: row * (layout.rowUnit + layout.gap),
        w: cols * layout.colW + (cols - 1) * layout.gap,
        h: rows * layout.rowUnit + (rows - 1) * layout.gap
    };
}

function cellAt(layout, x, y, cols) {
    const col = Math.round(x / (layout.colW + layout.gap));
    return {
        col: Math.max(0, Math.min(layout.columns - cols, col)),
        row: Math.max(0, Math.round(y / (layout.rowUnit + layout.gap)))
    };
}

function placedItems(items, slots) {
    return items.map((item, i) => slots[i] ? Object.assign({}, item, { col: slots[i].col, row: slots[i].row }) : item);
}

function orderedItems(items, slots) {
    const placed = [];
    const holes = [];
    items.forEach((item, i) => {
        if (slots[i])
            placed.push({ item: item, cell: slots[i] });
        else
            holes.push({ item: item, index: i });
    });
    placed.sort((a, b) => a.cell.row - b.cell.row || a.cell.col - b.cell.col);
    const result = placed.map(entry => plain(entry.item));
    for (const hole of holes)
        result.splice(Math.min(hole.index, result.length), 0, plain(hole.item));
    return result;
}

function plain(item) {
    return { id: item.id, span: item.span ?? 1, rowSpan: item.rowSpan ?? 1 };
}