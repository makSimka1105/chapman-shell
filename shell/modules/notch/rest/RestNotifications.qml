import QtQuick
import qs.core
import qs.services
import qs.widgets

Row {
    id: root

    property string variant
    property var fixture: null
    readonly property bool present: true
    readonly property int count: root.fixture ? root.fixture.count : Notifications.history.length
    readonly property bool dnd: root.fixture ? root.fixture.dnd : Notifications.dnd

    spacing: Tokens.spacingSnug

    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        text: root.dnd ? "󰂛" : "󰂚"
        color: root.count > 0 ? Theme.accent : Theme.faint
        font.pixelSize: Tokens.fontHeading
    }

    Label {
        visible: root.count > 0
        anchors.verticalCenter: parent.verticalCenter
        text: root.count
        color: Theme.accent
        font.pixelSize: Tokens.fontBody
        font.weight: Font.DemiBold
    }
}
