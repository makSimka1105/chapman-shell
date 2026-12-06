import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.widgets
import "month.js" as Month

Rectangle {
    id: root

    property var fixture: null
    property bool bg: true

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    readonly property date today: root.fixture?.date ?? clock.date
    readonly property var cells: Month.cells(today.getFullYear(), today.getMonth())
    readonly property var weekdays: Month.weekdays()
    readonly property int rowCount: Math.ceil(cells.length / 7)

    radius: Tokens.radiusRow
    color: root.bg ? Theme.card : "transparent"

    Column {
        anchors.fill: parent
        anchors.margins: Tokens.spacingCompact
        spacing: Tokens.spacingHairline

        Label {
            width: parent.width
            text: root.today.toLocaleDateString(Qt.locale(), "MMMM")
            color: Theme.text
            elide: Text.ElideRight
            font.pixelSize: Tokens.fontMicro
            font.weight: Font.DemiBold
        }

        Row {
            width: parent.width

            Repeater {
                model: root.weekdays

                Label {
                    required property string modelData

                    width: parent.width / 7
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    color: Theme.textDim
                    font.pixelSize: Math.min(Tokens.fontMicro, root.height * 0.09)
                }
            }
        }

        Grid {
            id: grid

            width: parent.width
            height: parent.height - y
            columns: 7

            Repeater {
                model: root.cells

                Item {
                    required property int index
                    required property int modelData

                    readonly property bool today: modelData === root.today.getDate()

                    width: grid.width / 7
                    height: grid.height / root.rowCount

                    Rectangle {
                        anchors.centerIn: parent
                        width: Math.min(parent.width, parent.height) - 1
                        height: width
                        radius: width / 2
                        color: "transparent"
                        border.width: 1
                        border.color: Theme.accent
                        visible: parent.today
                    }

                    Label {
                        anchors.centerIn: parent
                        text: modelData === 0 ? "" : String(modelData)
                        color: parent.today ? Theme.accent : index % 7 >= 5 ? Theme.textDim : Theme.text
                        font.pixelSize: Math.min(Tokens.fontMicro, parent.height * 0.82)
                    }
                }
            }
        }
    }
}
