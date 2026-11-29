import QtQuick
import qs.services

Section {
    key: "displays"
    title: "Экран"
    glyph: "󰍹"
    subtitle: "Яркость и мониторы"
    groups: [
        {
            title: "Яркость",
            rows: [
                {
                    type: "slider",
                    title: "Яркость экрана",
                    searchText: "яркость экран brightness backlight",
                    read: () => Display.brightness,
                    write: value => Display.setBrightness(value)
                }
            ]
        },
        {
            title: "Мониторы",
            rows: Display.outputs.map(output => ({
                type: "info",
                title: output.name,
                subtitle: output.make + " " + output.model,
                searchText: "монитор экран output display " + output.name,
                read: () => Display.describeOutput(output)
            }))
        }
    ]
}
