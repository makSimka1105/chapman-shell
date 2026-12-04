import QtQuick
import qs.services
import qs.modules.home
import "."

HomeTile {
    property string moduleId: ""
    property var moduleData: ({})

    glyph: Vpnbon.glyph
    caption: Vpnbon.stateWord
    glyphColor: Vpnbon.state === "running" ? Theme.accent : Vpnbon.state === "off" ? Theme.textDim : Theme.warning
    captionColor: Vpnbon.state === "running" ? Theme.text : Theme.textDim
    onClicked: Vpnbon.toggle()

    Component.onCompleted: Vpnbon.reportVariant("1x1", caption)

    Connections {
        target: Vpnbon

        function onStateWordChanged() {
            Vpnbon.reportVariant("1x1", Vpnbon.stateWord);
        }
    }
}