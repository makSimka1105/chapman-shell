import QtQuick
import Quickshell
import qs.core
import qs.widgets

Label {
    id: root

    property string variant: "time"
    property var fixture: null
    readonly property bool present: true
    readonly property var formats: ({
            time: "HH:mm",
            seconds: "HH:mm:ss",
            date: "ddd d MMM",
            "with-date": "HH:mm d MMM",
            "without-date": "HH:mm"
        })

    text: Qt.formatDateTime(root.fixture?.date ?? clock.date, formats[variant] ?? formats.time)
    font.pixelSize: 17
    font.weight: Font.DemiBold

    SystemClock {
        id: clock
        precision: root.variant === "seconds" ? SystemClock.Seconds : SystemClock.Minutes
    }
}
