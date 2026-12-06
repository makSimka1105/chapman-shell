import QtQuick
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    required property string output
    property string variant: "dots"
    property var fixture: null
    readonly property bool present: Compositor.supportsWorkspaces
    readonly property var items: root.fixture ? root.fixture.items : Compositor.workspacesOn(root.output)

    function hasWindows(entry) {
        if (root.fixture)
            return entry.hasWindows ?? false;
        return Compositor.hasWindows(entry.id);
    }

    implicitWidth: variant === "numbers" ? numbers.width : dots.width
    implicitHeight: variant === "numbers" ? numbers.height : dots.height

    Workspaces {
        id: dots
        visible: root.variant !== "numbers"
        anchors.verticalCenter: parent.verticalCenter
        output: root.output
        items: root.fixture ? root.fixture.items : null
    }

    Row {
        id: numbers
        visible: root.variant === "numbers"
        anchors.verticalCenter: parent.verticalCenter
        spacing: Tokens.spacingItem

        Repeater {
            model: root.variant === "numbers" ? root.items : []

            Label {
                required property var modelData

                text: modelData.idx
                color: modelData.is_active ? Theme.accent : root.hasWindows(modelData) ? Qt.alpha(Theme.accent, 0.45) : Theme.faint
                font.pixelSize: Tokens.fontMedium
                font.weight: Font.DemiBold
            }
        }
    }
}
