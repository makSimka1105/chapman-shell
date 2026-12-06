import QtQuick
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    property string tileSize: "1x1"
    property var fixture: undefined
    property bool bg: true
    readonly property bool titled: root.tileSize === "2x2" || root.tileSize === "3x3"
    readonly property var bars: root.fixture === undefined ? [] : root.fixture === null ? liveBars() : root.fixture.bars ?? []

    function liveBars() {
        return [
            { label: "codex 5 h", level: Usage.windowUsed("codex", "five_hour"), tone: "accent" },
            { label: "codex 7 d", level: Usage.windowUsed("codex", "seven_day"), tone: "accent" },
            { label: "openrouter", level: Usage.openRouterUsed, tone: "accent" },
            { label: "qwen key", level: -1, tone: "accent" }
        ];
    }

    function textOf(bar) {
        if (bar.level < 0)
            return root.fixture === null ? Usage.gatewayState : "dead";
        return Math.round(bar.level * 100) + "%";
    }

    Rectangle {
        anchors.fill: parent
        radius: Tokens.radiusRow
        color: root.bg ? Theme.card : "transparent"
    }

    Column {
        anchors.fill: parent
        anchors.margins: Tokens.spacingItem
        spacing: Tokens.spacingCompact

        Label {
            visible: root.titled
            width: parent.width
            text: "Limits"
            color: Theme.textDim
            elide: Text.ElideRight
            font.pixelSize: Tokens.fontMicro
            font.weight: Font.DemiBold
        }

        Repeater {
            model: root.bars

            Column {
                required property var modelData

                width: parent.width
                spacing: Tokens.spacingHairline

                Row {
                    width: parent.width

                    Label {
                        width: Math.max(0, parent.width - 30)
                        text: parent.parent.modelData.label
                        color: Theme.textDim
                        elide: Text.ElideRight
                        font.pixelSize: Tokens.fontMicro
                        font.weight: Font.DemiBold
                    }

                    Label {
                        width: parent.width - parent.children[0].width
                        horizontalAlignment: Text.AlignRight
                        text: root.textOf(parent.parent.modelData)
                        color: Theme.textDim
                        elide: Text.ElideRight
                        font.pixelSize: Tokens.fontMicro
                        font.weight: Font.DemiBold
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 6
                    radius: 3
                    color: Theme.faint

                    Rectangle {
                        visible: parent.parent.modelData.level > 0
                        width: parent.width * Math.min(1, Math.max(0, parent.parent.modelData.level))
                        height: parent.height
                        radius: 2.5
                        color: parent.parent.modelData.tone === "warning" ? Theme.warning : Theme.accent
                    }
                }
            }
        }
    }
}
