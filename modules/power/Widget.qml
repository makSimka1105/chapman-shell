import QtQuick
import Quickshell.Services.UPower
import qs.core
import qs.services
import qs.modules.home

HomeTile {
    property string moduleId: ""
    property var moduleData: ({})

    readonly property var profiles: [
        { profile: PowerProfile.PowerSaver, glyph: "󰌪" },
        { profile: PowerProfile.Balanced, glyph: "󰾅" },
        { profile: PowerProfile.Performance, glyph: "󱐋" }
    ].filter(entry => entry.profile !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile)
    readonly property var currentProfile: profiles.find(entry => entry.profile === PowerProfiles.profile) ?? profiles[0]

    glyph: currentProfile.glyph
    caption: "Power"
    glyphColor: PowerProfiles.profile === PowerProfile.Performance ? Theme.warning : Theme.accent
    captionColor: Theme.textDim
    onClicked: {
        const index = profiles.findIndex(entry => entry.profile === PowerProfiles.profile);
        PowerProfiles.profile = profiles[(index + 1) % profiles.length].profile;
    }
}
