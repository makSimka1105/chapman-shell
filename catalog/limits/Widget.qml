import qs.core
import qs.services
import qs.modules.home

HomeTile {
    property string moduleId: ""
    property var moduleData: ({})

    signal pageRequested(string page)

    glyph: "󰄀"
    caption: "Limits"
    glyphColor: Theme.textDim
    captionColor: Theme.textDim
    onClicked: pageRequested("usage")
}