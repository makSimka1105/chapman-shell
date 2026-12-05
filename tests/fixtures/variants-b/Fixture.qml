import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import qs.services
import "awake" as Awake
import "dnd" as Dnd
import "lid" as Lid
import "tiling" as Layout

FloatingWindow {
    id: root

    title: "variants-b-contract"
    visible: true
    implicitWidth: 840
    implicitHeight: 420
    color: Theme.body
    property int scenario: 0

    function findLabel(item, label) {
        if (item.text === label && item.visible)
            return item;
        for (const child of item.children) {
            const found = findLabel(child, label);
            if (found)
                return found;
        }
        return null;
    }

    Awake.Demo { id: awakeDemo }
    Dnd.Demo { id: dndDemo }
    Lid.Demo { id: lidDemo }
    Layout.Demo { id: tilingDemo }

    Loader {
        id: liveWidgets
        x: 10
        y: 10
        sourceComponent: Row {
            readonly property var tiles: ({ awake: awakeLive, dnd: dndLive, lid: lidLive, tiling: tilingLive })
            spacing: 10
            Awake.Widget { id: awakeLive; width: 124; height: 100; tileSize: "2x2" }
            Dnd.Widget { id: dndLive; width: 124; height: 100; tileSize: "2x2" }
            Lid.Widget { id: lidLive; width: 124; height: 100; tileSize: "2x2" }
            Layout.Widget { id: tilingLive; width: 124; height: 100; tileSize: "2x2" }
        }
    }

    Row {
        x: 10
        y: 130
        spacing: 10
        Awake.Widget { width: 190; height: 154; tileSize: "3x3"; fixture: awakeDemo.demoState(["running", "off", "expired"][root.scenario]) }
        Dnd.Widget { width: 190; height: 154; tileSize: "3x3"; fixture: dndDemo.demoState(["timed", "off", "indefinite"][root.scenario]) }
        Lid.Widget { width: 190; height: 154; tileSize: "3x3"; fixture: lidDemo.demoState(["suspend", "lock", "ignore"][root.scenario]) }
        Layout.Widget { width: 190; height: 154; tileSize: "3x3"; fixture: tilingDemo.demoState(["grid", "tabs", "float"][root.scenario]) }
    }

    IpcHandler {
        target: "variantsB"

        function state(): string {
            return JSON.stringify({
                awake: KeepAwake.active, awakeExpiry: KeepAwake.expiry, awakeMode: KeepAwake.mode, awakeLeft: KeepAwake.remaining,
                dnd: Notifications.dnd, dndExpiry: Notifications.expiry, dndMode: Notifications.mode, dndLeft: Notifications.remaining,
                lid: LidOpen.policy, override: LidOpen.active, inhibit: LidOpen.inhibitor, tiling: Tiling.preset,
                accent: String(Theme.accent), card: String(Theme.card), body: String(Theme.body), mounted: liveWidgets.item !== null,
                sandbox: LidOpen.headless && Compositor.name === "sway",
                catalogSizes: ["awake", "dnd", "lid", "tiling"].map(name => WidgetCatalog.find("chapman/" + name)?.sizes ?? [])
            });
        }

        function point(tile: string, label: string, anchor: bool): string {
            const item = root.findLabel(liveWidgets.item.tiles[tile], label);
            if (!item)
                return "missing: " + label;
            const box = item.parent;
            const pos = box.mapToItem(root.contentItem, anchor ? 2 : box.width / 2, box.height / 2);
            return Math.round(pos.x) + " " + Math.round(pos.y);
        }

        function shorten(duration: int): void {
            if (!LidOpen.headless)
                return;
            KeepAwake.startTimer(duration, "preset");
            Notifications.startTimer(duration, "preset");
        }

        function configureLid(dock: bool, external: bool): void {
            if (LidOpen.headless)
                LidOpen.readPolicy(["suspend", "lock", "ignore", dock, external].map(data => JSON.stringify({ data })).join("\n"));
        }

        function setPreset(preset: string): void {
            if (LidOpen.headless)
                Tiling.preset = preset;
        }

        function demo(scenario: int): void {
            root.scenario = scenario;
        }

        function hide(): void {
            liveWidgets.active = false;
        }

    }
}
