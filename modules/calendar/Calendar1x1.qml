import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.modules.home

HomeTile {
    id: root

    property string moduleId: ""
    property var moduleData: ({})
    property var fixture: null

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    glyph: "󰃭"
    caption: String(root.fixture ? root.fixture.date.getDate() : clock.date.getDate())
    glyphColor: Theme.accent
    captionColor: Theme.text
}
