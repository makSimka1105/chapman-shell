pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property string runtime: Quickshell.env("CHAPMAN_STATE") || Quickshell.env("HOME") + "/.local/state/chapman-shell"
    readonly property string userPath: runtime + "/config/settings.json"
    readonly property alias defaults: store.defaults
    readonly property alias data: store.data
    readonly property alias userExists: store.userExists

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

    function isOverride(path) {
        return store.isOverride(path);
    }

    ConfigStore {
        id: store
        defaultsPath: Quickshell.shellDir + "/defaults/settings.json"
        userPath: root.userPath
        onChanged: root.changed()
    }
}
