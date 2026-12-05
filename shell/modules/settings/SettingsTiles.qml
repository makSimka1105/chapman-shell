import QtQuick
import qs.core
import qs.services
import qs.widgets

Row {
    id: root

    property var items: []
    property string current
    property string preview: "mode"
    property string key: "tile"

    signal picked(string id)

    spacing: Tokens.spacingMedium

    function paneColors(id) {
        if (id === "dark")
            return ({ page: "#1c1c1e", card: "#2e2e30", line: "#48484a" });
        if (id === "auto")
            return ({ page: "#1c1c1e", card: "#2e2e30", line: "#48484a" });
        return ({ page: "#eeedf0", card: "#ffffff", line: "#d6d5da" });
    }

    function surfaceColors(id) {
        if (id === "outline")
            return ({ fill: "transparent", border: Theme.faint });
        if (id === "tinted")
            return ({ fill: Qt.alpha(Theme.accent, 0.12), border: "transparent" });
        return ({ fill: Qt.alpha(Theme.text, 0.07), border: "transparent" });
    }

    Repeater {
        model: root.items

        Column {
            id: tile

            required property var modelData
            readonly property bool chosen: modelData.id === root.current
            readonly property var pane: root.paneColors(modelData.id)
            readonly property var surface: root.surfaceColors(modelData.id)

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
                    anchors.margins: 2 + 1
                    radius: Tokens.radiusMedia - 2
                    color: Theme.body
                    clip: true

                    Item {
                        anchors.fill: parent
                        visible: root.preview === "mode"

                        Rectangle {
                            anchors.fill: parent
                            color: tile.pane.page
                        }

                        Rectangle {
                            x: Tokens.spacingMid
                            y: Tokens.spacingMid
                            width: 26
                            height: parent.height - 2 * Tokens.spacingMid
                            radius: Tokens.radiusThin
                            color: Qt.alpha(Theme.text, 0.10)
                        }

                        Column {
                            x: Tokens.spacingMid + 26 + Tokens.spacingSmall
                            y: Tokens.spacingMid
                            width: parent.width - x - Tokens.spacingMid
                            spacing: Tokens.spacingSnug

                            Repeater {
                                model: [1.0, 0.72]

                                Rectangle {
                                    required property real modelData

                                    width: parent.width
                                    height: (parent.parent.height - 2 * Tokens.spacingMid - Tokens.spacingSnug) / 2
                                    radius: Tokens.radiusThin
                                    color: tile.pane.card
                                    border.width: 1
                                    border.color: tile.pane.line

                                    Item {
                                        anchors.fill: parent
                                        anchors.margins: Tokens.spacingCompact

                                        Rectangle {
                                            width: parent.width * 0.55
                                            height: 3
                                            radius: height / 2
                                            color: tile.pane.line
                                        }

                                        Rectangle {
                                            y: 7
                                            width: parent.width * modelData * 0.5
                                            height: 3
                                            radius: height / 2
                                            color: Qt.alpha(tile.pane.line, 0.6)
                                        }
                                    }
                                }
                            }
                        }

                        Rectangle {
                            visible: tile.modelData.id === "auto"
                            x: parent.width / 2
                            width: parent.width / 2
                            height: parent.height
                            color: "#eeedf0"

                            Rectangle {
                                x: Tokens.spacingMid
                                y: Tokens.spacingMid
                                width: 26
                                height: parent.height - 2 * Tokens.spacingMid
                                radius: Tokens.radiusThin
                                color: Qt.alpha(Theme.text, 0.10)
                            }

                            Rectangle {
                                x: Tokens.spacingMid + 26 + Tokens.spacingSmall
                                y: Tokens.spacingMid
                                width: parent.width - x - Tokens.spacingMid
                                height: (parent.height - 2 * Tokens.spacingMid - Tokens.spacingSnug) / 2
                                radius: Tokens.radiusThin
                                color: "#ffffff"
                                border.width: 1
                                border.color: "#d6d5da"

                                Rectangle {
                                    x: Tokens.spacingCompact
                                    y: Tokens.spacingCompact
                                    width: parent.width * 0.55
                                    height: 3
                                    radius: height / 2
                                    color: "#d6d5da"
                                }
                            }
                        }
                    }

                    Item {
                        anchors.fill: parent
                        visible: root.preview === "surface"

                        Rectangle {
                            anchors.fill: parent
                            color: Theme.body
                        }

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: Tokens.spacingMid
                            radius: Tokens.radiusChip
                            color: tile.surface.fill
                            border.width: tile.modelData.id === "outline" ? 1 : 0
                            border.color: tile.surface.border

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
            }

            Label {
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
