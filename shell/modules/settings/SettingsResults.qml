import QtQuick
import qs.core
import qs.services
import qs.widgets

Column {
    id: root

    required property var found

    signal openHit(var hit)

    topPadding: Tokens.marginField
    spacing: Tokens.spacingItem

    Label {
        x: Tokens.marginRow
        text: root.found.entries.length === 0 ? "Ничего не найдено" : "Найдено: " + root.found.entries.length
        font.pixelSize: Tokens.fontSmall
        font.weight: Font.DemiBold
        color: Theme.textDim
    }

    Rectangle {
        width: parent.width
        height: results.height
        radius: Tokens.radiusCard
        color: Theme.card
        visible: root.found.entries.length > 0

        Column {
            id: results
            width: parent.width

            Repeater {
                model: root.found.entries

                Item {
                    id: hit

                    required property var modelData
                    required property int index

                    width: results.width
                    height: body.height

                    Rectangle {
                        anchors.fill: parent
                        color: Qt.alpha(Theme.text, 0.05)
                        opacity: hitArea.containsMouse ? 1 : 0
                    }

                    MouseArea {
                        id: hitArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root.openHit(hit.modelData)
                    }

                    Column {
                        id: body
                        width: parent.width

                        Rectangle {
                            x: Tokens.marginRow
                            width: parent.width - 2 * Tokens.marginRow
                            height: 1
                            color: Theme.faint
                            visible: hit.index > 0
                        }

                        Label {
                            x: Tokens.marginRow
                            topPadding: Tokens.spacingSmall
                            text: hit.modelData.sectionTitle
                            font.pixelSize: Tokens.fontCaption
                            color: Theme.textDim
                        }

                        SettingsRow {
                            width: parent.width
                            row: hit.modelData.row
                        }
                    }
                }
            }
        }
    }

    Label {
        x: Tokens.marginRow
        visible: root.found.capped
        text: "Показаны первые " + root.found.entries.length + ", уточните запрос"
        font.pixelSize: Tokens.fontCaption
        color: Theme.textDim
    }
}
