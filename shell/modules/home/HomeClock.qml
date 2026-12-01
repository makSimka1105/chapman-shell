import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.widgets

Item {
    id: root
    property bool calendar: false
    property string tileSize: "2x2"
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Column {
        anchors.centerIn: parent
        spacing: 0

        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(clock.date, "HH:mm")
            font.pixelSize: root.tileSize === "2x2" ? 40 : Tokens.fontSubtitle
            font.weight: Font.DemiBold
        }

        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.calendar || root.tileSize !== "1x1"
            text: clock.date.toLocaleDateString(Qt.locale("en_US"), "dddd dd.MM")
            color: Theme.textDim
            font.pixelSize: Tokens.fontMedium
        }
    }
}
