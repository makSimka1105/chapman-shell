import QtQuick
import Quickshell.Services.UPower
import qs.core
import qs.services

Section {
    id: root

    key: "battery"
    group: "Hardware"
    title: "Battery"
    glyph: "󰁹"
    subtitle: "State and warning threshold"
    groups: [
        {
            title: "State",
            rows: [
                {
                    type: "info",
                    title: "Charge",
                    searchText: "battery charge percent level",
                    read: () => Math.round(Status.batteryLevel * 100) + "%"
                },
                {
                    type: "info",
                    title: "Mode",
                    searchText: "battery charging state",
                    read: () => Status.charging ? "Charging" : Status.battery?.state === UPowerDeviceState.FullyCharged ? "Fully charged" : "On battery"
                },
                {
                    type: "info",
                    title: "Time left",
                    subtitle: "Until empty or fully charged",
                    searchText: "battery time remaining",
                    read: () => root.timeLeft()
                }
            ]
        },
        {
            title: "Rest indicator",
            rows: [
                {
                    type: "choice",
                    key: "batteryview",
                    title: "Battery view",
                    subtitle: "A single ring shows charging by color with wifi arcs inside",
                    searchText: "battery view ring icon percent indicator rest widget variant",
                    options: () => [
                        { id: "icon", label: "Battery and bolt" },
                        { id: "both", label: "Battery and percent" },
                        { id: "percent", label: "Percent only" },
                        { id: "ring", label: "Single ring" }
                    ],
                    read: () => root.batteryVariant(),
                    write: v => root.setBatteryVariant(v)
                }
            ]
        },
        {
            title: "Warning",
            rows: [
                {
                    type: "slider",
                    path: "battery.warningLevel",
                    title: "Low charge threshold",
                    subtitle: "Below it the indicator turns yellow",
                    searchText: "battery threshold warning low charge",
                    min: 0.05,
                    max: 0.5,
                    step: 0.05
                }
            ]
        },
        {
            title: "Analytics",
            rows: [{ type: "module", source: "sections/BatteryAnalytics.qml" }]
        }
    ]

    function batteryVariant() {
        return root.batteryItem()?.variant ?? "icon";
    }

    function batteryItem() {
        const rest = IslandConfig.data.rest ?? {};
        for (const zone of ["left", "center", "right"]) {
            const found = (rest[zone]?.items ?? []).find(item => item.id === "battery");
            if (found)
                return found;
        }
        return null;
    }

    function setBatteryVariant(variant) {
        const rest = IslandConfig.data.rest ?? {};
        for (const zone of ["left", "center", "right"]) {
            const items = rest[zone]?.items ?? [];
            if (items.some(item => item.id === "battery"))
                IslandConfig.set("rest." + zone + ".items", items.map(item => item.id === "battery" ? Object.assign({}, item, { variant: variant }) : item));
        }
    }

    function timeLeft() {
        const seconds = Status.charging ? Status.battery?.timeToFull : Status.battery?.timeToEmpty;
        if (!(seconds > 0))
            return "No data";
        const minutes = Math.round(seconds / 60);
        return Math.floor(minutes / 60) + " h " + minutes % 60 + " min";
    }
}