import QtQuick
import Quickshell.Bluetooth
import Quickshell.Networking
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    property string kind
    property string tileSize: "1x1"
    property var fixture: null
    property bool bg: true
    readonly property string size: tileSize
    readonly property bool live: root.fixture === null

    readonly property bool compact: size === "1x1"
    readonly property bool large: size === "2x2"
    readonly property bool bluetoothOn: root.live ? Bluetooth.defaultAdapter?.enabled ?? false : root.fixture.active
    readonly property var headset: root.live ? Bluetooth.defaultAdapter?.devices.values.find(device => device.connected) ?? null : null
    readonly property int notificationCount: root.live ? Notifications.history.length : 0
    readonly property string notificationApps: {
        const names = [];
        for (const item of root.live ? Notifications.history : [])
            if (item.appName && names.indexOf(item.appName) < 0)
                names.push(item.appName);
        return names.slice(0, 2).join(", ");
    }
    readonly property bool active: root.live ? kind === "wifi" ? Status.wifiNetwork !== null : kind === "bluetooth" ? root.bluetoothOn : root.notificationCount > 0 : root.fixture.active
    readonly property string glyph: root.live ? kind === "wifi" ? (Status.wifiNetwork !== null ? "󰤨" : "󰤭") : kind === "bluetooth" ? (root.headset !== null ? "󰂱" : root.bluetoothOn ? "󰂯" : "󰂲") : root.notificationCount === 0 ? "󰂛" : "󰂚" : root.fixture.glyph
    readonly property string label: root.live ? kind === "wifi" ? "Wi-Fi" : kind === "bluetooth" ? "BT" : String(root.notificationCount) : root.fixture.label
    readonly property string title: root.live ? kind === "wifi" ? "Wi-Fi" : kind === "bluetooth" ? "Bluetooth" : root.notificationCount === 0 ? "Quiet" : root.notificationCount + " new" : root.fixture.title
    readonly property string caption: root.live ? kind === "wifi" ? (Status.wifiNetwork?.name ?? (Networking.wifiEnabled ? "Not connected" : "Off")) : kind === "bluetooth" ? (root.headset !== null ? root.headset.name + (root.headset.batteryAvailable ? " " + Math.round(root.headset.battery * 100) + "%" : "") : root.bluetoothOn ? "No device" : "Off") : root.notificationCount === 0 ? "No notifications" : root.notificationApps : root.fixture.caption
    readonly property color tint: root.active ? Theme.accent : Theme.textDim

    signal clicked

    scale: press.pressed ? TileMotion.pressScale : hover.hovered ? TileMotion.hoverScale : 1
    transformOrigin: Item.Center

    Behavior on scale {
        NumberAnimation {
            duration: press.pressed ? TileMotion.press : TileMotion.release
            easing.type: press.pressed ? Easing.InQuad : Easing.OutBack
            easing.overshoot: TileMotion.overshoot
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: Tokens.radiusRow
        color: root.bg ? Theme.card : "transparent"
        border.width: 1
        border.color: hover.hovered ? Qt.alpha(Theme.accent, 0.35) : "transparent"

        Behavior on border.color {
            ColorAnimation {
                duration: Tokens.durationHover
            }
        }
    }

    Column {
        anchors.centerIn: parent
        visible: root.compact
        spacing: Tokens.spacingHairline

        TileMotionContent {
            anchors.horizontalCenter: parent.horizontalCenter
            glyph: root.glyph
            glyphColor: root.tint
            glyphSize: Tokens.fontIcon
            captionSize: Tokens.fontMicro
        }

        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.label
            color: root.active ? Theme.text : Theme.textDim
            font.pixelSize: Tokens.fontMicro
        }
    }

    Row {
        anchors.fill: parent
        anchors.leftMargin: Tokens.marginInner
        anchors.rightMargin: Tokens.marginInner
        visible: root.size === "2x1"
        spacing: Tokens.marginInner

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            text: root.glyph
            color: root.tint
            font.pixelSize: Tokens.fontSubtitle
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - parent.spacing - Tokens.fontSubtitle
            spacing: 0

            Label {
                width: parent.width
                text: root.title
                color: root.tint
                elide: Text.ElideRight
                font.pixelSize: Tokens.fontBody
                font.weight: Font.DemiBold
            }

            Label {
                width: parent.width
                text: root.caption
                visible: text !== ""
                color: Theme.textDim
                elide: Text.ElideRight
                font.pixelSize: Tokens.fontCaption
            }
        }
    }

    Column {
        anchors.centerIn: parent
        anchors.margins: Tokens.marginInner
        width: parent.width - 2 * Tokens.marginInner
        visible: root.large
        spacing: Tokens.spacingSmall

        Glyph {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.glyph
            color: root.tint
            font.pixelSize: Tokens.fontHeading
        }

        Label {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: root.title
            color: root.tint
            elide: Text.ElideRight
            font.pixelSize: Tokens.fontMedium
            font.weight: Font.DemiBold
        }

        Label {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: root.caption
            visible: text !== ""
            color: Theme.textDim
            elide: Text.ElideRight
            font.pixelSize: Tokens.fontCaption
        }
    }

    HoverHandler {
        id: hover
    }

    MouseArea {
        id: press

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
