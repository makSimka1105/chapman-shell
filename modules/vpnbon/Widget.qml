import QtQuick
import "."

Item {
    id: root

    property string moduleId: ""
    property var moduleData: ({})
    property string tileSize: "1x1"

    Loader {
        anchors.fill: parent
        sourceComponent: root.tileSize === "2x2" ? square : root.tileSize === "2x1" ? wide : icon
    }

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
}