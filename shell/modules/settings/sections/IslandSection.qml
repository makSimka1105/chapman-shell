import QtQuick
import Quickshell
import qs.services
import qs.core
import "../../../widgets/grid/GridLayout.js" as GridUtils

Section {
    id: root

    key: "island"
    title: "Island"
    glyph: "󰍜"
    subtitle: "Notch: editors for the expanded grid and the rest bar"
    groups: [
        {
            title: "Editor",
            rows: [
                {
                    type: "toggle",
                    title: "Edit the notch grid",
                    subtitle: "Remove badges, dragging and resizing right on the notch; leave with Esc or a click outside",
                    searchText: "island notch editor edit mode grid drag",
                    read: () => IslandConfig.homeEditing,
                    write: value => IslandConfig.homeEditing = value
                },
                { type: "actions", title: "Widget catalog", actions: [{ label: "Open", run: () => Spawn.run(["qs", "-p", Quickshell.shellDir, "ipc", "call", "catalog", "open", "home"]) }] },
                root.dimension("Columns", "columns", GridUtils.maxColumns),
                root.dimension("Rows", "rows", GridUtils.maxRows)
            ]
        },
        {
            title: "Preview",
            rows: [
                {
                    type: "module",
                    title: "Notch grid as expanded",
                    source: "sections/IslandGridPreview.qml"
                }
            ]
        },
        {
            title: "Rest",
            rows: [
                {
                    type: "toggle",
                    title: "Edit the rest bar",
                    subtitle: "Drag along the bar, resize from the right, remove with the badge; leave with Esc or a click outside",
                    searchText: "island notch rest editor",
                    read: () => IslandConfig.restEditing,
                    write: value => IslandConfig.restEditing = value
                },
                root.justifyRow("left", "Left"),
                root.justifyRow("center", "Center"),
                root.justifyRow("right", "Right")
            ]
        },
        {
            title: "Rest: zone contents",
            rows: [{ type: "module", title: "Drag a widget into a zone", source: "sections/RestZoneEditor.qml" }]
        },
        {
            title: "Notch grid",
            rows: [
                {
                    type: "slider",
                    title: "Cell width",
                    searchText: "island grid cell width",
                    min: 40,
                    max: 96,
                    step: 2,
                    format: value => value + " px",
                    read: () => IslandConfig.get("home.cell.width") ?? 58,
                    write: value => IslandConfig.set("home.cell.width", value)
                },
                {
                    type: "slider",
                    title: "Cell height",
                    searchText: "island grid cell height",
                    min: 32,
                    max: 80,
                    step: 2,
                    format: value => value + " px",
                    read: () => IslandConfig.get("home.cell.height") ?? 46,
                    write: value => IslandConfig.set("home.cell.height", value)
                },
                {
                    type: "slider",
                    title: "Gap",
                    searchText: "island grid gap",
                    min: 0,
                    max: 24,
                    step: 1,
                    format: value => value + " px",
                    read: () => IslandConfig.get("home.gap") ?? 8,
                    write: value => IslandConfig.set("home.gap", value)
                }
            ]
        },
        {
            title: "Tiles",
            rows: root.tileRows
        }
    ]

    readonly property var widgetNames: ({ media: "Media", clock: "Clock", battery: "Battery", wifi: "Wi-Fi", bluetooth: "Bluetooth", notifications: "Notifications", usage: "Usage", settings: "Settings" })
    readonly property var zoneNames: ({ left: "Left", center: "Center", right: "Right" })
    readonly property var restNames: ({ workspaces: "Workspaces", equalizer: "Equalizer", clock: "Clock", layout: "Layout", bluetooth: "Bluetooth", battery: "Battery", wifi: "Wi-Fi", status: "Wi-Fi and charge", notifications: "Notifications", media: "Media" })
    readonly property var restRows: ["left", "center", "right"].reduce((rows, zone) => rows.concat(root.zoneRows(zone)), [])
    readonly property var tileRows: IslandConfig.homeItems.map((tile, index) => ({
                type: "actions",
                title: root.tileName(tile.id),
                subtitle: "Size " + (tile.span ?? 1) + "x" + (tile.rowSpan ?? 1) + " cells",
                searchText: (root.tileName(tile.id) + " " + tile.id + " tile widget remove island").toLowerCase(),
                actions: [{ glyph: "󰆴", label: "Remove", run: () => root.removeTile(index) }]
            }))

    function dimension(title, key, max) {
        return { type: "slider", title: title, min: 1, max: max, step: 1, format: String,
            read: () => IslandConfig.get("home." + key), write: value => IslandConfig.set("home." + key, value) };
    }

    function justifyRow(zone, label) {
        return {
            type: "choice",
            title: "Justify: " + label,
            subtitle: "How widgets spread along the zone width",
            searchText: ("island rest justify " + zone).toLowerCase(),
            options: () => [
                { id: "start", label: "Start" },
                { id: "center", label: "Center" },
                { id: "end", label: "End" },
                { id: "between", label: "Spread" }
            ],
            read: () => IslandConfig.get("rest." + zone + ".justify") ?? "start",
            write: value => IslandConfig.set("rest." + zone + ".justify", value)
        };
    }

    function zoneRows(zone) {
        const items = IslandConfig.get("rest." + zone + ".items") ?? [];
        return items.map((item, index) => ({
                    type: "actions",
                    title: root.zoneNames[zone] + ": " + root.restName(item.id),
                    subtitle: (item.variant ?? "") !== "" ? "Variant " + item.variant : "",
                    searchText: (root.zoneNames[zone] + " " + item.id + " rest remove").toLowerCase(),
                    actions: [{ glyph: "󰆴", label: "Remove", run: () => root.removeRest(zone, index) }]
                }));
    }

    function restName(id) {
        if (root.restNames[id] !== undefined)
            return root.restNames[id];
        const entry = ModuleService.list.find(candidate => candidate.id === id);
        return entry ? entry.name : id;
    }

    function removeRest(zone, index) {
        const items = IslandConfig.get("rest." + zone + ".items") ?? [];
        IslandConfig.set("rest." + zone + ".items", items.filter((item, i) => i !== index));
    }

    function tileName(id) {
        if (root.widgetNames[id] !== undefined)
            return root.widgetNames[id];
        const entry = ModuleService.list.find(candidate => candidate.id === id);
        return entry ? entry.name : id;
    }

    function removeTile(index) {
        IslandConfig.setHomeItems(IslandConfig.homeItems.filter((tile, i) => i !== index));
    }
}
