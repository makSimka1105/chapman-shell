pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Qt.labs.folderlistmodel

Singleton {
    id: root

    readonly property int pluginApi: 1
    readonly property string shellVersion: "0.1.0"
    readonly property string bundledDir: Quickshell.shellDir + "/../modules"
    readonly property string userDir: Quickshell.env("HOME") + "/.local/share/chapman-shell/modules"
    readonly property string catalogDir: Quickshell.shellDir + "/../catalog"

    property var entries: ({})
    property var errors: ({})
    property var dirs: ({})
    readonly property var catalog: ModuleCatalog.entries
    property bool userDirExists: false
    readonly property var list: Object.values(entries).sort((a, b) => a.id.localeCompare(b.id))
    readonly property var widgetComponents: {
        const map = {};
        for (const entry of Object.values(entries))
            if (entry.widget !== null && isEnabled(entry.id))
                map[entry.id] = entry.widget;
        return map;
    }
    readonly property var demoComponents: {
        const map = {};
        for (const entry of Object.values(entries))
            if (entry.demo !== null && isEnabled(entry.id))
                map[entry.id] = entry.demo;
        return map;
    }

    function isEnabled(id) {
        return Settings.get("modules." + id + ".enabled") ?? true;
    }

    function setEnabled(id, value) {
        Settings.set("modules." + id + ".enabled", value);
    }

    function data(id) {
        return Settings.get("modules." + id + ".data") ?? {};
    }

    function setData(id, key, value) {
        Settings.set("modules." + id + ".data." + key, value);
    }

    function widget(id) {
        return widgetComponents[id];
    }

    function demo(id) {
        return demoComponents[id];
    }

    function isInstalled(id) {
        return dirs[id] !== undefined;
    }

    function install(id) {
        ModuleCatalog.install(id);
    }

    function uninstall(id) {
        ModuleCatalog.uninstall(id);
    }

    function rescan() {
        const dirs = [];
        collect(bundledWatcher, dirs);
        collect(userWatcher, dirs);
        for (const entry of Object.values(entries))
            destroyEntry(entry);
        entries = {};
        errors = {};
        root.dirs = {};
        for (const dir of dirs)
            manifestReader.createObject(root, { dir: dir, path: dir + "/plugin.json" });
    }

    function collect(model, dirs) {
        for (let index = 0; index < model.count; index++) {
            let path = model.get(index, "filePath");
            if (path.startsWith("file://"))
                path = path.substring(7);
            dirs.push(path);
        }
    }

    function acceptManifest(dir, text) {
        let manifest;
        try {
            manifest = JSON.parse(text);
        } catch (error) {
            fail(dir, "plugin.json: " + error.message);
            return;
        }
        const id = manifest.id;
        const named = typeof id === "string" && id !== "";
        if (named)
            dirs = Object.assign({}, dirs, { [id]: dir });
        if (!named || typeof manifest.name !== "string" || typeof manifest.version !== "string" || manifest.plugin_api !== pluginApi || manifest.surfaces === null || typeof manifest.surfaces !== "object") {
            fail(named ? id : dir, "invalid manifest or unsupported plugin_api");
            return;
        }
        if (!shellFits(manifest.requires_shell)) {
            fail(id, "requires_shell " + manifest.requires_shell + ", shell " + shellVersion);
            return;
        }
        const widget = loadSurface(id, dir, manifest.surfaces.widget);
        if (widget === undefined)
            return;
        const demoSurface = loadSurface(id, dir, manifest.surfaces.demo);
        const demo = demoSurface === undefined ? null : demoSurface;
        const settingsSurface = manifest.surfaces.settings;
        const settings = loadSurface(id, dir, settingsSurface ? settingsSurface.component : undefined);
        if (settings === undefined) {
            if (widget !== null)
                widget.destroy();
            if (demo !== null)
                demo.destroy();
            return;
        }
        const daemon = loadSurface(id, dir, manifest.surfaces.daemon);
        if (daemon === undefined) {
            if (widget !== null)
                widget.destroy();
            if (demo !== null)
                demo.destroy();
            if (settings !== null)
                settings.destroy();
            return;
        }
        register(manifest, dir, widget, demo, settings, settingsSurface, daemon);
        if (demoSurface === undefined)
            fail(id, "demo surface could not be loaded, widget kept");
    }

    function register(manifest, dir, widget, demo, settings, settingsSurface, daemon) {
        const previous = entries[manifest.id];
        if (previous !== undefined)
            destroyEntry(previous);
        const next = Object.assign({}, entries);
        next[manifest.id] = {
            id: manifest.id,
            name: manifest.name,
            version: manifest.version,
            dir: dir,
            schema: (settingsSurface && settingsSurface.schema) || [],
            widget: widget,
            demo: demo === null ? null : demo.createObject(root),
            settings: settings,
            daemon: daemon,
            instance: null
        };
        entries = next;
        syncDaemons();
        if (errors[manifest.id] !== undefined) {
            const rest = Object.assign({}, errors);
            delete rest[manifest.id];
            errors = rest;
        }
        if (demo !== null && next[manifest.id].demo === null)
            fail(manifest.id, "demo surface could not be created");
    }

    function syncDaemons() {
        for (const entry of Object.values(entries)) {
            const wanted = entry.daemon !== null && isEnabled(entry.id);
            if (wanted === (entry.instance !== null))
                continue;
            if (!wanted) {
                entry.instance.destroy();
                entry.instance = null;
                continue;
            }
            entry.instance = entry.daemon.createObject(root);
            if (entry.instance === null)
                fail(entry.id, "daemon surface could not be created");
        }
    }

    function loadSurface(id, dir, path) {
        if (typeof path !== "string")
            return null;
        const url = "file://" + dir + "/" + path.replace(/^\.\//, "");
        const component = Qt.createComponent(url, Component.PreferSynchronous, root);
        if (component.status === Component.Error) {
            fail(id, component.errorString());
            component.destroy();
            return undefined;
        }
        return component;
    }

    function destroyEntry(entry) {
        if (entry.widget !== null)
            entry.widget.destroy();
        if (entry.demo !== null)
            entry.demo.destroy();
        if (entry.settings !== null)
            entry.settings.destroy();
        if (entry.instance !== null)
            entry.instance.destroy();
        if (entry.daemon !== null)
            entry.daemon.destroy();
    }

    function shellFits(range) {
        if (typeof range !== "string" || range === "")
            return true;
        const min = range.startsWith(">=") ? range.slice(2) : range;
        const have = shellVersion.split(".").map(Number);
        const want = min.split(".").map(Number);
        for (let index = 0; index < 3; index++) {
            const own = have[index] || 0;
            const need = want[index] || 0;
            if (own !== need)
                return own > need;
        }
        return true;
    }

    function fail(id, message) {
        errors = Object.assign({}, errors, { [id]: message });
        console.warn("module " + id + ": " + message);
    }

    Component.onCompleted: {
        bundledWatcher.folder = "file://" + bundledDir;
        userDirCheck.running = true;
    }

    Connections {
        target: Settings

        function onChanged() {
            root.syncDaemons();
        }
    }

    Timer {
        interval: 2000
        repeat: true
        running: true
        onTriggered: userDirCheck.running = true
    }

    Process {
        id: userDirCheck
        command: ["test", "-d", root.userDir]
        onExited: code => {
            const exists = code === 0;
            if (exists === root.userDirExists)
                return;
            root.userDirExists = exists;
            userWatcher.folder = exists ? "file://" + root.userDir : "";
        }
    }

    FolderListModel {
        id: bundledWatcher
        showDirs: true
        showFiles: false
        showDotAndDotDot: false
        onCountChanged: rescanTimer.restart()
        onStatusChanged: if (status === FolderListModel.Ready) rescanTimer.restart()
    }

    FolderListModel {
        id: userWatcher
        showDirs: true
        showFiles: false
        showDotAndDotDot: false
        onCountChanged: rescanTimer.restart()
        onStatusChanged: if (status === FolderListModel.Ready) rescanTimer.restart()
    }

    Timer {
        id: rescanTimer
        interval: 100
        onTriggered: root.rescan()
    }

    Component {
        id: manifestReader

        FileView {
            id: reader

            property string dir: ""
            printErrors: false
            blockLoading: true
            onLoaded: {
                root.acceptManifest(reader.dir, reader.text());
                reader.destroy();
            }
            onLoadFailed: reader.destroy()
        }
    }
}
