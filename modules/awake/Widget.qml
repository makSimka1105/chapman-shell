import QtQuick
import qs.services
import qs.modules.home

Item {
    id: root

    property string moduleId: ""
    property var moduleData: ({})
    property string tileSize: "1x1"
    property var fixture: null
    property bool bg: true
    readonly property bool active: fixture ? fixture.active : KeepAwake.active

    Loader {
        anchors.fill: parent
        sourceComponent: root.tileSize.endsWith("x1") ? compact : large
    }

    Component {
        id: compact
        HomeTile {
            property string moduleId: root.moduleId
            tileSize: root.tileSize
            bg: root.bg
            glyph: "󰅶"
            caption: "Awake"
            glyphColor: root.active ? Theme.accent : Theme.textDim
            captionColor: root.active ? Theme.text : Theme.textDim
            onClicked: if (!root.fixture) KeepAwake.toggle()
        }
    }

    Component {
        id: large
        TimerTile {
            title: "Keep Awake"
            glyph: "󰅶"
            active: root.active
            remaining: root.fixture ? root.fixture.remaining : KeepAwake.remaining
            progress: root.fixture ? root.fixture.progress : KeepAwake.progress
            mode: root.fixture ? root.fixture.mode : KeepAwake.mode
            bg: root.bg
            readOnly: root.fixture !== null
            onToggleRequested: KeepAwake.toggle()
            onTimerRequested: (duration, mode) => KeepAwake.startTimer(duration, mode)
        }
    }
}
