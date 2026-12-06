import QtQuick
import qs.core
import qs.services
import qs.widgets
import qs.modules.home
import "."

HomeTile {
    id: root

    required property var source

    bg: root.source.bg
    glyph: "󰖂"
    caption: root.source.stateWord
    glyphColor: root.source.busy ? "transparent" : tint
    captionColor: root.source.state === "running" ? Theme.text : Theme.textDim
    onClicked: if (!root.source.fixture) Vpnbon.toggle()

    readonly property color tint: root.source.state === "running" ? Theme.accent : root.source.state === "off" ? Theme.textDim : Theme.warning

    Column {
        anchors.centerIn: parent
        spacing: Tokens.spacingHairline

        Indicator {
            id: spinner

            anchors.horizontalCenter: parent.horizontalCenter
            color: root.tint
            running: root.source.busy

            onPhaseChanged: if (!root.source.fixture) Vpnbon.reportIndicator("1x1", phase)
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
        if (root.source.fixture)
            return;
        Vpnbon.reportVariant("1x1", caption);
        Vpnbon.reportIndicator("1x1", spinner.phase);
    }

    Connections {
        target: Vpnbon

        function onStateWordChanged() {
            if (!root.source.fixture)
                Vpnbon.reportVariant("1x1", Vpnbon.stateWord);
        }
    }
}
