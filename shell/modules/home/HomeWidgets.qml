import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    readonly property var map: ({
            settings: settings, smallUsage: smallUsage, smallMedia: smallMedia,
            batteryRow: batteryRow, batterySquare: batterySquare, batteryWide: batteryWide, batteryIcon: batteryIcon, batteryGrid: batteryGrid,
            usage: usage,
            battery: battery,
            media: media,
            calendar: calendar, clock: clock, calendarClock: calendarClock,
            wifi: link, bluetooth: link, notifications: link
        })
    readonly property Component delegate: tileDelegate

    signal pageRequested(string page)
    signal pickerToggled(string name)

    function component(id, span, rowSpan) {
        if (id === "battery" && span >= 3 && rowSpan >= 3)
            return batteryGrid;
        return WidgetCatalog.homeComponent(id, span, rowSpan, map);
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
                    item.width = Qt.binding(() => loader.width);
                    item.height = Qt.binding(() => loader.height);
                    if ("kind" in item)
                        item.kind = Qt.binding(() => content.tileData.id);
                    if ("tileSize" in item)
                        item.tileSize = Qt.binding(() => (content.tileData.span ?? 1) < 2 ? "1x1" : (content.tileData.rowSpan ?? 1) < 2 ? "2x1" : "2x2");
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
        BatteryCard { slotCount: 1; columnCount: 1 }
    }

    Component {
        id: batteryWide
        BatteryCard { slotCount: 1; columnCount: 1; wide: true }
    }

    Component {
        id: batterySquare
        BatteryCard { slotCount: 4; columnCount: 2; padded: true }
    }

    Component {
        id: batteryRow
        BatteryCard { slotCount: 5; columnCount: 5; padded: true }
    }

    Component {
        id: batteryGrid
        BatteryCard { slotCount: 6; columnCount: 3; padded: true }
    }

    Component {
        id: media

        MediaCard {}
    }

    Component {
        id: calendar
        Item {
            SystemClock { id: today; precision: SystemClock.Minutes }
            Column {
                anchors.centerIn: parent
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: today.date.toLocaleDateString(Qt.locale(), "dddd"); color: Theme.accent; font.pixelSize: Tokens.fontCaption }
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: today.date.getDate(); font.pixelSize: 36; font.weight: Font.DemiBold }
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: today.date.toLocaleDateString(Qt.locale(), "MMMM"); color: Theme.textDim; font.pixelSize: Tokens.fontCaption }
            }
        }
    }

    Component {
        id: calendarClock
        HomeClock { calendar: true }
    }

    Component {
        id: clock

        HomeClock {}
    }

    Component {
        id: link
        HomeLinkTile { onClicked: root.pageRequested(kind) }
    }

    Component {
        id: smallMedia
        MediaTile {}
    }

    Component {
        id: smallUsage
        HomeTile {
            glyph: "󰄧"
            caption: "Usage"
            glyphColor: Theme.accent
            captionColor: Theme.text
            onClicked: root.pageRequested("usage")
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
