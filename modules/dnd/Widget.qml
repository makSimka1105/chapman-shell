import qs.services
import qs.modules.home

HomeTile {
    property string moduleId: ""
    property var moduleData: ({})

    glyph: Notifications.dnd ? "󰂛" : "󰂚"
    caption: "DND"
    glyphColor: Notifications.dnd ? Theme.accent : Theme.textDim
    captionColor: Notifications.dnd ? Theme.text : Theme.textDim
    onClicked: Notifications.toggleDnd()
}
