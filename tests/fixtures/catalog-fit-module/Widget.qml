import QtQuick
import qs.core
import qs.services
import qs.modules.home
import qs.widgets

Item {
    id: root

    property string moduleId: ""
    property var moduleData: ({})
    property string tileSize: "1x1"
    property var fixture: null
    property bool bg: true

    HomeTile {
        anchors.centerIn: parent
        glyph: "󰀪"
        caption: "Wrap"
        glyphColor: Theme.accent
        captionColor: Theme.text
    }
}
