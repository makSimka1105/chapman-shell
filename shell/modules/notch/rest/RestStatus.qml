import QtQuick
import qs.core
import qs.services
import qs.widgets
import qs.modules.home

Row {
    id: root

    property string variant: "icon"
    readonly property bool present: true

    spacing: Tokens.spacingSmall

    WifiArcs {
        anchors.verticalCenter: parent.verticalCenter
        thickness: 2
    }

    Label {
        visible: root.variant === "name" && Status.wifiNetwork !== null
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, 84)
        text: Status.wifiNetwork?.name ?? ""
        color: Theme.textDim
        elide: Text.ElideRight
        font.pixelSize: Tokens.fontBody
    }

    Item {
        anchors.verticalCenter: parent.verticalCenter
        width: 30
        height: 30

        Ring {
            anchors.fill: parent
            thickness: 2.5
            startAngle: 0.75 * Math.PI
            sweep: 1.5 * Math.PI
            value: Status.batteryLevel
            text: String(Math.round(Status.batteryLevel * 100))
            fontSize: Tokens.fontMicro
            fillColor: Status.charging ? Theme.charge : Status.batteryLevel < 0.2 ? "#ff453a" : Theme.text
        }

        BoltEmit {
            id: boltPulse
            anchors.centerIn: parent
            size: 14
            travel: 10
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
