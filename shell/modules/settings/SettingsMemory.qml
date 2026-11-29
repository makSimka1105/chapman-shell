import QtQuick
import Quickshell.Io

QtObject {
    id: root

    required property string path
    property string pendingSection
    property string pendingPage

    signal loaded(var state)

    function save(section, page) {
        pendingSection = section;
        pendingPage = page;
        debounce.restart();
    }

    readonly property list<QtObject> resources: [
        FileView {
            id: uiFile
            path: root.path
            blockLoading: true
            printErrors: false
            onLoaded: {
                let state = ({});
                try {
                    state = JSON.parse(uiFile.text());
                } catch (error) {
                    state = ({});
                }
                root.loaded(state);
            }
            onLoadFailed: root.loaded({})
        },
        Timer {
            id: debounce
            interval: 300
            onTriggered: {
                writer.command = ["sh", "-c", 'mkdir -p "$(dirname "$2")" && printf %s "$1" > "$2.tmp" && mv "$2.tmp" "$2"', "sh", JSON.stringify({ section: root.pendingSection, page: root.pendingPage }), root.path];
                writer.running = true;
            }
        },
        Process {
            id: writer
        }
    ]
}
