import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.modules.home

HomeTile {
    property string moduleId: ""
    property var moduleData: ({})

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    glyph: "󰃭"
    caption: String(clock.date.getDate())
    glyphColor: Theme.accent
    captionColor: Theme.text
}
