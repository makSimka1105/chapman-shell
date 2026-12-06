import Quickshell

ClockFace {
    id: root

    property bool calendar: false
    property string tileSize: "2x2"
    property string variant: ""
    property var fixture: null

    face: ({
            date: root.fixture?.date ?? clock.date,
            size: root.tileSize,
            calendar: root.calendar,
            withDate: root.variant !== "without-date"
        })

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
}
