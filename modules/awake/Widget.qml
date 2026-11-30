import qs.services
import qs.modules.home

HomeTile {
    property string moduleId: ""
    property var moduleData: ({})

    glyph: "󰅶"
    caption: "Awake"
    glyphColor: KeepAwake.active ? Theme.accent : Theme.textDim
    captionColor: KeepAwake.active ? Theme.text : Theme.textDim
    onClicked: KeepAwake.toggle()
}
