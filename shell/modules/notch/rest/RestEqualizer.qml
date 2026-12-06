import QtQuick
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    property string variant
    property var fixture: null
    readonly property bool present: root.fixture !== null || (IslandConfig.data.behavior.mediaInRest && Media.active)

    implicitWidth: equalizer.width
    implicitHeight: equalizer.height

    Equalizer {
        id: equalizer
        anchors.centerIn: parent
        active: root.fixture ? root.fixture.playing : Media.playing
    }
}
