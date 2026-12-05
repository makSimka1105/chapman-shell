import QtQuick
import qs.services

Section {
    key: "sound"
    group: "Hardware"
    title: "Sound"
    glyph: "󰕾"
    subtitle: "Volume and devices"
    groups: [
        {
            title: "Output",
            rows: [
                {
                    type: "slider",
                    title: "Volume",
                    searchText: "volume sound output sink",
                    read: () => Audio.outputVolume,
                    write: value => Audio.setOutputVolume(value)
                },
                {
                    type: "toggle",
                    title: "Muted",
                    searchText: "mute silence off",
                    read: () => Audio.outputMuted,
                    write: muted => Audio.setOutputMuted(muted)
                },
                {
                    type: "choice",
                    title: "Output device",
                    searchText: "output device sink speakers headphones",
                    options: () => Audio.outputDevices,
                    read: () => Audio.outputId,
                    write: id => Audio.selectOutput(id)
                }
            ]
        },
        {
            title: "Input",
            rows: [
                {
                    type: "slider",
                    title: "Microphone",
                    searchText: "microphone mic input record",
                    read: () => Audio.inputVolume,
                    write: value => Audio.setInputVolume(value)
                },
                {
                    type: "toggle",
                    title: "Microphone muted",
                    searchText: "microphone mute input record",
                    read: () => Audio.inputMuted,
                    write: muted => Audio.setInputMuted(muted)
                }
            ]
        }
    ]
}
