import QtQuick
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    property var face: ({})
    readonly property date date: face.date ?? new Date(2000, 0, 1)
    readonly property bool analog: face.size === "2x2" && !face.calendar
    readonly property bool compact: face.size === "1x1"
    readonly property bool rest: face.rest ?? false

    Column {
        visible: !root.analog
        anchors.centerIn: parent
        width: root.width

        Label {
            width: parent.width
            text: Qt.formatTime(root.date, "HH:mm")
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: Tokens.fontCaption
            lineHeight: root.compact ? 1 : 0.88
            font.pixelSize: root.rest ? 14 : root.compact ? Tokens.fontHeading : root.face.calendar ? 40 : Tokens.fontHeading
            font.weight: Font.DemiBold
        }

        Label {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            visible: root.rest || ((root.face.withDate ?? false) && !root.compact)
            text: root.rest && !root.face.withDate ? " " : Qt.formatDate(root.date, root.rest ? "d MMM" : root.face.calendar ? "dddd dd.MM" : "ddd d MMM")
            color: Theme.textDim
            elide: Text.ElideRight
            font.pixelSize: root.face.calendar ? Tokens.fontMedium : Tokens.fontCaption
        }
    }

    Rectangle {
        id: dial

        visible: root.analog
        anchors.centerIn: parent
        width: Math.min(root.width, root.height) - 12
        height: width
        radius: width / 2
        color: Theme.card

        Repeater {
            model: dial.visible ? 12 : 0

            Item {
                required property int index

                anchors.fill: parent
                rotation: index * 30

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 5
                    width: 2
                    height: index % 3 === 0 ? 6 : 3
                    radius: 1
                    color: index % 3 === 0 ? Theme.textDim : Theme.faint
                }
            }
        }

        Rectangle {
            visible: root.face.withDate ?? false
            anchors.horizontalCenter: parent.horizontalCenter
            y: dial.height * 0.65
            width: 18
            height: width
            radius: width / 2
            color: Theme.fill

            Label {
                anchors.centerIn: parent
                text: Qt.formatDate(root.date, "d")
                color: Theme.onFill
                font.pixelSize: Tokens.fontMicro
            }
        }

        Repeater {
            model: dial.visible ? [
                { angle: root.date.getHours() * 30 + root.date.getMinutes() / 2, length: 0.25, width: 3, color: Theme.text },
                { angle: root.date.getMinutes() * 6, length: 0.36, width: 2, color: Theme.accent }
            ] : []

            Item {
                required property var modelData

                anchors.fill: parent
                rotation: modelData.angle

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.verticalCenter
                    width: modelData.width
                    height: parent.height * modelData.length
                    radius: width / 2
                    color: modelData.color
                }
            }
        }

        Rectangle {
            anchors.centerIn: parent
            width: 5
            height: width
            radius: width / 2
            color: Theme.accent
        }
    }
}
