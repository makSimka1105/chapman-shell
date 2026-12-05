import qs.core
import qs.services
import qs.modules.home
import qs.modules.usage

HomeTile {
    id: root

    property string moduleId: ""
    property var moduleData: ({})
    property string variant: ""
    readonly property real demoShare: variant === "" ? 0 : demoUsed(variant)

    signal pageRequested(string page)

    UsageDemo {
        id: fixtures
    }

    function demoState(name) {
        return fixtures.fixture(name);
    }

    function demoUsed(name) {
        const codex = fixtures.fixture(name).sources.find(item => item.kind === "subscription");
        return codex && codex.live.windows.length > 0 ? codex.live.windows[0].used : 0;
    }

    glyph: "󰄀"
    caption: root.demoShare > 0 ? Math.round(root.demoShare * 100) + "%" : "Limits"
    glyphColor: root.demoShare > 0.85 ? Theme.warning : Theme.textDim
    captionColor: root.demoShare > 0.85 ? Theme.warning : Theme.textDim
    onClicked: pageRequested("usage")
}