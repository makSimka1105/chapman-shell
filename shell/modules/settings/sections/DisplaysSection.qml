import QtQuick
import qs.services

Section {
    key: "displays"
    group: "Hardware"
    title: "Displays"
    glyph: "󰍹"
    subtitle: "Brightness and monitors"
    groups: [
        {
            title: "Brightness",
            rows: [
                {
                    type: "slider",
                    title: "Screen brightness",
                    searchText: "brightness screen backlight",
                    read: () => Display.brightness,
                    write: value => Display.setBrightness(value)
                }
            ]
        },
        {
            title: "Monitors",
            rows: Display.outputs.map(output => ({
                type: "info",
                title: output.name,
                subtitle: output.make + " " + output.model,
                searchText: "monitor screen output display " + output.name,
                read: () => Display.describeOutput(output)
            }))
        }
    ]
}
