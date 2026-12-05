pragma Singleton
import QtQuick
import Quickshell
import "../modules/home/demo.js" as HomeDemo
import "../modules/home" as Home
import "../modules/notch/demo.js" as NotchDemo

Singleton {
    id: root

    readonly property var demoProviders: ({
            clock: HomeDemo.clock,
            calendarClock: HomeDemo.calendarClock,
            calendar: HomeDemo.calendar,
            battery: HomeDemo.battery,
            status: NotchDemo.status,
            wifi: HomeDemo.wifi,
            bluetooth: HomeDemo.bluetooth,
            media: HomeDemo.media,
            notifications: HomeDemo.notifications,
            usage: HomeDemo.usage,
            workspaces: NotchDemo.workspaces,
            equalizer: NotchDemo.equalizer,
            layout: NotchDemo.layout,
            settings: HomeDemo.settings
        })
    readonly property Home.HomeDemo demoViews: Home.HomeDemo {}

    readonly property var categories: ["Clock", "Battery", "Network", "Media", "System", "Island"]
    readonly property var icons: ["󰥔", "󰁹", "󰖩", "󰝚", "󰒓", "󰍜"]
    function kind(id, title, description, category, sizes, restVariant, states = []) {
        return { id, title, description, category, sizes, restVariant, states };
    }
    readonly property var buttons: ["1x1", "2x1", "2x2"]
    readonly property var largeModules: ["chapman/awake", "chapman/dnd", "chapman/lid", "chapman/tiling", "chapman/ipad", "chapman/layout", "chapman/vpnbon"]
    readonly property var kinds: [
        kind("clock", "Clock", "Current time", "Clock", ["1x1", "1x2", "2x1", "2x2", "2x1:without-date", "2x2:without-date"], ["time", "seconds", "date", "with-date", "without-date"]),
        kind("calendarClock", "Clock with date", "Time and weekday", "Clock", ["2x2"], []),
        kind("calendar", "Calendar", "Today date", "Clock", ["2x2"], []),
        kind("battery", "Device charge", "Laptop, earbuds and case battery", "Battery", ["1x1", "2x1", "4x1", "2x2", "3x3"], ["icon", "both", "percent", "ring"], ["charging", "low"]),
        kind("status", "Wi-Fi and charge", "Network and battery level in one slot", "Network", [], ["icon", "name"], ["charging", "low"]),
        kind("wifi", "Wi-Fi", "Connection and network name", "Network", buttons, ["icon"], ["connected", "disconnected"]),
        kind("bluetooth", "Bluetooth", "Connected devices", "Network", buttons, ["icon"], ["connected", "disconnected"]),
        kind("media", "Media player", "Cover art and current track", "Media", buttons.concat(["4x2"]), ["icon"], ["playing", "paused"]),
        kind("notifications", "Notifications", "Recent events", "System", buttons.concat(["3x3"]), ["icon"], ["dnd"]),
        kind("usage", "Limits", "Service usage", "Island", buttons.concat(["3x3"]), []),
        kind("workspaces", "Workspaces", "Workspaces of the active output", "Island", [], ["dots", "numbers"]),
        kind("equalizer", "Equalizer", "Sound level", "Media", [], [""]),
        kind("layout", "Layout", "Keyboard language", "System", [], ["code"]),
        kind("settings", "Settings", "Open shell settings", "System", buttons.concat(["3x3"]), [])
    ].concat(ModuleService.list.filter(entry => ModuleService.widget(entry.id)).map(entry => kind(entry.id, entry.name, "Shell module", "System", entry.id === "chapman/calendar" ? buttons.concat(["2x1:week", "2x2:agenda", "3x3"]) : largeModules.includes(entry.id) ? buttons.concat(["3x3"]) : buttons, [""])))

    function homeComponent(id, span, rows, components) {
        if (!supports(id, true)) return null;
        if (id === "battery") {
            if (span >= 4) return components.batteryRow;
            if (span >= 2 && rows >= 2) return components.batterySquare;
            return span >= 2 ? components.batteryWide : components.batteryIcon;
        }
        if (id === "media" && span <= 2) return components.smallMedia;
        if (id === "usage" && span <= 2) return components.smallUsage;
        return components[id] ?? ModuleService.widget(id);
    }

    readonly property var showcaseSizes: ({ clock: "2x1", calendarClock: "2x2", battery: "4x1", wifi: "2x1", status: "2x1", media: "2x2", usage: "3x3", notifications: "1x1", settings: "1x1", workspaces: "1x1", equalizer: "1x1", layout: "1x1" })

    function showcase(home) {
        const result = [];
        for (const name of categories) {
            const kind = kinds.find(entry => entry.category === name && supports(entry.id, home));
            if (!kind)
                continue;
            if (home) {
                const wanted = showcaseSizes[kind.id] ?? kind.sizes[0];
                const size = kind.sizes.includes(wanted) ? wanted : kind.sizes[0];
                const dims = size.split("x").map(Number);
                result.push({ kind: kind, size: size, span: dims[0], rowSpan: dims[1], variant: "", rest: false });
            } else {
                result.push({ kind: kind, size: kind.restVariant[0], span: 1, rowSpan: 1, variant: kind.restVariant[0], rest: true });
            }
        }
        return result;
    }

    function find(id) { return kinds.find(entry => entry.id === id); }

    function demoState(id, variant, rest) {
        const provider = root.demoProviders[id];
        const module = provider === undefined ? ModuleService.demo(id) : null;
        const restClock = id === "clock" && rest ? NotchDemo.clock(variant) : null;
        const state = restClock ?? (provider !== undefined ? provider(variant) : module?.demoState(variant) ?? null);
        const component = provider !== undefined ? demoViews.demoComponent(id, variant, rest) : module?.demoComponent?.(variant);
        if (component)
            return { component, fixture: state };
        if (state !== null)
            return state;
        const kind = find(id);
        return { value: kind ? kind.title : id, label: kind ? kind.category : "", tone: "dim" };
    }

    function supports(id, home) {
        const entry = find(id);
        return entry && (home ? entry.sizes : entry.restVariant).length > 0;
    }
}
