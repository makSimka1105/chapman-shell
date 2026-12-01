pragma Singleton
import QtQuick
import Quickshell

Singleton {
    readonly property var categories: ["Часы", "Батарея", "Сеть", "Медиа", "Система", "Остров"]
    readonly property var icons: ["󰥔", "󰁹", "󰖩", "󰝚", "󰒓", "󰍜"]
    function kind(id, title, description, category, sizes, restVariant, states = []) {
        return { id, title, description, category, sizes, restVariant, states };
    }
    readonly property var buttons: ["1x1", "2x1", "2x2"]
    readonly property var kinds: [
        kind("clock", "Часы", "Текущее время", "Часы", ["1x1", "1x2", "2x1"], ["time", "seconds", "date"]),
        kind("calendarClock", "Часы с датой", "Время и день недели", "Часы", ["2x2"], []),
        kind("calendar", "Календарь", "Сегодняшняя дата", "Часы", ["2x2"], []),
        kind("battery", "Заряд устройств", "Батарея ноутбука, наушников и кейса", "Батарея", ["1x1", "2x1", "4x1", "2x2"], ["icon", "both", "percent", "ring"], ["charging", "low"]),
        kind("status", "Wi-Fi и заряд", "Сеть и уровень батареи в одном слоте", "Сеть", ["1x1", "2x1"], ["icon", "name"], ["charging", "low"]),
        kind("wifi", "Wi-Fi", "Подключение и имя сети", "Сеть", buttons, ["icon"], ["connected", "disconnected"]),
        kind("bluetooth", "Bluetooth", "Подключённые устройства", "Сеть", buttons, ["icon"], ["connected", "disconnected"]),
        kind("media", "Медиаплеер", "Обложка и текущий трек", "Медиа", buttons.concat(["4x2"]), ["icon"], ["playing", "paused"]),
        kind("notifications", "Уведомления", "Последние события", "Система", buttons, ["icon"], ["dnd"]),
        kind("usage", "Лимиты", "Использование сервисов", "Остров", buttons.concat(["3x3"]), []),
        kind("workspaces", "Рабочие столы", "Столы активного экрана", "Остров", [], ["dots", "numbers"]),
        kind("equalizer", "Эквалайзер", "Уровень звука", "Медиа", [], [""]),
        kind("layout", "Раскладка", "Язык клавиатуры", "Система", [], ["code"]),
        kind("settings", "Настройки", "Открыть настройки оболочки", "Система", buttons, [])
    ].concat(ModuleService.list.filter(entry => ModuleService.widget(entry.id)).map(entry => kind(entry.id, entry.name, "Модуль оболочки", "Система", buttons, [""])))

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

    function find(id) { return kinds.find(entry => entry.id === id); }
    function supports(id, home) {
        const entry = find(id);
        return entry && (home ? entry.sizes : entry.restVariant).length > 0;
    }
}
