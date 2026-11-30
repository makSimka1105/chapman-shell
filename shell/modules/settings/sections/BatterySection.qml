import QtQuick
import Quickshell.Services.UPower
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

    function timeLeft() {
        const seconds = Status.charging ? Status.battery?.timeToFull : Status.battery?.timeToEmpty;
        if (!(seconds > 0))
            return "Нет данных";
        const minutes = Math.round(seconds / 60);
        return Math.floor(minutes / 60) + " ч " + minutes % 60 + " мин";
    }
}