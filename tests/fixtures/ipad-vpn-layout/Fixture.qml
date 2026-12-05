import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import qs.services

FloatingWindow {
    id: root

    title: "ipad-vpn-layout-contract"
    visible: true
    implicitWidth: 1920
    implicitHeight: 1080
    color: Theme.body

    QtObject {
        id: layoutFixture

        property string preset: "halves"
        property var presets: Tiling.presets

        function choose(id) {
            preset = id;
        }
    }

    Row {
        x: 10
        y: 340
        spacing: 10

        Loader {
            id: vpnSquare

            width: 124
            height: 100
            sourceComponent: ModuleService.widget("chapman/vpnbon")

            onLoaded: item.tileSize = "2x2"
        }

        Loader {
            id: vpnCube

            width: 190
            height: 154
            sourceComponent: ModuleService.widget("chapman/vpnbon")

            onLoaded: item.tileSize = "3x3"
        }

        Loader {
            id: layoutSquare

            width: 124
            height: 100
            sourceComponent: ModuleService.widget("chapman/layout")

            onLoaded: {
                item.fixture = layoutFixture;
                item.tileSize = "2x2";
            }
        }

        Loader {
            id: layoutCube

            width: 190
            height: 154
            sourceComponent: ModuleService.widget("chapman/layout")

            onLoaded: {
                item.fixture = layoutFixture;
                item.tileSize = "3x3";
            }
        }
    }

    function tiles() {
        return { vpn2: vpnSquare.item, vpn3: vpnCube.item, layout2: layoutSquare.item, layout3: layoutCube.item };
    }

    function findLabel(item, label) {
        if (!item)
            return null;
        if (item.text === label && item.visible)
            return item;
        for (const child of item.children) {
            const found = findLabel(child, label);
            if (found)
                return found;
        }
        return null;
    }

    function findName(item, name) {
        if (!item)
            return null;
        if (item.objectName === name && item.visible)
            return item;
        for (const child of item.children) {
            const found = findName(child, name);
            if (found)
                return found;
        }
        return null;
    }

    IpcHandler {
        target: "ipadVpnLayout"

        function state(): string {
            return JSON.stringify({
                mounted: vpnSquare.item !== null && vpnCube.item !== null && layoutSquare.item !== null && layoutCube.item !== null,
                sandbox: Compositor.name === "sway",
                vpn: vpnSquare.item ? vpnSquare.item.state : "",
                vpnRows: vpnSquare.item ? vpnSquare.item.rows : ({}),
                vpnVariants: vpnSquare.item ? vpnSquare.item.variants : ({}),
                vpnRx: vpnSquare.item ? Math.round(vpnSquare.item.rxRate) : 0,
                layoutPreset: layoutFixture.preset,
                accent: String(Theme.accent),
                sizes: ["chapman/ipad", "chapman/layout", "chapman/vpnbon"].map(id => WidgetCatalog.find(id)?.sizes ?? [])
            });
        }

        function point(tile: string, label: string, anchor: bool): string {
            const widget = root.tiles()[tile];
            const item = root.findLabel(widget, label);
            if (!item)
                return "missing: " + label;
            const box = item.parent;
            const pos = box.mapToItem(root.contentItem, anchor ? 2 : box.width / 2, box.height / 2);
            return Math.round(pos.x) + " " + Math.round(pos.y);
        }

        function box(tile: string): string {
            const widget = root.tiles()[tile];
            if (!widget)
                return "0 0 0 0";
            const pos = widget.mapToItem(root.contentItem, 0, 0);
            return [Math.round(pos.x), Math.round(pos.y), Math.round(widget.width), Math.round(widget.height)].join(" ");
        }

        function rect(tile: string, name: string): string {
            const item = root.findName(root.tiles()[tile], name);
            if (!item)
                return "0 0 0 0";
            const pos = item.mapToItem(root.contentItem, 0, 0);
            return [Math.round(pos.x), Math.round(pos.y), Math.round(item.width), Math.round(item.height)].join(" ");
        }

        function demo(): string {
            return JSON.stringify(["chapman/ipad", "chapman/layout", "chapman/vpnbon"].map(id => (WidgetCatalog.find(id)?.sizes ?? []).map(size => WidgetCatalog.demoState(id, size))));
        }

        function setPreset(preset: string): void {
            layoutFixture.preset = preset;
        }
    }
}
