pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var entries: []

    function install(id) {
        const entry = entries.find(candidate => candidate.id === id);
        if (entry === undefined || ModuleService.isInstalled(id) || installer.running)
            return;
        const target = ModuleService.userDir + "/" + id.replace(/\//g, "-");
        installer.command = entry.repo !== undefined
            ? ["sh", "-c", 'git clone "$1" "$2" && printf \'{"id":"$4","source":"repo","repo":"$1","commit":"%s"}\' "$(git -C "$2" rev-parse HEAD)" > "$2/.catalog.json"', "sh", entry.repo, target, id]
            : ["sh", "-c", 'mkdir -p "$(dirname "$2")" && cp -r "$1" "$2" && printf %s "$3" > "$2/.catalog.json"', "sh", ModuleService.catalogDir + "/" + entry.path, target, JSON.stringify({ id: id, source: "path", path: entry.path })];
        installer.running = true;
    }

    function uninstall(id) {
        const dir = ModuleService.dirs[id];
        if (dir === undefined || !dir.startsWith(ModuleService.userDir + "/") || remover.running)
            return;
        Settings.reset("modules." + id);
        remover.command = ["rm", "-rf", dir];
        remover.running = true;
    }

    Process {
        id: installer
    }

    Process {
        id: remover
    }

    FileView {
        id: registryFile
        path: ModuleService.catalogDir + "/registry.json"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onLoaded: {
            let parsed = [];
            try {
                parsed = JSON.parse(registryFile.text()).entries ?? [];
            } catch (error) {
                parsed = [];
            }
            root.entries = parsed;
        }
    }
}