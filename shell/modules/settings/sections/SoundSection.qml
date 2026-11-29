import QtQuick
import qs.services

Section {
    key: "sound"
    title: "Звук"
    glyph: "󰕾"
    subtitle: "Громкость и устройства"
    groups: [
        {
            title: "Вывод",
            rows: [
                {
                    type: "slider",
                    title: "Громкость",
                    searchText: "громкость звук volume output вывод sink",
                    read: () => Audio.outputVolume,
                    write: value => Audio.setOutputVolume(value)
                },
                {
                    type: "toggle",
                    title: "Без звука",
                    searchText: "без звука mute тишина выключить",
                    read: () => Audio.outputMuted,
                    write: muted => Audio.setOutputMuted(muted)
                },
                {
                    type: "choice",
                    title: "Устройство вывода",
                    searchText: "устройство вывода device sink колонки наушники",
                    options: () => Audio.outputDevices,
                    read: () => Audio.outputId,
                    write: id => Audio.selectOutput(id)
                }
            ]
        },
        {
            title: "Ввод",
            rows: [
                {
                    type: "slider",
                    title: "Микрофон",
                    searchText: "микрофон micro input запись ввод",
                    read: () => Audio.inputVolume,
                    write: value => Audio.setInputVolume(value)
                },
                {
                    type: "toggle",
                    title: "Микрофон выключен",
                    searchText: "микрофон выключен mute input запись",
                    read: () => Audio.inputMuted,
                    write: muted => Audio.setInputMuted(muted)
                }
            ]
        }
    ]
}
