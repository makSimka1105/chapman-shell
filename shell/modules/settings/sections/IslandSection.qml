import QtQuick
import qs.core

Section {
    id: root

    key: "island"
    title: "Остров"
    glyph: "󰍜"
    subtitle: "Челка: редакторы раскрытой сетки и покоя"
    groups: [
        {
            title: "Редактор",
            rows: [
                {
                    type: "toggle",
                    title: "Редактировать сетку челки",
                    subtitle: "Бейджи удаления, перетаскивание и размер прямо на челке; выход Esc или клик мимо",
                    searchText: "остров челка редактор edit mode сетка перетащить island editor",
                    read: () => IslandConfig.homeEditing,
                    write: value => IslandConfig.homeEditing = value
                }
            ]
        },
        {
            title: "Превью",
            rows: [
                {
                    type: "module",
                    title: "Сетка челки как на раскрытой",
                    source: "sections/IslandGridPreview.qml"
                }
            ]
        },
        {
            title: "Покой",
            rows: [
                {
                    type: "toggle",
                    title: "Редактировать покой",
                    subtitle: "Перетаскивание по ширине, растягивание справа, удаление бейджем; выход Esc или клик мимо",
                    searchText: "остров челка покой редактор rest editor",
                    read: () => IslandConfig.restEditing,
                    write: value => IslandConfig.restEditing = value
                },
                root.justifyRow("left", "Слева"),
                root.justifyRow("center", "Центр"),
                root.justifyRow("right", "Справа")
            ]
        },
        {
            title: "Покой: состав зон",
            rows: root.restRows
        },
        {
            title: "Сетка челки",
            rows: [
                {
                    type: "slider",
                    title: "Колонки",
                    subtitle: "Чётное или нечётное число колонок раскрытой сетки",
                    searchText: "остров сетка колонки columns island grid",
                    min: 1,
                    max: 6,
                    step: 1,
                    format: value => String(value),
                    read: () => IslandConfig.get("home.columns") ?? 3,
                    write: value => IslandConfig.set("home.columns", value)
                },
                {
                    type: "slider",
                    title: "Ширина клетки",
                    searchText: "остров сетка клетка ширина cell width island grid",
                    min: 40,
                    max: 96,
                    step: 2,
                    format: value => value + " px",
                    read: () => IslandConfig.get("home.cell.width") ?? 58,
                    write: value => IslandConfig.set("home.cell.width", value)
                },
                {
                    type: "slider",
                    title: "Высота клетки",
                    searchText: "остров сетка клетка высота cell height island grid",
                    min: 32,
                    max: 80,
                    step: 2,
                    format: value => value + " px",
                    read: () => IslandConfig.get("home.cell.height") ?? 46,
                    write: value => IslandConfig.set("home.cell.height", value)
                },
                {
                    type: "slider",
                    title: "Зазор",
                    searchText: "остров сетка зазор gap island grid",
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
            title: "Кнопки",
            rows: root.tileRows
        }
    ]

    readonly property var widgetNames: ({ media: "Медиа", clock: "Часы", battery: "Батарея", links: "Ссылки", usage: "Usage", settings: "Settings" })
    readonly property var zoneNames: ({ left: "Слева", center: "Центр", right: "Справа" })
    readonly property var restNames: ({ workspaces: "Рабочие столы", equalizer: "Эквалайзер", clock: "Часы", layout: "Раскладка", bluetooth: "Bluetooth", battery: "Батарея", wifi: "Wi-Fi", notifications: "Уведомления", media: "Медиа" })
    readonly property var restRows: ["left", "center", "right"].reduce((rows, zone) => rows.concat(root.zoneRows(zone)), [])
    readonly property var tileRows: IslandConfig.homeItems.map((tile, index) => ({
                type: "actions",
                title: root.tileName(tile.id),
                subtitle: "Размер " + (tile.span ?? 1) + "x" + (tile.rowSpan ?? 1) + " кл.",
                searchText: (root.tileName(tile.id) + " " + tile.id + " кнопка виджет убрать tile island").toLowerCase(),
                actions: [{ glyph: "󰆴", label: "Убрать", run: () => root.removeTile(index) }]
            }))

    function justifyRow(zone, label) {
        return {
            type: "choice",
            title: "Выравнивание: " + label,
            subtitle: "Как виджеты распределяются по ширине зоны",
            searchText: ("остров покой выравнивание justify " + zone).toLowerCase(),
            options: () => [
                { id: "start", label: "К краю" },
                { id: "center", label: "По центру" },
                { id: "end", label: "К другому краю" },
                { id: "between", label: "Равномерно" }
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
                    subtitle: (item.variant ?? "") !== "" ? "Вариант " + item.variant : "",
                    searchText: (root.zoneNames[zone] + " " + item.id + " покой убрать rest").toLowerCase(),
                    actions: [{ glyph: "󰆴", label: "Убрать", run: () => root.removeRest(zone, index) }]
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

    function removeTile(index) {
        IslandConfig.setHomeItems(IslandConfig.homeItems.filter((tile, i) => i !== index));
    }
}
