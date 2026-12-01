import QtQuick
import qs.core

Section {
    id: root

    key: "island"
    title: "Остров"
    glyph: "󰍜"
    subtitle: "Челка: редактор раскрытой сетки и размерность"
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
    readonly property var tileRows: IslandConfig.homeItems.map((tile, index) => ({
                type: "actions",
                title: root.tileName(tile.id),
                subtitle: "Размер " + (tile.span ?? 1) + "x" + (tile.rowSpan ?? 1) + " кл.",
                searchText: (root.tileName(tile.id) + " " + tile.id + " кнопка виджет убрать tile island").toLowerCase(),
                actions: [{ glyph: "󰆴", label: "Убрать", run: () => root.removeTile(index) }]
            }))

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
