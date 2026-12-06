import QtQuick
import qs.core
import qs.services
import qs.widgets
import qs.modules.home

Item {
    id: root

    property string variant: "icon"
    property var fixture: null
    readonly property bool present: true
    readonly property real level: root.fixture ? root.fixture.level : Status.batteryLevel
    readonly property bool charging: root.fixture ? root.fixture.charging : Status.charging
    readonly property bool online: root.fixture ? root.fixture.online : Status.wifiNetwork !== null
    readonly property real strength: root.fixture ? root.fixture.strength : Status.wifiStrength

    implicitWidth: ring.width + (root.variant === "name" ? name.width + Tokens.spacingSmall : 0)
    implicitHeight: ring.height

    Ring {
        id: ring

        width: 30
        height: 30
        thickness: 2.5
        startAngle: 0.75 * Math.PI
        sweep: 1.5 * Math.PI
        value: root.level
        text: ""
        fillColor: root.charging ? Theme.charge : root.level < 0.2 ? "#ff453a" : Theme.text

        WifiArcs {
            anchors.centerIn: parent
            thickness: 1.8
            online: root.online
            strength: root.strength
        }
    }

    BoltEmit {
        id: boltPulse

        anchors.centerIn: ring
        size: 14
        travel: 10
        visible: root.charging
    }

    Label {
        id: name

        anchors.left: ring.right
        anchors.leftMargin: Tokens.spacingSmall
        anchors.verticalCenter: ring.verticalCenter
        visible: root.variant === "name" && root.online
        width: Math.min(implicitWidth, 84)
        text: root.fixture ? root.fixture.name : Status.wifiNetwork?.name ?? ""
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
