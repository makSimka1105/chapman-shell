import QtQuick
import Quickshell.Services.UPower
import qs.core
import qs.services

Section {
    id: root

    key: "battery"
    title: "Батарея"
    glyph: "󰁹"
    subtitle: "Состояние и порог предупреждения"
    groups: [
        {
            title: "Состояние",
            rows: [
                {
                    type: "info",
                    title: "Заряд",
                    searchText: "батарея заряд процент battery level",
                    read: () => Math.round(Status.batteryLevel * 100) + "%"
                },
                {
                    type: "info",
                    title: "Режим",
                    searchText: "батарея зарядка состояние charging battery",
                    read: () => Status.charging ? "Заряжается" : Status.battery?.state === UPowerDeviceState.FullyCharged ? "Заряжена полностью" : "От батареи"
                },
                {
                    type: "info",
                    title: "Время работы",
                    subtitle: "До разряда или до полного заряда",
                    searchText: "батарея время осталось battery time",
                    read: () => root.timeLeft()
                }
            ]
        },
        {
            title: "Индикатор в покое",
            rows: [
                {
                    type: "choice",
                    title: "Вид батареи",
                    subtitle: "Слитное кольцо показывает зарядку цветом и дуги wifi внутри",
                    searchText: "батарея вид кольцо ring icon percent индикатор покой battery widget variant",
                    options: () => [
                        { id: "icon", label: "Батарея и молния отдельно" },
                        { id: "both", label: "Батарея и процент" },
                        { id: "percent", label: "Только процент" },
                        { id: "ring", label: "Слитное кольцо" }
                    ],
                    read: () => root.batteryVariant(),
                    write: v => root.setBatteryVariant(v)
                }
            ]
        },
        {
            title: "Предупреждение",
            rows: [
                {
                    type: "slider",
                    path: "battery.warningLevel",
                    title: "Порог низкого заряда",
                    subtitle: "Ниже него индикатор становится жёлтым",
                    searchText: "батарея порог предупреждение низкий заряд warning battery",
                    min: 0.05,
                    max: 0.5,
                    step: 0.05
                }
            ]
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
            return "Нет данных";
        const minutes = Math.round(seconds / 60);
        return Math.floor(minutes / 60) + " ч " + minutes % 60 + " мин";
    }
}