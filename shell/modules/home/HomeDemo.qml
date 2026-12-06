import QtQuick
import "demo.js" as Demo

QtObject {
    readonly property var providers: ({
            clock: Demo.clock,
            calendarClock: Demo.calendarClock,
            calendar: Demo.calendar,
            battery: Demo.battery,
            wifi: Demo.wifi,
            bluetooth: Demo.bluetooth,
            media: Demo.media,
            notifications: Demo.notifications,
            usage: Demo.usage,
            settings: Demo.settings
        })
}
