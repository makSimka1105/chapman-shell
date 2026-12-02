import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.widgets

SystemTile {
    id: root

    icon: Notifications.dnd ? "󰂛" : "󰂚"
    iconColor: Notifications.dnd ? Theme.accent : Theme.textDim
    pulseKey: Notifications.dnd
    value: Notifications.dnd ? "on" : "off"

    readonly property var latest: Notifications.history.length > 0 ? Notifications.history[Notifications.history.length - 1] : null

    Column {
        anchors.fill: parent
        spacing: Tokens.spacingCompact

        Row {
            width: parent.width - (root.value !== "" ? 40 : 0)
            spacing: Tokens.spacingSmall

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                text: Notifications.dnd ? "󰂛" : "󰂚"
                color: Notifications.dnd ? Theme.accent : Theme.textDim
                font.pixelSize: root.compact ? Tokens.fontIcon : Tokens.fontSubtitle
            }

            Label {
                anchors.verticalCenter: parent.verticalCenter
                visible: !root.compact
                width: parent.width - 22
                elide: Text.ElideRight
                text: Notifications.dnd ? "Quiet" : "DND off"
                color: Notifications.dnd ? Theme.text : Theme.textDim
                font.pixelSize: Tokens.fontBody
                font.weight: Font.DemiBold
            }
        }

        Label {
            width: parent.width
            visible: root.large
            text: root.latest ? (root.latest.summary || "Notification") : "No notifications"
            color: Theme.text
            elide: Text.ElideRight
            font.pixelSize: Tokens.fontBody
        }

        Label {
            width: parent.width
            visible: root.large && root.latest !== null
            text: root.latest ? (root.latest.body || "") : ""
            color: Theme.textDim
            elide: Text.ElideRight
            maximumLineCount: 2
            wrapMode: Text.Wrap
            font.pixelSize: Tokens.fontCaption
        }

        Item { width: 1; height: 1 }

        Row {
            visible: root.large
            width: parent.width
            spacing: Tokens.spacingSmall

            Rectangle {
                width: Math.max(56, (parent.width - parent.spacing) / 2)
                height: 24
                radius: 12
                color: Theme.accent

                Label { anchors.centerIn: parent; text: Notifications.dnd ? "Turn on" : "Turn off"; color: Theme.onAccent; font.pixelSize: Tokens.fontCaption }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Notifications.toggleDnd() }
            }

            Rectangle {
                width: Math.max(56, (parent.width - parent.spacing) / 2)
                height: 24
                radius: 12
                color: Theme.fill

                Label { anchors.centerIn: parent; text: "History"; color: Theme.onFill; font.pixelSize: Tokens.fontCaption }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Spawn.run(["qs", "-p", Quickshell.shellDir, "ipc", "call", "settings", "open", "notifications"]) }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        z: -1
        cursorShape: Qt.PointingHandCursor
        enabled: !root.large
        onClicked: Notifications.toggleDnd()
    }
}
