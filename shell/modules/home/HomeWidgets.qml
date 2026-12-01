import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    readonly property var map: ({
            usage: usage,
            battery: battery,
            media: media,
            clock: clock,
            links: links
        })
    readonly property var variants: ({
            battery: {
                "1x1": batteryIcon,
                "2x2": batterySquare,
                "4x2": batteryRow
            }
        })
    readonly property Component delegate: tileDelegate

    signal pageRequested(string page)
    signal pickerToggled(string name)

    function variant(id, span, rowSpan) {
        const sizes = variants[id];
        if (sizes === undefined)
            return null;
        const exact = sizes[span + "x" + rowSpan];
        if (exact !== undefined)
            return exact;
        let best = null;
        let nearest = Infinity;
        for (const key in sizes) {
            const parts = key.split("x");
            const distance = Math.abs(Number(parts[0]) - span) + Math.abs(Number(parts[1]) - rowSpan);
            if (distance < nearest) {
                nearest = distance;
                best = sizes[key];
            }
        }
        return best;
    }

    function component(id, span, rowSpan) {
        const sized = variant(id, span, rowSpan);
        if (sized !== null)
            return sized;
        return map[id] ?? (id === "settings" ? settings : ModuleService.widget(id));
    }

    function available(id) {
        if (id === "media")
            return Media.active;
        return component(id) !== undefined && component(id) !== null;
    }

    Component {
        id: tileDelegate

        Item {
            id: content

            property var tileData: ({ id: "", span: 1, rowSpan: 1 })

            Loader {
                id: loader

                anchors.fill: parent
                sourceComponent: root.component(content.tileData.id, content.tileData.span ?? 1, content.tileData.rowSpan ?? 1)
                onLoaded: {
                    if (loader.item.moduleId !== undefined)
                        loader.item.moduleId = content.tileData.id;
                    if (loader.item.moduleData !== undefined)
                        loader.item.moduleData = Qt.binding(() => ModuleService.data(content.tileData.id));
                }
            }

            Connections {
                target: loader.item
                ignoreUnknownSignals: true
                function onPickerToggled(name) {
                    root.pickerToggled(name);
                }
                function onPageRequested(page) {
                    root.pageRequested(page);
                }
            }
        }
    }

    Component {
        id: usage

        HomeUsage {
            onClicked: root.pageRequested("usage")
        }
    }

    Component {
        id: battery

        BatteryCard {}
    }

    Component {
        id: batteryIcon

        BatteryCard {
            slotCount: 1
            columnCount: 1
            ringSize: 34
        }
    }

    Component {
        id: batterySquare

        BatteryCard {
            columnCount: 2
            ringSize: 40
        }
    }

    Component {
        id: batteryRow

        BatteryCard {}
    }

    Component {
        id: media

        MediaCard {}
    }

    Component {
        id: clock

        HomeClock {}
    }

    Component {
        id: links

        HomeLinks {
            onPageRequested: page => root.pageRequested(page)
        }
    }

    Component {
        id: settings

        HomeTile {
            glyph: "󰒓"
            caption: "Settings"
            glyphColor: Theme.textDim
            captionColor: Theme.textDim
            onClicked: Spawn.run(["qs", "-p", Quickshell.shellDir, "ipc", "call", "settings", "toggle"])
        }
    }
}
