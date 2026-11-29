import QtQuick
import qs.services

Section {
    key: "appearance"
    title: "Оформление"
    glyph: "󰏘"
    subtitle: "Темы, обои и цветовые схемы"
    pages: [
        {
            key: "themes",
            title: "Темы",
            groups: [
                {
                    title: "Тема",
                    rows: [
                        {
                            type: "themes",
                            searchText: "тема тему theme темами оформление палитра цвета colors схема",
                            items: () => Themes.themes,
                            read: () => Theme.name,
                            write: id => Themes.apply(id),
                            remove: id => Themes.remove(id)
                        },
                        {
                            type: "input",
                            title: "Новая тема",
                            searchText: "новая тема создать имя name theme",
                            subtitle: "Копия текущей, id из латиницы и дефисов. Свои темы удаляются крестиком",
                            placeholder: "my-theme",
                            write: id => Themes.create(id)
                        }
                    ]
                },
                {
                    title: "Обои",
                    rows: [
                        {
                            type: "wallpapers",
                            searchText: "обои обои wallpaper фон картинка",
                            items: () => Themes.themes.find(theme => theme.id === Theme.name)?.wallpapers ?? [],
                            read: () => Theme.wallpaper,
                            write: path => Themes.setWallpaper(path),
                            remove: path => Themes.removeWallpaper(path)
                        },
                        {
                            type: "actions",
                            title: "Папка обоев темы",
                            searchText: "папка обои добавить открыть folder wallpaper",
                            subtitle: "Все картинки из неё доступны в выборе",
                            actions: [
                                { glyph: "󰋩", label: "Добавить", run: () => Themes.pickWallpapers() },
                                { glyph: "󰉋", label: "Открыть", run: () => Themes.openWallpapers() }
                            ]
                        }
                    ]
                }
            ]
        },
        {
            key: "import",
            title: "Импорт",
            file: "appearance/SchemeImportPage.qml"
        }
    ]
}
