import QtQuick
import QtQuick.Effects
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    clip: true
    property bool wide: false
    property int slotCount: 4
    property int columnCount: 4
    property real ringSize: 42
    readonly property var devices: (Bluetooth.defaultAdapter?.devices.values ?? []).filter(device => device.connected && device.batteryAvailable && !device.name.toLowerCase().includes("airpods"))
    readonly property var laptopSlot: ({ icon: "laptop", level: Status.batteryLevel, charging: Status.charging })
    readonly property var podSlots: !Pods.available ? [] : [
        { icon: "pod-left", level: Pods.left, charging: Pods.leftCharging },
        { icon: "pod-right", level: Pods.right, charging: Pods.rightCharging },
        { icon: "pods-case", level: Pods.box, charging: false, empty: Pods.box <= 0 }
    ]
    readonly property var deviceSlots: devices.map(device => ({ icon: "headphones", level: device.battery, charging: false }))
    readonly property var slots: {
        return [laptopSlot, ...podSlots, ...deviceSlots].slice(0, slotCount);
    }
    readonly property var profiles: [
        { profile: PowerProfile.PowerSaver, glyph: "󰌪", title: "Power Saver" },
        { profile: PowerProfile.Balanced, glyph: "󰾅", title: "Balanced" },
        { profile: PowerProfile.Performance, glyph: "󱐋", title: "Performance" }
    ].filter(entry => entry.profile !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile)
    readonly property var current: profiles.find(entry => entry.profile === PowerProfiles.profile) ?? profiles[0]

    function duration(seconds) {
        const minutes = Math.round(seconds / 60);
        return Math.floor(minutes / 60) + "h " + minutes % 60 + "m";
    }

    function caption() {
        const battery = Status.battery;
        if (Status.charging)
            return battery?.timeToFull > 0 ? duration(battery.timeToFull) + " to full" : "Charging";
        if (battery?.state === UPowerDeviceState.FullyCharged)
            return "Fully charged";
        return battery?.timeToEmpty > 0 ? duration(battery.timeToEmpty) : "On battery";
    }

    function tone(level, charging) {
        return charging ? Theme.charge : level < (Settings.get("battery.warningLevel") ?? 0.2) ? Theme.warning : Theme.accent;
    }

    component BatterySlot: Item {
        id: slot

        required property var modelData

        width: Math.max(1, Math.min(root.slots.length === 1 ? 74 : root.ringSize, (root.width - 8) / Math.min(root.slots.length, root.columnCount), (root.height - 8) / Math.ceil(root.slots.length / root.columnCount) - 2))
        height: width
        z: hover.hovered ? 1 : 0

        HoverHandler {
            id: hover
        }

        Ring {
            anchors.fill: parent
            thickness: 4
            value: slot.modelData.empty ? 0 : slot.modelData.level
            text: root.wide ? "" : Math.round(slot.modelData.level * 100) + "%"
            fontSize: Math.min(20, width / 3)
            fillColor: root.tone(slot.modelData.level, slot.modelData.charging)

            Image {
                anchors.centerIn: parent
                visible: root.wide && slot.modelData.icon !== ""
                width: 19
                height: 19
                source: visible ? Qt.resolvedUrl("../../icons/" + slot.modelData.icon + ".svg") : ""
                sourceSize.width: 64
                sourceSize.height: 64
                layer.enabled: true
                layer.effect: MultiEffect {
                    colorization: 1
                    colorizationColor: slot.modelData.empty ? Theme.faint : Theme.text
                }
            }

            Glyph {
                visible: slot.modelData.charging
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.top
                text: "󱐋"
                color: Theme.charge
                font.pixelSize: Tokens.fontCaption
            }
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            width: percent.implicitWidth + 16
            height: percent.implicitHeight + 8
            radius: height / 2
            color: Qt.rgba(0.08, 0.08, 0.09, 0.96)
            border.color: Theme.faint
            opacity: hover.hovered && !slot.modelData.empty ? 1 : 0
            visible: opacity > 0

            Behavior on opacity {
                NumberAnimation {
                    duration: Tokens.durationFast
                }
            }

            Label {
                id: percent
                anchors.centerIn: parent
                text: Math.round(slot.modelData.level * 100) + "%"
                color: slot.modelData.charging ? Theme.charge : Theme.text
                font.pixelSize: Tokens.fontSmall
                font.weight: Font.DemiBold
            }
        }
    }

    Row {
        id: column

        anchors.centerIn: parent
        spacing: Tokens.spacingItem

        Grid {
            anchors.verticalCenter: parent.verticalCenter
            columns: root.columnCount
            spacing: 4

            Repeater {
                model: root.slots

                BatterySlot {}
            }
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.wide
            text: Math.round(Status.batteryLevel * 100) + "%"
        }
    }

}
