import QtQuick
import qs.services

Section {
    id: root

    key: "network"
    title: "Сеть"
    glyph: "󰛳"
    subtitle: "Подключение и адреса"
    groups: [
        {
            title: "Подключение",
            rows: [
                {
                    type: "info",
                    title: "Wi-Fi сеть",
                    searchText: "сеть wifi подключение network ssid",
                    read: () => Wifi.current?.name ?? "Не подключено"
                },
                {
                    type: "info",
                    title: "Интерфейс",
                    searchText: "сеть интерфейс interface wlan network",
                    read: () => Wifi.device?.name ?? "Нет устройства"
                },
                {
                    type: "info",
                    title: "Сигнал",
                    searchText: "сеть сигнал strength wifi network",
                    read: () => Math.round(Status.wifiStrength * 100) + "%"
                },
                ...Object.entries(Wifi.addresses).map(([key]) => ({
                    type: "info",
                    title: root.addressTitle(key),
                    subtitle: key,
                    searchText: "сеть адрес ip network address " + key,
                    read: () => Wifi.addresses[key] ?? "Нет данных"
                }))
            ]
        }
    ]

    function addressTitle(key) {
        return key === "IP4.ADDRESS" ? "IPv4 адрес" : key;
    }
}