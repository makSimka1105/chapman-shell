function packCells(cards, order, columns, isAvailable) {
    const cells = [];
    const taken = [];
    let rows = 0;
    for (let p = 0; p < order.length; p++) {
        const sourceIndex = order[p];
        const card = cards[sourceIndex];
        if (!card)
            continue;
        if (isAvailable && !isAvailable(card)) {
            cells[sourceIndex] = null;
            continue;
        }
        const w = Math.max(1, Math.min(columns, card.span ?? 1));
        const h = Math.max(1, card.rowSpan ?? 1);
        const cell = positioned(card) ? firstFree(taken, Math.max(0, Math.min(columns - w, card.col)), Math.max(0, card.row), w, h) : firstFit(taken, columns, w, h);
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

function compactCells(cards, columns, current) {
    const order = cards.map((_, i) => i).sort((a, b) => (cards[b].rowSpan ?? 1) - (cards[a].rowSpan ?? 1) || (cards[b].span ?? 1) - (cards[a].span ?? 1));
    const sizes = cards.map(card => ({ span: Math.min(columns, card.span ?? 1), rowSpan: card.rowSpan ?? 1 }));
    const greedy = packCells(sizes, order, columns, null);
    const best = greedy.rows < current.rows ? greedy : current;
    const area = sizes.reduce((sum, size) => sum + size.span * size.rowSpan, 0);
    const minimum = Math.max(1, Math.ceil(area / columns), ...sizes.map(size => size.rowSpan));
    for (let rows = minimum; rows < best.rows; rows++) {
        const cells = fitRows(sizes, order, columns, rows, columns * rows - area);
        if (cells)
            return { cells, rows };
    }
    return best;
}

function fitRows(sizes, order, columns, rows, gaps) {
    const occupied = Array(rows).fill(0);
    const cells = Array(sizes.length).fill(null);
    function place(start, remaining, holes) {
        if (!remaining)
            return true;
        let pos = start;
        while (pos < columns * rows && (occupied[Math.floor(pos / columns)] & (1 << (pos % columns))))
            pos++;
        if (pos === columns * rows)
            return false;
        const col = pos % columns, row = Math.floor(pos / columns);
        let previous = -1;
        for (const i of order) {
            if (cells[i])
                continue;
            const { span, rowSpan } = sizes[i];
            const shape = span + rowSpan * (columns + 1);
            if (previous === shape || col + span > columns || row + rowSpan > rows)
                continue;
            previous = shape;
            const mask = ((1 << span) - 1) << col;
            let bottom = row;
            while (bottom < row + rowSpan && !(occupied[bottom] & mask))
                bottom++;
            if (bottom < row + rowSpan)
                continue;
            cells[i] = { col, row, cols: span, rows: rowSpan };
            for (let y = row; y < bottom; y++) occupied[y] |= mask;
            if (place(pos + 1, remaining - 1, holes))
                return true;
            for (let y = row; y < bottom; y++) occupied[y] &= ~mask;
            cells[i] = null;
        }
        return holes > 0 && place(pos + 1, remaining, holes - 1);
    }
    return place(0, order.length, gaps) ? cells : null;
}

function positioned(card) {
    return Number.isFinite(card.col) && Number.isFinite(card.row);
}

function overlaps(taken, x, y, w, h) {
    return taken.some(cell => x < cell.x + cell.w && cell.x < x + w && y < cell.y + cell.h && cell.y < y + h);
}

function firstFree(taken, x, y, w, h) {
    while (overlaps(taken, x, y, w, h))
        if (++y > 256)
            return { x: x, y: 999, w: w, h: h };
    return { x: x, y: y, w: w, h: h };
}

function freeCell(taken, columns, row, w, h, rows) {
    for (let y = row; y + h <= rows; y++)
        for (let x = 0; x + w <= columns; x++)
            if (!overlaps(taken, x, y, w, h))
                return { x: x, y: y, w: w, h: h };
    return null;
}

function firstFit(taken, columns, w, h) {
    const ceiling = taken.reduce((top, cell) => Math.max(top, cell.y + cell.h), 0);
    for (let y = 0; y < ceiling; y++)
        for (let x = 0; x + w <= columns; x++)
            if (!overlaps(taken, x, y, w, h))
                return { x: x, y: y, w: w, h: h };
    return { x: 0, y: ceiling, w: w, h: h };
}

var maxColumns = 16;
var maxRows = 16;

function fixedSlots(cards, columns, cellWidth, cellHeight, gap, isAvailable, rows) {
    const slots = cards.map(card => {
        if (!card || (isAvailable && !isAvailable(card)))
            return null;
        const cols = Math.max(1, Math.min(columns, card.span ?? 1));
        const col = Math.max(0, Math.min(columns - cols, Math.round(card.col ?? 0)));
        const rowSpan = Math.max(1, card.rowSpan ?? 1);
        const row = Math.max(0, Math.round(card.row ?? 0));
        if (row + rowSpan > rows || (card.col ?? 0) + cols > columns)
            return null;
        return Object.assign({ col: col, row: row, cols: cols, rows: rowSpan }, slotRect({ colW: cellWidth, rowUnit: cellHeight, gap: gap }, col, row, cols, rowSpan));
    });
    return {
        slots: slots,
        rows: rows,
        totalHeight: rows > 0 ? rows * cellHeight + (rows - 1) * gap : 0,
        columns: columns,
        colW: cellWidth,
        rowUnit: cellHeight,
        gap: gap
    };
}

function slotRect(layout, col, row, cols, rows) {
    return {
        x: col * (layout.colW + layout.gap),
        y: row * (layout.rowUnit + layout.gap),
        w: cols * layout.colW + (cols - 1) * layout.gap,
        h: rows * layout.rowUnit + (rows - 1) * layout.gap
    };
}

function cellAt(layout, x, y, cols, rows) {
    const col = Math.floor(x / (layout.colW + layout.gap));
    return {
        col: Math.max(0, Math.min(layout.columns - cols, col)),
        row: Math.max(0, Math.min(layout.rows - rows, Math.floor(y / (layout.rowUnit + layout.gap))))
    };
}
