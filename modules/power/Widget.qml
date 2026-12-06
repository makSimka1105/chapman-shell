import QtQuick
import Quickshell.Services.UPower
import qs.core
import qs.services
import qs.modules.home

HomeTile {
    property string moduleId: ""
    property var moduleData: ({})
    property var fixture: null

    readonly property var profiles: root.fixture ? root.fixture.profiles : [
        { profile: PowerProfile.PowerSaver, glyph: "󰌪", tone: "dim" },
        { profile: PowerProfile.Balanced, glyph: "󰾅", tone: "accent" },
        { profile: PowerProfile.Performance, glyph: "󱐋", tone: "warning" }
    ].filter(entry => entry.profile !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile)
    readonly property int currentIndex: root.fixture ? root.fixture.current : Math.max(0, profiles.findIndex(entry => entry.profile === PowerProfiles.profile))
    readonly property var currentProfile: profiles[currentIndex] ?? profiles[0]

    glyph: currentProfile.glyph
    caption: "Power"
    glyphColor: currentProfile.tone === "warning" ? Theme.warning : Theme.accent
    captionColor: Theme.textDim
    onClicked: {
        if (root.fixture)
            return;
        PowerProfiles.profile = profiles[(currentIndex + 1) % profiles.length].profile;
    }
}
