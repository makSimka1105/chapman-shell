import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.widgets
import qs.modules.home.system

Item {
    id: root

    readonly property var sized: ({
            clock: { "1x1": clockIcon, "1x2": clockIcon, "2x1": clock, "2x2": calendarClock },
            calendarClock: { "2x2": calendarClock },
            calendar: { "2x2": calendar },
            battery: { "1x1": batteryIcon, "2x1": batteryWide, "4x1": batteryRow, "2x2": batterySquare },
            media: { "1x1": mediaIcon, "2x1": mediaWide, "2x2": mediaSquare, "4x2": media },
            usage: { "1x1": limitsTile, "2x1": limitsTile, "2x2": limitsTile, "3x3": usage },
            wifi: { "1x1": linkCompact, "2x1": linkWide, "2x2": linkLarge },
            bluetooth: { "1x1": linkCompact, "2x1": linkWide, "2x2": linkLarge },
            notifications: { "1x1": notificationsTile, "2x1": notificationsTile, "2x2": notificationsTile },
            settings: { "1x1": settings, "2x1": settingsWide, "2x2": settingsLinksTile },
            "chapman/dnd": { "1x1": dndTile, "2x1": dndTile, "2x2": dndTile },
            "chapman/awake": { "1x1": awakeTile, "2x1": awakeTile, "2x2": awakeTile },
            "chapman/lid": { "1x1": lidTile, "2x1": lidTile, "2x2": lidTile },
            "chapman/tiling": { "1x1": tilingTile, "2x1": tilingTile, "2x2": tilingTile },
            "chapman/layout": { "1x1": layoutTile, "2x1": layoutTile, "2x2": layoutTile },
            "chapman/power": { "1x1": powerTile, "2x1": powerTile, "2x2": powerTile },
            "chapman/ipad": { "1x1": ipadTile, "2x1": ipadTile, "2x2": ipadTile }
        })
    readonly property Component delegate: tileDelegate

    signal pageRequested(string page)
    signal pickerToggled(string name)

    function component(id, span, rowSpan) {
        const sizes = sized[id];
        if (sizes === undefined)
            return ModuleService.widget(id);
        return sizes[span + "x" + rowSpan] ?? null;
    }

    function available(id) {
        if (id === "media")
            return Media.active;
        return sized[id] !== undefined || ModuleService.widget(id) !== undefined;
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
        BatteryCard { slotCount: 4; columnCount: 4; padded: true }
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

    Component { id: clockIcon; HomeClock { tileSize: "1x1" } }
    Component { id: mediaIcon; MediaTile { tileSize: "1x1" } }
    Component { id: mediaWide; MediaTile { tileSize: "2x1" } }
    Component { id: mediaSquare; MediaTile { tileSize: "2x2" } }
    Component { id: linkCompact; HomeLinkTile { tileSize: "1x1" } }
    Component { id: linkWide; HomeLinkTile { tileSize: "2x1" } }
    Component { id: linkLarge; HomeLinkTile { tileSize: "2x2" } }
    Component { id: settingsWide; HomeTile { glyph: ""; caption: "Settings"; glyphColor: Theme.textDim; captionColor: Theme.textDim; tileSize: "2x1"; onClicked: Spawn.run(["qs", "-p", Quickshell.shellDir, "ipc", "call", "settings", "toggle"]) } }
    Component { id: dndTile; DndTile {} }
    Component { id: notificationsTile; NotificationsTile {} }
    Component { id: awakeTile; AwakeTile {} }
    Component { id: lidTile; LidTile {} }
    Component { id: tilingTile; TilingTile {} }
    Component { id: layoutTile; LayoutTile {} }
    Component { id: powerTile; PowerTile {} }
    Component { id: ipadTile; IpadTile {} }
    Component { id: limitsTile; LimitsTile {} }
    Component { id: settingsLinksTile; SettingsLinksTile {} }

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
