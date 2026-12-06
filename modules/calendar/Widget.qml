import QtQuick
import Quickshell

Item {
    id: root

    property string tileSize: "1x1"
    property string variant: ""
    property var fixture: null
    property bool bg: true
    readonly property string extraVariant: tileSize === "3x3" ? "year" : tileSize === "2x1" && variant === "week" ? "week" : tileSize === "2x2" && variant === "agenda" ? "agenda" : ""

    Loader {
        anchors.fill: parent
        sourceComponent: root.extraVariant !== "" ? extra : root.tileSize === "2x2" ? square : root.tileSize === "2x1" ? wide : icon
    }

    Component {
        id: extra

        CalendarExtra {
            fixture: ({ date: root.fixture?.date ?? today.date, variant: root.extraVariant })

            SystemClock { id: today; precision: SystemClock.Minutes }
        }
    }

    Component {
        id: icon

        Calendar1x1 { fixture: root.fixture; bg: root.bg }
    }

    Component {
        id: wide

        Calendar2x1 { fixture: root.fixture; bg: root.bg }
    }

    Component {
        id: square

        Calendar2x2 { fixture: root.fixture; bg: root.bg }
    }
}
