import QtQuick
import qs.services

Section {
    key: "wallpaper"
    group: "Look"
    title: "Wallpapers"
    glyph: "󰸉"
    subtitle: "Pictures for the current theme"
    groups: [{ title: "Current theme", rows: [
        { type: "wallpapers", searchText: "wallpaper background picture", items: () => Themes.themes.find(theme => theme.id === Theme.name)?.wallpapers ?? [], read: () => Theme.wallpaper, write: path => Themes.setWallpaper(path) },
        { type: "actions", title: "Wallpaper folder", actions: [
            { glyph: "󰋩", label: "Add", run: () => Themes.pickWallpapers() },
            { glyph: "󰉋", label: "Open", run: () => Themes.openWallpapers() }
        ] }
    ] }]
}
