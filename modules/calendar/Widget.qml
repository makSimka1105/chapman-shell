import QtQuick

Item {
    id: root

    property string tileSize: "1x1"

    Loader {
        anchors.fill: parent
        sourceComponent: root.tileSize === "2x2" ? square : root.tileSize === "2x1" ? wide : icon
    }

    Component {
        id: icon

        Calendar1x1 {}
    }

    Component {
        id: wide

        Calendar2x1 {}
    }

    Component {
        id: square

        Calendar2x2 {}
    }
}
