import QtQuick
import qs.core
import qs.services
import qs.widgets

Label {
    property string variant
    property var fixture: null
    readonly property bool present: Compositor.supportsLayout

    text: root.fixture ? root.fixture.code : Compositor.layoutCode
    color: Theme.textDim
    font.pixelSize: Tokens.fontMedium
    font.weight: Font.DemiBold
}
