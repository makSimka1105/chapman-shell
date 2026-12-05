import QtQuick
import qs.services

Section {
    key: "appearance"
    group: "Look"
    title: "Appearance"
    glyph: "󰏘"
    subtitle: "Themes, wallpapers and color schemes"
    pages: [
        {
            key: "themes",
            title: "Themes",
            groups: [
                {
                    title: "Theme",
                    rows: [
                        {
                            type: "themes",
                            searchText: "theme themes appearance palette colors scheme",
                            items: () => Themes.themes,
                            read: () => Theme.name,
                            write: id => Themes.apply(id),
                            remove: id => Themes.remove(id)
                        },
                        {
                            type: "input",
                            title: "New theme",
                            searchText: "new theme create name",
                            subtitle: "Copy of the current one, id from latin letters and dashes. Own themes are removed with the cross",
                            placeholder: "my-theme",
                            write: id => Themes.create(id)
                        }
                    ]
                },
                {
                    title: "Wallpapers",
                    rows: [
                        {
                            type: "wallpapers",
                            searchText: "wallpaper background picture",
                            items: () => Themes.themes.find(theme => theme.id === Theme.name)?.wallpapers ?? [],
                            read: () => Theme.wallpaper,
                            write: path => Themes.setWallpaper(path),
                            remove: path => Themes.removeWallpaper(path)
                        },
                        {
                            type: "actions",
                            title: "Theme wallpaper folder",
                            searchText: "folder wallpaper add open",
                            subtitle: "Every picture from it is available in the picker",
                            actions: [
                                { glyph: "󰋩", label: "Add", run: () => Themes.pickWallpapers() },
                                { glyph: "󰉋", label: "Open", run: () => Themes.openWallpapers() }
                            ]
                        }
                    ]
                }
            ]
        },
        {
            key: "import",
            title: "Import",
            file: "appearance/SchemeImportPage.qml"
        }
    ]
}
