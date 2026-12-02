import QtQuick
import qs.core
import qs.services
import qs.widgets

SystemTile {
    id: root

    icon: Tiling.glyph
    iconColor: Tiling.preset !== "none" ? Theme.accent : Theme.textDim
    pulseKey: Tiling.preset
    value: root.current ? root.current.label : "off"

    readonly property var current: Tiling.presets.find(entry => entry.id === Tiling.preset) ?? null

    component Schema: Item {
        id: schema

        property string preset: ""

        readonly property var cells: ({
                halves: [[0, 0, 0.33, 1], [0.33, 0, 0.34, 1], [0.67, 0, 0.33, 1]],
                grid: [[0, 0, 0.5, 0.5], [0.5, 0, 0.5, 0.5], [0, 0.5, 0.5, 0.5], [0.5, 0.5, 0.5, 0.5]],
                tabs: [[0, 0, 1, 1]],
                float: [[0.15, 0.15, 0.7, 0.7]]
            })[preset] ?? []

        width: Math.max(16,
            Math.max(10, (parent.parent ? parent.parent.width - 3 * parent.spacing : 46)) / 4)
        height: 22

        Repeater {
            model: schema.cells

            Rectangle {
                required property var modelData

                x: modelData[0] * schema.width
                y: modelData[1] * schema.height
                width: modelData[2] * schema.width - 2
                height: modelData[3] * schema.height - 2
                radius: 2
                color: Tiling.preset === schema.preset ? Theme.accent : Theme.faint
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: Tiling.apply(schema.preset)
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
                text: Tiling.glyph
                color: Tiling.preset !== "none" ? Theme.accent : Theme.textDim
                font.pixelSize: root.compact ? Tokens.fontIcon : Tokens.fontSubtitle
            }

            Label {
                anchors.verticalCenter: parent.verticalCenter
                visible: !root.compact
                width: parent.width - 22
                elide: Text.ElideRight
                text: root.current ? root.current.label : "Off"
                color: Tiling.preset !== "none" ? Theme.text : Theme.textDim
                font.pixelSize: Tokens.fontBody
                font.weight: Font.DemiBold
            }
        }

        Row {
            visible: root.large
            width: parent.width
            spacing: Tokens.spacingSmall

            Repeater {
                model: root.large ? Tiling.presets : []

                Schema {
                    required property var modelData

                    preset: modelData.id
                }
            }
        }
    }
}
