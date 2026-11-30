import QtQuick
import qs.services

Section {
    key: "keyboard"
    title: "Клавиатура"
    glyph: "󰌌"
    subtitle: "Раскладки ввода"
    groups: [
        {
            title: "Раскладка",
            rows: [
                {
                    type: "choice",
                    title: "Раскладка клавиатуры",
                    subtitle: "Переключение через niri",
                    searchText: "клавиатура раскладка язык keyboard layout switch",
                    options: () => Niri.layouts.map((name, index) => ({ id: String(index), label: name })),
                    read: () => String(Niri.layoutIndex),
                    write: id => Spawn.run(["niri", "msg", "action", "switch-layout", id])
                }
            ]
        }
    ]
}