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
    readonly property int rowCount: Math.ceil(cells.length / 7)

    radius: Tokens.radiusRow
    color: root.bg ? Theme.card : "transparent"

    Column {
        anchors.fill: parent
        anchors.margins: Tokens.spacingCompact
        spacing: Tokens.spacingHairline

        Label {
            text: root.today.toLocaleDateString(Qt.locale(), "MMMM")
            color: Theme.text
            elide: Text.ElideRight
            width: parent.width
            font.pixelSize: Tokens.fontMicro
            font.weight: Font.DemiBold
        }

        Column {
            id: grid

            readonly property real gap: 2
            readonly property real barHeight: Math.max(1.5, (height - (root.rowCount - 1) * gap) / root.rowCount)

            width: parent.width
            height: parent.height - y
            spacing: gap

            Repeater {
                model: root.rowCount

                Row {
                    id: row

                    required property int index

                    spacing: grid.gap

                    Repeater {
                        model: 7

                        Rectangle {
                            required property int index

                            readonly property int day: root.cells[row.index * 7 + index] ?? 0
                            readonly property bool today: day === root.today.getDate()

                            width: (grid.width - 6 * grid.gap) / 7
                            height: grid.barHeight
                            radius: height / 2
                            color: day === 0 ? "transparent" : today ? Theme.accent : index >= 5 ? Theme.faint : Theme.textDim
                        }
                    }
                }
            }
        }
    }
}
