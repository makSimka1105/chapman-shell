import QtQuick
import qs.core
import qs.services
import qs.widgets

Row {
    id: root

    property var items: []
    property string current
    property string key: "tile"

    signal picked(string id)

    spacing: Tokens.spacingMedium

    function fillOf(id) {
        if (id === "outline")
            return "transparent";
        if (id === "tinted")
            return Theme.cardTint;
        return Theme.cardRaised;
    }

    Repeater {
        model: root.items

        Column {
            id: tile

            required property var modelData
            readonly property bool chosen: modelData.id === root.current

            width: Tokens.settingsTileWidth
            spacing: Tokens.spacingSmall

            Rectangle {
                objectName: root.key + "-" + tile.modelData.id
                width: parent.width
                height: Tokens.settingsTilePreviewHeight
                radius: Tokens.radiusMedia
                color: "transparent"
                border.width: tile.chosen ? 2 : 1
                border.color: tile.chosen ? Theme.accent : Theme.faint

                Behavior on border.color {
                    ColorAnimation {
                        duration: Tokens.durationFast
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.picked(tile.modelData.id)
                }

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 3
                    radius: Tokens.radiusMedia - 2
                    color: Theme.body

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: Tokens.spacingMid
                        radius: Tokens.radiusChip
                        color: root.fillOf(tile.modelData.id)
                        border.width: tile.modelData.id === "outline" ? 1 : 0
                        border.color: Theme.faint

                        Column {
                            anchors.fill: parent
                            anchors.margins: Tokens.spacingSmall
                            spacing: Tokens.spacingSmall

                            Repeater {
                                model: [0.62, 0.44, 0.52]

                                Rectangle {
                                    required property real modelData

                                    width: parent.width * modelData
                                    height: 3
                                    radius: height / 2
                                    color: Theme.textDim
                                }
                            }
                        }
                    }
                }
            }

            Label {
                objectName: "tile-caption-" + root.key + "-" + tile.modelData.id
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: tile.modelData.label
                elide: Text.ElideRight
                font.pixelSize: Tokens.fontBody
                color: tile.chosen ? Theme.text : Theme.textDim
            }
        }
    }
}