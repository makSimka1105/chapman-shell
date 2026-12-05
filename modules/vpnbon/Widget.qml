import QtQuick
import qs.core
import "."

Item {
    id: root

    property string tileSize: "1x1"

    readonly property real cellWidth: IslandConfig.data.home.cell?.width ?? 58
    readonly property real cellHeight: IslandConfig.data.home.cell?.height ?? 46
    readonly property real cellGap: IslandConfig.data.home.gap ?? 8
    readonly property int columns: Math.max(1, Math.round((width + cellGap) / (cellWidth + cellGap)))

    Loader {
        anchors.fill: parent
        sourceComponent: root.columns >= 3 ? cube : root.tileSize === "2x2" ? square : root.tileSize === "2x1" ? wide : icon
    }

    readonly property string state: Vpnbon.state
    readonly property var rows: Vpnbon.rows
    readonly property var variants: Vpnbon.variants
    readonly property real rxRate: Vpnbon.rxRate

    Component {
        id: icon

        Vpn1x1 {}
    }

    Component {
        id: wide

        Vpn2x1 {}
    }

    Component {
        id: square

        Vpn2x2 {}
    }

    Component {
        id: cube

        Vpn3x3 {}
    }
}
