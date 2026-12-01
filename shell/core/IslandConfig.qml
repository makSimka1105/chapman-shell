pragma Singleton
import QtQuick
import Quickshell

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
        const masonry = items.some(entry => entry.col !== undefined) || (items.length === 0 && Array.isArray(tiles));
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
