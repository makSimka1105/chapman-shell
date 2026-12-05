import QtQuick
import qs.core
import qs.services
import qs.widgets

SystemTile {
    id: root

    readonly property var sources: [
        { id: "codex", label: "codex 5 h", used: Usage.windowUsed("codex", "five_hour") },
        { id: "codex", label: "codex 7 d", used: Usage.windowUsed("codex", "seven_day") },
        { id: "openrouter", label: "openrouter cycle", used: Usage.openRouterUsed },
        { id: "qwen-token-plan", label: "qwen key", used: -1 }
    ]

    icon: "󰄧"
    iconColor: Theme.accent
    pulseKey: root.sources.length
    value: root.sources.length > 0 ? root.figure(root.sources[0]) : ""

    function figure(entry) {
        return entry.used < 0 ? Usage.gatewayState : Math.round(entry.used * 100) + "%";
    }

    component Bar: Column {
        id: bar

        property string source: ""
        property string label: ""
        property real used: 0

        width: parent ? parent.width : 0
        spacing: 2

        Row {
            width: parent.width

            Label { text: bar.label; color: Theme.textDim; font.pixelSize: Tokens.fontMicro; font.weight: Font.DemiBold }
            Item { width: parent.width - 96; height: 1 }
            Label { text: bar.used < 0 ? Usage.gatewayState : Math.round(bar.used * 100) + "%"; color: bar.used > 0.85 ? Theme.warning : Theme.text; font.pixelSize: Tokens.fontMicro; font.weight: Font.DemiBold }
        }

        Rectangle {
            visible: bar.used >= 0
            width: parent.width
            height: 4
            radius: 2
            color: Theme.faint

            Rectangle {
                width: parent.width * Math.min(1, Math.max(0, bar.used))
                height: parent.height
                radius: 2
                color: bar.used > 0.85 ? Theme.warning : Usage.sourceColor(bar.source)
            }
        }
    }

    Column {
        anchors.fill: parent
        spacing: Tokens.spacingCompact

        Row {
            width: root.value !== "" ? Math.max(24, parent.width - 32) : parent.width
            spacing: Tokens.spacingSmall

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                text: "󰄧"
                color: Theme.accent
                font.pixelSize: root.compact ? Tokens.fontIcon : Tokens.fontSubtitle
            }

            Label {
                anchors.verticalCenter: parent.verticalCenter
                visible: !root.compact
                width: parent.width - 22
                elide: Text.ElideRight
                text: root.sources.length > 0 ? Usage.sourceName(root.sources[0].id) : "Limits"
                font.pixelSize: Tokens.fontBody
                font.weight: Font.DemiBold
            }
        }

        Repeater {
            model: root.large ? root.sources : []

            Bar {
                required property var modelData

                source: modelData.id
                label: modelData.label
                used: modelData.used
            }
        }

        Label {
            width: parent.width
            visible: root.large
            text: Usage.sinceLabel
            color: Theme.textDim
            elide: Text.ElideRight
            font.pixelSize: Tokens.fontMicro
        }
    }
}