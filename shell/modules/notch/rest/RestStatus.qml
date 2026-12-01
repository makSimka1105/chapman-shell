import QtQuick
import qs.core
import qs.services
import qs.widgets
import qs.modules.home

Item {
    id: root

    property string variant: "icon"
    readonly property bool present: true

    implicitWidth: ring.width + (root.variant === "name" ? name.width + Tokens.spacingSmall : 0)
    implicitHeight: ring.height

    Ring {
        id: ring

        width: 30
        height: 30
        thickness: 2.5
        startAngle: 0.75 * Math.PI
        sweep: 1.5 * Math.PI
        value: Status.batteryLevel
        text: ""
        fillColor: Status.charging ? Theme.charge : Status.batteryLevel < 0.2 ? "#ff453a" : Theme.text

        WifiArcs {
            anchors.centerIn: parent
            thickness: 1.8
        }
    }

    BoltEmit {
        id: boltPulse

        anchors.centerIn: ring
        size: 14
        travel: 10
        visible: Status.charging
    }

    Label {
        id: name

        anchors.left: ring.right
        anchors.leftMargin: Tokens.spacingSmall
        anchors.verticalCenter: ring.verticalCenter
        visible: root.variant === "name" && Status.wifiNetwork !== null
        width: Math.min(implicitWidth, 84)
        text: Status.wifiNetwork?.name ?? ""
        color: Theme.textDim
        elide: Text.ElideRight
        font.pixelSize: Tokens.fontBody
    }

    Connections {
        target: Reactions

        function onTriggered(name) {
            if (name === "charging")
                boltPulse.emit();
        }
    }
}
