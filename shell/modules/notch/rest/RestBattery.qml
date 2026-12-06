import QtQuick
import qs.core
import qs.services
import qs.widgets
import qs.modules.home
import qs.modules.notch

Row {
    id: root

    property string variant: "icon"
    property var fixture: null
    readonly property bool present: true
    readonly property real level: root.fixture ? root.fixture.level : Status.batteryLevel
    readonly property bool charging: root.fixture ? root.fixture.charging : Status.charging

    spacing: Tokens.spacingSmall

    Battery {
        visible: root.variant === "icon" || root.variant === "both"
        anchors.verticalCenter: parent.verticalCenter
        level: root.level
        charging: root.charging
        bodyWidth: 34
        bodyHeight: 18
    }

    Label {
        visible: root.variant === "percent" || root.variant === "both"
        anchors.verticalCenter: parent.verticalCenter
        text: Math.round(root.level * 100) + "%"
        color: root.charging ? Theme.charge : Theme.textDim
        font.pixelSize: Tokens.fontBody
        font.weight: Font.DemiBold
    }

    Ring {
        visible: root.variant === "ring"
        anchors.verticalCenter: parent.verticalCenter
        width: 30
        height: 30
        thickness: 2.5
        startAngle: 0.75 * Math.PI
        sweep: 1.5 * Math.PI
        value: root.level
        text: String(Math.round(root.level * 100))
        fillColor: root.charging ? Theme.charge : root.level < 0.2 ? Theme.warning : Theme.text



        BoltEmit {
            id: boltPulse

            anchors.centerIn: parent
            size: 18
            travel: 22
        }
    }

    Connections {
        target: Reactions

        function onTriggered(name) {
            if (name === "charging")
                boltPulse.emit();
        }
    }
}
