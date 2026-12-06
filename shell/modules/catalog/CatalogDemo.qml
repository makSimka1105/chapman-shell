import QtQuick

Item {
    id: root

    default property alias content: box.data

    Item {
        id: box

        anchors.fill: parent
        clip: true
    }
}
