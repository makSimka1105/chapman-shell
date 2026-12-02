pragma Singleton
import QtQuick
import Quickshell
import "../widgets/grid/GridLayout.js" as GridUtils

Singleton {
    id: root

    readonly property string runtime: Quickshell.env("CHAPMAN_STATE") || Quickshell.env("HOME") + "/.local/state/chapman-shell"
    readonly property string userPath: runtime + "/config/island.json"
    readonly property alias defaults: store.defaults
    readonly property alias data: store.data
    readonly property alias userExists: store.userExists

    property bool homeEditing: false
    property var editGrid: null
    property bool restEditing: false
    property var restZones: null

    readonly property var homeItems: {
        const home = data.home ?? {};
        const items = home.items ?? [];
        const tiles = home.tiles;
        const masonry = items.some(entry => entry.col !== undefined && entry.row === undefined) || (items.length === 0 && Array.isArray(tiles));
        if (!masonry)
            return items;
        const sizes = { media: { span: 4, rowSpan: 2 }, clock: { span: 2, rowSpan: 2 }, battery: { span: 2, rowSpan: 2 }, links: { span: 2, rowSpan: 3 }, usage: { span: 3, rowSpan: 3 } };
        const legacy = { tiling: "chapman/tiling", lid: "chapman/lid", limits: "chapman/limits", ipad: "chapman/ipad" };
        const widgets = items.filter(entry => entry.id !== "tiles").map(entry => Object.assign({ id: entry.id, span: 1, rowSpan: 1 }, sizes[entry.id], entry.enabled === undefined ? {} : { enabled: entry.enabled }));
        const buttons = (Array.isArray(tiles) ? tiles : (defaults.home.items ?? []).filter(entry => sizes[entry.id] === undefined)).map(tile => typeof tile === "string" ? { id: legacy[tile] ?? tile, span: 1, rowSpan: 1 } : { id: legacy[tile.id] ?? tile.id, span: tile.span ?? 1, rowSpan: tile.rowSpan ?? 1 });
        return widgets.concat(buttons);
    }

    function setHomeItems(items) {
        set("home.items", items);
        reset("home.tiles");
    }

    readonly property var visibleItems: homeItems.filter(item => item.enabled !== false)
    readonly property var packing: GridUtils.packCells(visibleItems, visibleItems.map((item, i) => i), data.home.columns ?? 10, null)
    readonly property var compactPacking: GridUtils.compactCells(visibleItems, data.home.columns ?? 10, packing)
    readonly property int contentRows: Math.max(1, compactPacking.rows)
    readonly property int contentColumns: Math.max(1, visibleItems.reduce((width, item) => Math.max(width, (item.col ?? 0) + (item.span ?? 1)), 1))

    function repack(keepRows) {
        const items = visibleItems;
        const hidden = homeItems.filter(item => item.enabled === false);
        const columns = data.home.columns ?? 10;
        const packed = keepRows < packing.rows ? compactPacking : packing;
        const placed = items.map((item, index) => Object.assign({}, item, { col: packed.cells[index].col, row: packed.cells[index].row, span: Math.min(columns, item.span ?? 1) }));
        const rows = Math.max(Math.max(1, packed.rows), keepRows ?? 0);
        setHomeItems(placed.concat(hidden));
        if (data.home.rows !== rows)
            set("home.rows", rows);
    }

    function placeItems() {
        let items = homeItems;
        if (items.some(item => item.id === "links")) {
            const columns = data.home.columns ?? 10;
            const packed = GridUtils.packCells(items, items.map((item, i) => i), columns, null);
            const expanded = [];
            items.forEach((item, i) => {
                const cell = packed.cells[i];
                const placed = Object.assign({}, item, { col: cell.col, row: cell.row });
                if (item.id !== "links")
                    expanded.push(placed);
                else
                    ["wifi", "bluetooth", "notifications"].forEach((id, offset) => expanded.push(Object.assign({}, placed, { id: id, row: cell.row + offset, rowSpan: 1 })));
            });
            items = expanded;
            if (packed.rows > data.home.rows)
                set("home.rows", packed.rows);
            setHomeItems(items);
        }
        const columns = data.home.columns;
        const taken = [];
        let rows = data.home.rows;
        let changed = false;
        const reserved = items.map(item => {
            const w = Math.min(columns, item.span ?? 1), h = item.rowSpan ?? 1;
            if (item.enabled === false || !GridUtils.positioned(item) || item.col < 0 || item.row < 0 || item.col + w > columns || item.row + h > rows || GridUtils.overlaps(taken, item.col, item.row, w, h))
                return null;
            const cell = { x: item.col, y: item.row, w: w, h: h };
            taken.push(cell);
            return cell;
        });
        const placed = items.map((item, index) => {
            if (item.enabled === false)
                return item;
            const w = Math.min(columns, item.span ?? 1), h = item.rowSpan ?? 1;
            const cell = reserved[index] ?? GridUtils.firstFit(taken, columns, w, h);
            if (!reserved[index])
                taken.push(cell);
            rows = Math.max(rows, cell.y + h);
            changed = changed || item.col !== cell.x || item.row !== cell.y || w !== (item.span ?? 1);
            return Object.assign({}, item, { col: cell.x, row: cell.y, span: w });
        });
        if (changed)
            setHomeItems(placed);
        if (rows !== data.home.rows)
            set("home.rows", rows);
    }

    Component.onCompleted: Qt.callLater(placeItems)
    onUserExistsChanged: Qt.callLater(placeItems)
    onChanged: Qt.callLater(placeItems)

    signal changed

    function get(path) {
        return store.get(path);
    }

    function set(path, value) {
        store.set(path, value);
    }

    function reset(path) {
        store.reset(path);
    }

    function migrate(tree) {
        const rest = tree.rest;
        if (rest !== undefined)
            for (const zone of ["left", "center", "right"])
                if (Array.isArray(rest[zone]))
                    rest[zone] = { items: rest[zone] };
        const home = tree.home;
        if (home !== undefined && Array.isArray(home.columns)) {
            home.items = home.columns.reduce((items, column, col) => items.concat(column.items.map(item => Object.assign({ col: col, span: 1 }, item))), []);
            home.grid = Object.assign({ columns: home.columns.length }, home.grid);
            delete home.columns;
        }
        return tree;
    }

    ConfigStore {
        id: store
        defaultsPath: Quickshell.shellDir + "/defaults/island.json"
        userPath: root.userPath
        migrate: root.migrate
        onChanged: root.changed()
    }
}
