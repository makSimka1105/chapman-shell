import QtQuick
import qs.core
import qs.services
import qs.widgets
import "month.js" as Month

Item {
    id: root

    property var fixture: ({})
    readonly property date today: fixture.date ?? new Date(2000, 0, 1)

    Row {
        anchors.fill: parent
        anchors.margins: 4
        visible: root.fixture.variant === "week"

        Repeater {
            model: parent.visible ? 7 : 0

            Rectangle {
                required property int index
                readonly property int weekday: (root.today.getDay() + 6) % 7
                readonly property date date: Month.shift(root.today, index - weekday)
                readonly property bool current: index === weekday

                width: parent.width / 7
                height: 34
                anchors.verticalCenter: parent.verticalCenter
                radius: Tokens.radiusChip
                color: current ? Theme.accent : "transparent"

                Column {
                    anchors.centerIn: parent

                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Qt.formatDate(parent.parent.date, "ddd").slice(0, 1)
                        color: parent.parent.current ? Theme.onFill : Theme.textDim
                        font.pixelSize: Tokens.fontMicro
                    }

                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: parent.parent.date.getDate()
                        color: parent.parent.current ? Theme.onFill : Theme.text
                        font.pixelSize: Tokens.fontCaption
                        font.weight: Font.DemiBold
                    }
                }
            }
        }
    }

    Column {
        anchors.fill: parent
        anchors.margins: 8
        visible: root.fixture.variant === "agenda"

        Repeater {
            model: parent.visible ? 3 : 0

            Item {
                required property int index

                width: parent.width
                height: parent.height / 3

                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Qt.formatDate(Month.shift(root.today, index), "ddd d")
                    color: index === 0 ? Theme.accent : Theme.textDim
                    font.pixelSize: Tokens.fontMicro
                }

                Label {
                    x: 40
                    width: parent.width - x
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.fixture.events?.[index] ?? (index === 0 ? "Today" : Qt.formatDate(Month.shift(root.today, index), "dddd"))
                    elide: Text.ElideRight
                    font.pixelSize: Tokens.fontCaption
                }

                Rectangle {
                    visible: index < 2
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 1
                    color: Theme.faint
                }
            }
        }
    }

    Grid {
        anchors.fill: parent
        anchors.margins: 8
        visible: root.fixture.variant === "year"
        columns: 4
        rows: 3

        Repeater {
            model: parent.visible ? 12 : 0

            Item {
                required property int index
                readonly property bool current: index === root.today.getMonth()

                width: parent.width / 4
                height: parent.height / 3

                Column {
                    anchors.centerIn: parent
                    spacing: 3

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 8
                        height: width
                        radius: width / 2
                        color: current ? Theme.accent : Theme.textDim
                    }

                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Qt.formatDate(new Date(root.today.getFullYear(), index, 1), "MMM")
                        color: current ? Theme.accent : Theme.textDim
                        font.pixelSize: Tokens.fontMicro
                    }
                }
            }
        }
    }
}
