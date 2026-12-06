import QtQuick
import qs.services
import qs.modules.home
import "../awake" as Awake

Item {
    id: root

    property string moduleId: ""
    property var moduleData: ({})
    property string tileSize: "1x1"
    property var fixture: null
    property bool bg: true
    readonly property bool active: fixture ? fixture.active : Notifications.dnd
    readonly property string glyph: active ? "󰂛" : "󰂚"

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
            glyph: root.glyph
            caption: "DND"
            glyphColor: root.active ? Theme.accent : Theme.textDim
            captionColor: root.active ? Theme.text : Theme.textDim
            onClicked: if (!root.fixture) Notifications.toggleDnd()
        }
    }

    Component {
        id: large
        Awake.TimerTile {
            title: "DND"
            glyph: root.glyph
            active: root.active
            remaining: root.fixture ? root.fixture.remaining : Notifications.remaining
            progress: root.fixture ? root.fixture.progress : Notifications.progress
            mode: root.fixture ? root.fixture.mode : Notifications.mode
            bypassCount: root.fixture ? root.fixture.bypassCount : Notifications.bypassCount
            bg: root.bg
            readOnly: root.fixture !== null
            onToggleRequested: Notifications.toggleDnd()
            onTimerRequested: (duration, mode) => Notifications.startTimer(duration, mode)
        }
    }
}
