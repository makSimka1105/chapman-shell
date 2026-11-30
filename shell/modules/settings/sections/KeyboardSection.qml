import QtQuick
import qs.core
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
                    options: () => Compositor.layouts.map((name, index) => ({ id: String(index), label: name })),
                    read: () => String(Compositor.layoutIndex),
                    write: id => Spawn.run(["niri", "msg", "action", "switch-layout", id])
                }
            ]
        }
    ]
}