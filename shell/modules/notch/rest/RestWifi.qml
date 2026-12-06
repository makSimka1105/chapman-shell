import QtQuick
import qs.core
import qs.services
import qs.widgets

Row {
    id: root

    property string variant: "icon"
    property var fixture: null
    readonly property bool present: true
    readonly property bool online: root.fixture ? root.fixture.online : Status.wifiNetwork !== null
    readonly property real strength: root.fixture ? root.fixture.strength : Status.wifiStrength

    spacing: Tokens.spacingSmall

    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        text: !root.online ? "󰤭" : root.strength > 0.66 ? "󰤨" : root.strength > 0.33 ? "󰤥" : "󰤢"
        color: root.online ? Theme.accent : Theme.faint
        font.pixelSize: Tokens.fontHeading
    }

    Label {
        visible: root.variant === "name" && root.online
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, 90)
        text: root.fixture ? root.fixture.name : Status.wifiNetwork?.name ?? ""
        color: Theme.textDim
        elide: Text.ElideRight
        font.pixelSize: Tokens.fontBody
    }
}
