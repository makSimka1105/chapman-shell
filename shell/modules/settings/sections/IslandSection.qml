import QtQuick
import Quickshell
import qs.services
import qs.core

Section {
    id: root

    key: "island"
    group: "Desktop"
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
                    subtitle: "Remove badges, dragging and resizing right on the notch; leave with Esc or a click outside" + (IslandConfig.layoutBlockReason !== "" ? " - " + IslandConfig.layoutBlockReason : ""),
                    searchText: "island notch editor edit mode grid drag",
                    read: () => IslandConfig.homeEditing,
                    write: value => IslandConfig.homeEditing = value
                },
                { type: "actions", title: "Widget catalog", actions: [{ label: "Open", run: () => Spawn.run(["qs", "-p", Quickshell.shellDir, "ipc", "call", "catalog", "open", "home"]) }] }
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
                {
                    type: "segments",
                    key: "shape",
                    title: "Shape",
                    subtitle: "Attach the cluster to the top edge or leave a gap",
                    searchText: "island notch shape",
                    options: () => [{ id: "island", label: "Island" }, { id: "notch", label: "Notch" }],
                    read: () => IslandConfig.get("shape") ?? "notch",
                    write: value => IslandConfig.set("shape", value)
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
        },
        {
            title: "Presets",
            rows: root.presetRows
        }
    ]

    property string presetStatus: ""

    readonly property var presetRows: [
        {
            type: "input",
            title: "Save the current layout",
            subtitle: "Grid and the three rest zones; themes and service state stay out",
            placeholder: "Preset name",
            searchText: "island preset save layout snapshot",
            write: value => root.savePreset(value)
        },
        ...(root.presetStatus === "" ? [] : [{
            type: "info",
            title: "Last preset action",
            searchText: "island preset status",
            read: () => root.presetStatus
        }]),
        ...root.presetListRows,
        ...(IslandConfig.canUndo ? [{
            type: "actions",
            title: "Undo the last apply",
            subtitle: "Put back the layout the last apply replaced; the slot lives until the shell restarts",
            searchText: "island preset undo",
            actions: [{ glyph: "↺", label: "Undo", run: () => root.undoPreset() }]
        }] : [])
    ]

    readonly property var presetListRows: IslandConfig.presets.map(entry => ({
                type: "actions",
                title: entry.name,
                subtitle: IslandConfig.presetConfirm === entry.name ? "Applying discards the current layout" : (entry.created ?? ""),
                searchText: ("island preset " + entry.name).toLowerCase(),
                actions: IslandConfig.presetConfirm === entry.name
                    ? [
                        { glyph: "✓", label: "Replace layout", run: () => root.applyPreset(entry.name) },
                        { label: "Cancel", run: () => IslandConfig.presetConfirm = "" }
                    ]
                    : [
                        { glyph: "▶", label: "Apply", run: () => root.applyPreset(entry.name) },
                        { glyph: "󰆴", label: "Delete", run: () => root.deletePreset(entry.name) }
                    ]
            }))

    readonly property var widgetNames: ({ media: "Media", clock: "Clock", battery: "Battery", wifi: "Wi-Fi", bluetooth: "Bluetooth", notifications: "Notifications", usage: "Usage", settings: "Settings" })
    readonly property var zoneNames: ({ left: "Left", center: "Center", right: "Right" })
    readonly property var restNames: ({ workspaces: "Workspaces", equalizer: "Equalizer", clock: "Clock", layout: "Layout", bluetooth: "Bluetooth", battery: "Battery", wifi: "Wi-Fi", status: "Wi-Fi and charge", notifications: "Notifications", media: "Media" })
    readonly property var restRows: ["left", "center", "right"].reduce((rows, zone) => rows.concat(root.zoneRows(zone)), [])
    readonly property var tileRows: IslandConfig.homeItems.map((tile, index) => ({
                type: "actions",
                title: root.tileName(tile.id),
                subtitle: "Size " + (tile.span ?? 1) + "x" + (tile.rowSpan ?? 1) + " cells",
                searchText: (root.tileName(tile.id) + " " + tile.id + " tile widget background remove island").toLowerCase(),
                actions: [
                    { label: tile.bg === false ? "Show background" : "Hide background", run: () => root.toggleTileBackground(index) },
                    { glyph: "󰆴", label: "Remove", run: () => root.removeTile(index) }
                ]
            }))


    function justifyRow(zone, label) {
        return {
            type: "segments",
            key: "justify-" + zone,
            title: label,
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

    function toggleTileBackground(index) {
        IslandConfig.setHomeItems(IslandConfig.homeItems.map((tile, i) => i === index ? Object.assign({}, tile, { bg: tile.bg === false }) : tile));
    }

    function removeTile(index) {
        IslandConfig.saveLayout(IslandConfig.layout.withItems(IslandConfig.homeItems.filter((tile, i) => i !== index)));
    }

    function savePreset(name) {
        const result = IslandConfig.savePreset(name);
        IslandConfig.presetConfirm = "";
        root.presetStatus = result.ok ? "Saved " + result.name : result.error;
    }

    function applyPreset(name) {
        const result = IslandConfig.applyPreset(name, IslandConfig.presetConfirm === name);
        IslandConfig.presetConfirm = result.ok ? "" : name;
        root.presetStatus = result.ok ? "Applied " + name : result.error + ": " + (result.plan?.changes ?? []).join(", ");
    }

    function deletePreset(name) {
        const result = IslandConfig.removePreset(name);
        IslandConfig.presetConfirm = "";
        root.presetStatus = result.ok ? "Deleted " + name : result.error;
    }

    function undoPreset() {
        const result = IslandConfig.undoPreset();
        IslandConfig.presetConfirm = "";
        root.presetStatus = result.ok ? "Restored the layout from before the last apply" : result.error;
    }
}
