import qs.core
import qs.services
import qs.modules.home

HomeTile {
    property string moduleId: ""
    property var moduleData: ({})

    signal pickerToggled(string name)

    glyph: Tiling.glyph
    caption: ({ halves: "Strip", grid: "Grid", tabs: "Tabs", float: "Float" })[Tiling.preset] ?? "Tiling"
    glyphColor: Tiling.preset !== "none" ? Theme.accent : Theme.textDim
    captionColor: Tiling.preset !== "none" ? Theme.text : Theme.textDim
    onClicked: pickerToggled("tiling")
}