import QtQuick
import qs.core
import qs.services
import qs.widgets

Label {
    property string variant
    property var fixture: null
    readonly property bool present: root.fixture !== null || (IslandConfig.data.behavior.mediaInRest && Media.active)

    width: Math.min(implicitWidth, 140)
    text: root.fixture ? root.fixture.title : Media.title
    color: Theme.textDim
    elide: Text.ElideRight
    font.pixelSize: Tokens.fontBody
}
