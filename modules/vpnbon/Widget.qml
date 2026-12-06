import QtQuick
import qs.core
import "."

Item {
    id: root

    property string tileSize: "1x1"
    property var fixture: null
    property bool bg: true

    readonly property real cellWidth: IslandConfig.data.home.cell?.width ?? 58
    readonly property real cellHeight: IslandConfig.data.home.cell?.height ?? 46
    readonly property real cellGap: IslandConfig.data.home.gap ?? 8
    readonly property int columns: Math.max(1, Math.round((width + cellGap) / (cellWidth + cellGap)))

    Loader {
        anchors.fill: parent
        sourceComponent: root.columns >= 3 ? cube : root.tileSize === "2x2" ? square : root.tileSize === "2x1" ? wide : icon
    }

    readonly property string state: root.fixture ? root.fixture.state : Vpnbon.state
    readonly property string stateWord: root.fixture ? root.fixture.stateWord : Vpnbon.stateWord
    readonly property string serverLabel: root.fixture ? root.fixture.serverLabel : Vpnbon.serverLabel
    readonly property string exitWord: root.fixture ? root.fixture.exitIp : Vpnbon.exitIp
    readonly property bool busy: root.fixture ? false : Vpnbon.busy
    readonly property bool switching: root.fixture ? false : Vpnbon.switching
    readonly property string hint: root.fixture ? root.fixture.hint : Vpnbon.hint
    readonly property string trafficText: root.fixture ? root.fixture.trafficText : Vpnbon.trafficText
    readonly property var servers: root.fixture ? root.fixture.servers : Vpnbon.servers
    readonly property string current: root.fixture ? root.fixture.current : Vpnbon.current
    readonly property real rxRate: root.fixture ? root.fixture.rxRate : Vpnbon.rxRate
    readonly property real txRate: root.fixture ? root.fixture.txRate : Vpnbon.txRate

    Component {
        id: icon

        Vpn1x1 { source: root }
    }

    Component {
        id: wide

        Vpn2x1 { source: root }
    }

    Component {
        id: square

        Vpn2x2 { source: root }
    }

    Component {
        id: cube

        Vpn3x3 { source: root }
    }
}
