import QtQuick
import qs.core
import qs.services
import qs.widgets

Column {
    id: root

    required property var group

    SettingsSurface {
        id: surface
    }

    spacing: Tokens.settingsGroupGap

    Rectangle {
        id: card

        readonly property string name: root.group.key ?? root.group.title ?? ""

        objectName: "card-" + name
        width: root.width
        height: body.height + 2 * Tokens.spacingCompact
        radius: Tokens.radiusCard
        color: surface.card
        border.width: surface.borderWidth
        border.color: surface.border

        Column {
            id: body

            y: Tokens.spacingCompact
            width: parent.width

            Label {
                objectName: "card-title-" + card.name
                x: Tokens.marginRow
                width: parent.width - 2 * Tokens.marginRow
                height: visible ? implicitHeight + Tokens.spacingCompact : 0
                text: root.group.title ?? ""
                visible: text !== ""
                font.pixelSize: Tokens.fontCaption
                font.weight: Font.DemiBold
                color: Theme.textDim
            }

            Repeater {
                model: root.group.rows

                Column {
                    id: entry

                    required property var modelData
                    required property int index

                    width: body.width

                    Rectangle {
                        x: Tokens.marginRow
                        width: parent.width - 2 * Tokens.marginRow
                        height: 1
                        color: Theme.faint
                        visible: entry.index > 0
                    }

                    SettingsRow {
                        width: parent.width
                        row: entry.modelData
                    }
                }
            }
        }
    }
}
