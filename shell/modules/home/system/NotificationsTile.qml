import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    property string tileSize: "2x2"
    property var fixture: undefined
    readonly property bool large: (fixture?.size ?? tileSize) === "3x3"
    readonly property var entries: (fixture === undefined ? [] : fixture === null ? liveEntries() : fixture.entries ?? []).slice(0, large ? 3 : 2)

    function liveEntries() {
        return Notifications.history.slice(-3).reverse().map(notification => ({
            icon: notification.appIcon ? Quickshell.iconPath(notification.appIcon, true) : "",
            glyph: (notification.appName || notification.summary || "?").charAt(0).toUpperCase(),
            title: notification.summary || notification.appName || "Notification",
            body: (notification.body || "").replace(/<[^>]*>/g, ""),
            urgency: notification.urgency === NotificationUrgency.Critical ? "critical" : notification.urgency === NotificationUrgency.Low ? "low" : "normal"
        }));
    }

    Label {
        visible: root.entries.length === 0
        anchors.centerIn: parent
        width: parent.width - 16
        horizontalAlignment: Text.AlignHCenter
        text: "No notifications"
        color: Theme.textDim
        font.pixelSize: Tokens.fontCaption
    }

    Column {
        anchors.fill: parent
        anchors.margins: 8

        Repeater {
            model: root.entries

            Item {
                id: entry
                required property int index
                required property var modelData
                readonly property color tint: modelData.urgency === "critical" ? Theme.warning : modelData.urgency === "low" ? Theme.textDim : Theme.accent

                width: parent.width
                height: parent.height / (root.large ? 3 : 2)

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 23
                    height: width
                    radius: Tokens.radiusChip
                    color: Qt.alpha(entry.tint, 0.16)

                    Image {
                        id: appIcon

                        anchors.centerIn: parent
                        width: 17
                        height: width
                        source: entry.modelData.icon ?? ""
                        fillMode: Image.PreserveAspectFit
                    }

                    Glyph {
                        anchors.centerIn: parent
                        visible: appIcon.status !== Image.Ready
                        text: entry.modelData.glyph ?? ""
                        color: entry.tint
                        font.pixelSize: Tokens.fontCaption
                    }
                }

                Column {
                    anchors.left: parent.left
                    anchors.leftMargin: 29
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1

                    Label {
                        width: parent.width
                        text: entry.modelData.title
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        font.pixelSize: Tokens.fontCaption
                        font.weight: Font.DemiBold
                    }

                    Label {
                        width: parent.width
                        text: root.large ? entry.modelData.body : entry.modelData.body.split("\n")[0]
                        textFormat: Text.PlainText
                        color: Theme.textDim
                        wrapMode: root.large ? Text.Wrap : Text.NoWrap
                        maximumLineCount: root.large ? 2 : 1
                        elide: Text.ElideRight
                        font.pixelSize: Tokens.fontMicro
                    }
                }

                Rectangle {
                    visible: index < root.entries.length - 1
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 1
                    color: Theme.faint
                }
            }
        }
    }
}
