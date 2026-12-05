import QtQuick
import qs.core
import qs.services
import qs.widgets
import qs.modules.home
import "."

HomeTile {
    id: root

    glyph: Vpnbon.glyph
    caption: Vpnbon.stateWord
    glyphColor: Vpnbon.busy ? "transparent" : tint
    captionColor: Vpnbon.state === "running" ? Theme.text : Theme.textDim
    onClicked: Vpnbon.toggle()

    readonly property color tint: Vpnbon.state === "running" ? Theme.accent : Vpnbon.state === "off" ? Theme.textDim : Theme.warning

    Column {
        anchors.centerIn: parent
        spacing: Tokens.spacingHairline

        Indicator {
            id: spinner

            anchors.horizontalCenter: parent.horizontalCenter
            color: root.tint
            running: Vpnbon.busy

            onPhaseChanged: Vpnbon.reportIndicator("1x1", phase)
        }

        Label {
            id: captionSlot

            anchors.horizontalCenter: parent.horizontalCenter
            text: root.caption
            opacity: 0
            font.pixelSize: Tokens.fontCaption
            font.weight: Font.DemiBold
        }
    }

    Component.onCompleted: {
        Vpnbon.reportVariant("1x1", caption);
        Vpnbon.reportIndicator("1x1", spinner.phase);
    }

    Connections {
        target: Vpnbon

        function onStateWordChanged() {
            Vpnbon.reportVariant("1x1", Vpnbon.stateWord);
        }
    }
}