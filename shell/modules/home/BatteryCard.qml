import QtQuick
import QtQuick.Effects
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    property bool wide: false
    property bool padded: false
    property int slotCount: 1
    property int columnCount: 1
    property var fixture: null
    readonly property real warningLevel: Settings.get("battery.warningLevel") ?? 0.2
    readonly property var devices: (Bluetooth.defaultAdapter?.devices.values ?? []).filter(device => device.connected && device.batteryAvailable && !device.name.toLowerCase().includes("airpods"))
    readonly property var laptopSlot: ({ icon: "laptop", level: Status.batteryLevel, charging: Status.charging, present: Status.hasBattery, name: "Laptop" })
    readonly property var podSlots: !Pods.available ? [] : [
        { icon: "pod-left", level: Pods.left, charging: Pods.leftCharging, present: true, name: "Left" },
        { icon: "pod-right", level: Pods.right, charging: Pods.rightCharging, present: true, name: "Right" },
        { icon: "pods-case", level: Pods.box, charging: false, present: true, name: "Case" }
    ]
    readonly property var deviceSlots: devices.map(device => ({ icon: "headphones", level: device.battery, charging: false, present: true, name: device.name }))
    readonly property var slots: {
        if (root.fixture)
            return (root.fixture.rings ?? []).map(ring => ({ icon: ring.icon ?? "", level: ring.level ?? 0, charging: ring.charging ?? false, present: ring.state !== "offline", name: "", state: ring.state ?? "" }));
        const filled = [laptopSlot, ...podSlots, ...deviceSlots].slice(0, slotCount);
        while (padded && filled.length < slotCount)
            filled.push({ icon: "", level: 0, charging: false, present: false, name: "" });
        return filled;
    }
    readonly property real ringSize: Math.min(46, (width - 8) / Math.max(1, Math.min(slots.length, columnCount)) - 4, (height - 8) / Math.max(1, Math.ceil(slots.length / columnCount)) - 4)

    function stateOf(slot) {
        if (slot.state)
            return slot.state;
        if (!slot.present)
            return "offline";
        if (slot.charging)
            return "charging";
        if (slot.level >= 0.99)
            return "full";
        return slot.level < warningLevel ? "low" : "discharging";
    }

    function toneOf(state) {
        if (state === "charging")
            return Theme.charge;
        if (state === "low")
            return "#ff453a";
        if (state === "offline")
            return Theme.textDim;
        if (state === "full")
            return Theme.text;
        return Theme.accent;
    }

    function tone(level, charging) {
        return charging ? Theme.charge : level < warningLevel ? "#ff453a" : Theme.accent;
    }

    component DashRing: Canvas {
        property color color: Theme.faint

        antialiasing: true
        onColorChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const center = width / 2;
            const radius = (Math.min(width, height) - 4) / 2;
            const count = 18;
            ctx.lineWidth = 3.5;
            ctx.lineCap = "round";
            ctx.strokeStyle = color;
            for (let index = 0; index < count; index++) {
                const start = -Math.PI / 2 + index * 2 * Math.PI / count;
                ctx.beginPath();
                ctx.arc(center, center, radius, start, start + 0.55 * Math.PI / count);
                ctx.stroke();
            }
        }
    }

    component BatterySlot: Item {
        id: slot

        required property var modelData

        readonly property string state: root.stateOf(slot.modelData)
        readonly property bool offline: state === "offline"
        readonly property color tint: root.toneOf(state)

        width: root.ringSize
        height: root.ringSize
        z: hover.hovered ? 3 : 0

        HoverHandler {
            id: hover
        }

        DashRing {
            anchors.fill: parent
            visible: slot.offline
            color: slot.tint
        }

        Ring {
            anchors.fill: parent
            visible: !slot.offline
            thickness: 3.5
            value: slot.modelData.level
            text: ""
            trackColor: Theme.faint
            fillColor: slot.tint

            Image {
                anchors.centerIn: parent
                visible: slot.modelData.icon !== ""
                width: parent.width * 0.44
                height: width
                source: visible ? Qt.resolvedUrl("../../icons/" + slot.modelData.icon + ".svg") : ""
                sourceSize.width: 64
                sourceSize.height: 64
                layer.enabled: true
                layer.effect: MultiEffect {
                    colorization: 1
                    colorizationColor: Theme.text
                }
            }

            Rectangle {
                visible: slot.state === "charging"
                anchors.centerIn: parent
                width: parent.width * 0.52
                height: width
                radius: width / 2
                color: Qt.rgba(0.05, 0.05, 0.06, 0.9)

                TileMotionContent {
                    anchors.centerIn: parent
                    glyph: "󱐋"
                    glyphColor: Theme.charge
                    glyphSize: Math.max(9, parent.width * 0.62)
                }
            }
        }

        Image {
            anchors.centerIn: parent
            visible: slot.offline && slot.modelData.icon !== ""
            width: parent.width * 0.44
            height: width
            source: visible ? Qt.resolvedUrl("../../icons/" + slot.modelData.icon + ".svg") : ""
            sourceSize.width: 64
            sourceSize.height: 64
            layer.enabled: true
            layer.effect: MultiEffect {
                colorization: 1
                colorizationColor: Theme.faint
            }
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: -height - 3
            width: Math.min(root.width - 2, caption.implicitWidth + 12)
            height: caption.implicitHeight + 4
            radius: height / 2
            color: Qt.rgba(0.07, 0.07, 0.08, 0.96)
            border.color: Theme.faint
            opacity: hover.hovered ? 1 : 0
            visible: opacity > 0

            Behavior on opacity {
                NumberAnimation {
                    duration: Tokens.durationHover
                }
            }

            Label {
                id: caption
                anchors.centerIn: parent
                width: parent.width - 8
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: slot.offline ? "Offline" : Math.round(slot.modelData.level * 100) + "%"
                color: slot.tint
                font.pixelSize: Tokens.fontCaption
                font.weight: Font.DemiBold
            }
        }
    }

    Row {
        anchors.centerIn: parent
        spacing: Tokens.spacingItem

        Grid {
            anchors.verticalCenter: parent.verticalCenter
            columns: root.columnCount
            rowSpacing: Tokens.spacingSmall
            columnSpacing: Tokens.spacingSmall

            Repeater {
                model: root.slots

                BatterySlot {}
            }
        }

        Column {
            visible: root.wide
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0

            Label {
                text: root.fixture ? (root.fixture.value ?? "") : Math.round(Status.batteryLevel * 100) + "%"
                font.pixelSize: Tokens.fontSubtitle
                font.weight: Font.DemiBold
                color: root.fixture ? Theme.text : root.tone(Status.batteryLevel, Status.charging)
            }

            Label {
                text: root.fixture ? (root.fixture.detail ?? "") : (Status.charging ? (Status.battery?.timeToFull > 0 ? Math.floor(Status.battery.timeToFull / 3600) + "h " + Math.round(Status.battery.timeToFull % 3600 / 60) + "m" : "Charging") : (Status.battery?.timeToEmpty > 0 ? Math.floor(Status.battery.timeToEmpty / 3600) + "h " + Math.round(Status.battery.timeToEmpty % 3600 / 60) + "m" : "On battery"))
                color: Theme.textDim
                font.pixelSize: Tokens.fontCaption
            }
        }
    }
}
