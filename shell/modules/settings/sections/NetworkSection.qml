import QtQuick
import qs.services

Section {
    id: root

    key: "network"
    group: "Network"
    title: "Network"
    glyph: "󰛳"
    subtitle: "Connection and addresses"
    groups: [
        {
            title: "Connection",
            rows: [
                {
                    type: "info",
                    title: "Wi-Fi network",
                    searchText: "network wifi connection ssid",
                    read: () => Wifi.current?.name ?? "Not connected"
                },
                {
                    type: "info",
                    title: "Interface",
                    searchText: "network interface wlan",
                    read: () => Wifi.device?.name ?? "No device"
                },
                {
                    type: "info",
                    title: "Signal",
                    searchText: "network signal strength wifi",
                    read: () => Math.round(Status.wifiStrength * 100) + "%"
                },
                ...Object.entries(Wifi.addresses).map(([key]) => ({
                    type: "info",
                    title: root.addressTitle(key),
                    subtitle: key,
                    searchText: "network address ip " + key,
                    read: () => Wifi.addresses[key] ?? "No data"
                }))
            ]
        }
    ]

    function addressTitle(key) {
        return key === "IP4.ADDRESS" ? "IPv4 address" : key;
    }
}