import QtQuick
import qs.core
import qs.services
import qs.widgets

SystemTile {
    id: root

    icon: "󰄧"
    iconColor: Theme.accent
    pulseKey: root.sources.length

    readonly property var sources: ["claude", "codex", "opencode-go"].map(id => ({ id: id, used: Usage.windowUsed(id, "five_hour") })).filter(entry => Usage.hasTokens(entry.id) || entry.used > 0)

    component Bar: Column {
        id: bar

        property string source: ""
        property real used: 0

        width: parent ? parent.width : 0
        spacing: 2

        Row {
            width: parent.width

            Label { text: Usage.sourceName(bar.source); color: Theme.textDim; font.pixelSize: Tokens.fontMicro; font.weight: Font.DemiBold }
            Item { width: parent.width - 74; height: 1 }
            Label { text: Math.round(bar.used * 100) + "%"; font.pixelSize: Tokens.fontMicro; font.weight: Font.DemiBold }
        }

        Rectangle {
            width: parent.width
            height: 4
            radius: 2
            color: Theme.faint

            Rectangle {
                width: parent.width * Math.min(1, bar.used)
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
            width: parent.width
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
                text: root.sources.length > 0 ? root.sources[0].id : "Limits"
                font.pixelSize: Tokens.fontBody
                font.weight: Font.DemiBold
            }

            Label {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.tileSize === "2x1" && root.sources.length > 0
                text: Math.round(root.sources[0].used * 100) + "%"
                color: Theme.textDim
                font.pixelSize: Tokens.fontCaption
            }
        }

        Repeater {
            model: root.large ? root.sources.slice(0, 2) : []

            Bar {
                required property var modelData

                source: modelData.id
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
