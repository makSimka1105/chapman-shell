import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.widgets

SystemTile {
    id: root

    icon: Notifications.history.length === 0 ? "󰂋" : "󰂊"
    iconColor: Notifications.history.length === 0 ? Theme.textDim : Theme.accent
    pulseKey: Notifications.history.length
    value: ""

    readonly property var recent: Notifications.history.slice(-3).reverse()

    Column {
        anchors.fill: parent
        spacing: Tokens.spacingCompact

        Row {
            width: root.value !== "" ? Math.max(24, parent.width - 32) : parent.width
            spacing: Tokens.spacingSmall

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                text: Notifications.history.length === 0 ? "󰂛" : "󰂚"
                color: Notifications.history.length === 0 ? Theme.textDim : Theme.accent
                font.pixelSize: root.compact ? Tokens.fontIcon : Tokens.fontSubtitle
            }

            Label {
                anchors.verticalCenter: parent.verticalCenter
                visible: !root.compact
                width: parent.width - 22
                elide: Text.ElideRight
                text: String(Notifications.history.length)
                font.pixelSize: Tokens.fontBody
                font.weight: Font.DemiBold
            }

            Label {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.large && Notifications.dnd
                text: "DND"
                color: Theme.accent
                font.pixelSize: Tokens.fontCaption
            }
        }

        Repeater {
            model: root.large ? root.recent : []

            Label {
                required property var modelData

                width: parent.width
                text: modelData.summary || ""
                color: Theme.text
                elide: Text.ElideRight
                font.pixelSize: Tokens.fontCaption
            }
        }

        Row {
            visible: root.large
            width: parent.width
            spacing: Tokens.spacingSmall

            Rectangle {
                width: Math.max(46, (parent.width - parent.spacing) / 2)
                height: 22
                radius: 11
                color: Theme.fill

                Label { anchors.centerIn: parent; text: Notifications.dnd ? "DND on" : "DND"; color: Theme.onFill; font.pixelSize: Tokens.fontCaption }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Notifications.toggleDnd() }
            }

            Rectangle {
                width: Math.max(46, (parent.width - parent.spacing) / 2)
                height: 22
                radius: 11
                color: Theme.fill

                Label { anchors.centerIn: parent; text: "Clear"; color: Theme.onFill; font.pixelSize: Tokens.fontCaption }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Notifications.clear() }
            }
        }
    }
}
