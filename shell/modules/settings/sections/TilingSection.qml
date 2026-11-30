import QtQuick
import qs.services

Section {
    key: "tiling"
    title: "Tiling"
    glyph: "󰭮"
    subtitle: "Пресеты раскладки окон"
    groups: [
        {
            title: "Раскладка",
            rows: [
                {
                    type: "choice",
                    title: "Пресет текущего рабочего стола",
                    subtitle: "Повторный выбор возвращает окна как было",
                    searchText: "tiling тайлинг раскладка пресет окна strip grid tabs float сетка",
                    options: () => Tiling.presets,
                    read: () => Tiling.preset,
                    write: id => Tiling.apply(id)
                },
                {
                    type: "actions",
                    title: "Вернуть окна как было",
                    searchText: "restore вернуть сброс раскладки окон",
                    actions: [
                        { glyph: "↺", label: "Восстановить", run: () => Tiling.restore() }
                    ]
                }
            ]
        }
    ]
}