import QtQuick
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    property string tileSize: "2x2"
    property var fixture: ({})
    property bool interactive: false
    signal sectionRequested(string section)

    Grid {
        id: tiles

        anchors.fill: parent
        anchors.margins: 6
        columns: 2
        rows: (root.fixture.size ?? root.tileSize) === "3x3" ? 3 : 2
        spacing: 4

        Repeater {
            model: (root.fixture.links ?? []).slice(0, tiles.rows * tiles.columns)

            Rectangle {
                id: tile
                required property var modelData

                width: (tiles.width - tiles.spacing) / tiles.columns
                height: (tiles.height - (tiles.rows - 1) * tiles.spacing) / tiles.rows
                radius: Tokens.radiusChip
                color: pointer.containsMouse ? Qt.alpha(Theme.accent, 0.2) : Theme.card

                Column {
                    anchors.centerIn: parent
                    width: parent.width - 4
                    spacing: 2

                    Glyph {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: tile.modelData.glyph
                        color: Theme.accent
                        font.pixelSize: 14
                    }

                    Label {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: tile.modelData.label
                        font.pixelSize: Tokens.fontMicro
                    }
                }

                MouseArea {
                    id: pointer

                    anchors.fill: parent
                    enabled: root.interactive
                    hoverEnabled: enabled
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.sectionRequested(tile.modelData.section)
                }
            }
        }
    }
}
