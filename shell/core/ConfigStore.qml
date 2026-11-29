import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    required property string defaultsPath
    required property string userPath
    property var migrate
    property string savedText

    readonly property var defaults: prepare(parse(defaultsFile.text()))
    property var userLayer: prepare(parse(userFile.text()))
    property bool userExists: false
    readonly property var data: merge(defaults, userLayer)

    readonly property list<QtObject> resources: [
        FileView {
            id: defaultsFile
            path: root.defaultsPath
            blockLoading: true
            watchChanges: true
            onFileChanged: reload()
        },
        FileView {
            id: userFile
            path: root.userPath
            blockLoading: true
            watchChanges: true
            printErrors: false
            onFileChanged: reload()
            onLoaded: {
                root.userExists = true;
                if (saveTimer.running || userFile.text() === root.savedText)
                    return;
                root.userLayer = root.prepare(root.parse(userFile.text()));
            }
            onLoadFailed: root.userExists = false
        },
        Timer {
            interval: 500
            running: !root.userExists
            repeat: true
            onTriggered: userFile.reload()
        },
        Timer {
            id: saveTimer
            interval: 300
            onTriggered: {
                if (writer.running) {
                    restart();
                    return;
                }
                root.savedText = JSON.stringify(root.userLayer, null, 2);
                writer.command = ["sh", "-c", 'mkdir -p "$(dirname "$2")" && printf %s "$1" > "$2.tmp" && mv "$2.tmp" "$2"', "sh", root.savedText, root.userPath];
                writer.running = true;
            }
        },
        Process {
            id: writer
            onExited: userFile.reload()
        }
    ]

    signal changed

    function prepare(tree) {
        return migrate ? migrate(tree) : tree;
    }

    function parse(text) {
        try {
            return JSON.parse(text);
        } catch (error) {
            return ({});
        }
    }

    function merge(base, layer) {
        if (layer === undefined)
            return base;
        if (base === null || typeof base !== "object" || Array.isArray(base) || layer === null || typeof layer !== "object" || Array.isArray(layer))
            return layer;
        const result = Object.assign({}, base);
        for (const key of Object.keys(layer))
            result[key] = merge(base[key], layer[key]);
        return result;
    }

    function lookup(tree, path) {
        return path === "" ? tree : path.split(".").reduce((node, key) => node?.[key], tree);
    }

    function get(path) {
        return lookup(data, path);
    }

    function isOverride(path) {
        const value = lookup(userLayer, path);
        return value !== undefined && JSON.stringify(value) !== JSON.stringify(lookup(defaults, path));
    }

    function copy(tree) {
        return JSON.parse(JSON.stringify(tree));
    }

    function assign(tree, path, value) {
        const keys = path.split(".");
        const last = keys.pop();
        const parent = keys.reduce((node, key) => {
            node[key] = node[key] ?? {};
            return node[key];
        }, tree);
        parent[last] = value;
    }

    function drop(tree, path) {
        const keys = path.split(".");
        const last = keys.pop();
        const parent = keys.reduce((node, key) => node?.[key], tree);
        if (parent !== undefined && typeof parent === "object")
            delete parent[last];
    }

    function set(path, value) {
        const next = copy(userLayer);
        assign(next, path, value);
        apply(next);
    }

    function reset(path) {
        const next = copy(userLayer);
        if (path === "")
            for (const key of Object.keys(next))
                delete next[key];
        else
            drop(next, path);
        apply(next);
    }

    function apply(next) {
        userLayer = next;
        saveTimer.restart();
    }

    onDataChanged: changed()
}
