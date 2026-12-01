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
        if (home !== undefined && Array.isArray(home.tiles))
            home.tiles = home.tiles.map(tile => typeof tile === "string" ? { id: tile, span: 1, rowSpan: 1 } : tile);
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
