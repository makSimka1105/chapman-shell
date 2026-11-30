import qs.core
import qs.services
import qs.modules.home

HomeTile {
    property string moduleId: ""
    property var moduleData: ({})

    glyph: "󰛐"
    caption: "Lid"
    glyphColor: LidOpen.active ? Theme.accent : Theme.textDim
    captionColor: LidOpen.active ? Theme.text : Theme.textDim
    onClicked: LidOpen.toggle()
}