import QtQuick
import qs.core
import qs.services
import qs.modules.home

HomeTile {
    property string moduleId: ""
    property var moduleData: ({})

    glyph: moduleData.glyph ?? "󰌌"
    caption: Niri.layoutCode
    glyphColor: Theme.textDim
    captionColor: Theme.textDim
    onClicked: {
        if (Niri.layouts.length > 0)
            Spawn.run(["niri", "msg", "action", "switch-layout", String((Niri.layoutIndex + 1) % Niri.layouts.length)]);
    }
}
