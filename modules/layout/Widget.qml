import QtQuick
import qs.core
import qs.services
import qs.modules.home
import qs.widgets

Item {
    id: root

    property string moduleId: ""
    property var moduleData: ({})

    property string tileSize: "1x1"
    property var fixture: null
    property bool bg: true

    readonly property string preset: fixture ? fixture.preset : Tiling.preset
    readonly property var presets: fixture ? fixture.presets : Tiling.presets
    readonly property var current: presets.find(entry => entry.id === preset) ?? null
    readonly property real cellWidth: IslandConfig.data.home.cell?.width ?? 58
    readonly property real cellGap: IslandConfig.data.home.gap ?? 8
    readonly property int columns: Math.max(1, Math.round((width + cellGap) / (cellWidth + cellGap)))
    readonly property int gridColumns: columns >= 3 ? 3 : 2

    function choose(id) {
        if (fixture)
            fixture.choose(id);
        else
            Tiling.apply(id);
    }

    Loader {
        anchors.fill: parent
        sourceComponent: root.tileSize.endsWith("x1") ? compact : large
    }

    Component {
        id: compact

        HomeTile {
            property string moduleId: root.moduleId

            tileSize: root.tileSize
            bg: root.bg
            glyph: root.moduleData.glyph ?? "󰌌"
            caption: root.fixture ? root.fixture.code : Niri.layoutCode
            glyphColor: Theme.textDim
            captionColor: Theme.textDim
            onClicked: {
                if (root.fixture)
                    return;
                if (Niri.layouts.length > 0)
                    Spawn.run(["niri", "msg", "action", "switch-layout", String((Niri.layoutIndex + 1) % Niri.layouts.length)]);
            }
        }
    }

    Component {
        id: large

        Rectangle {
            radius: Tokens.radiusRow
            color: root.bg ? Theme.card : "transparent"

            Column {
                anchors.fill: parent
                anchors.margins: Tokens.spacingCompact
                spacing: Tokens.spacingHairline

                Label {
                    id: header

                    width: parent.width
                    text: "Layout · " + (root.current?.label ?? "none")
                    color: root.current ? Theme.text : Theme.textDim
                    elide: Text.ElideRight
                    font.pixelSize: Tokens.fontCaption
                }

                Grid {
                    id: grid

                    width: parent.width
                    height: parent.height - header.height - parent.spacing
                    columns: root.gridColumns
                    rowSpacing: Tokens.spacingHairline
                    columnSpacing: Tokens.spacingHairline

                    readonly property int gridRows: Math.ceil(root.presets.length / columns)
                    readonly property real slotWidth: (width - (columns - 1) * columnSpacing) / columns
                    readonly property real slotHeight: (height - (gridRows - 1) * rowSpacing) / gridRows

                    Repeater {
                        model: root.presets

                        Rectangle {
                            id: tile

                            required property var modelData

                            readonly property bool selected: root.preset === modelData.id

                            width: grid.slotWidth
                            height: grid.slotHeight
                            radius: Tokens.radiusChip
                            color: selected ? Theme.accent : Theme.faint

                            Column {
                                anchors.centerIn: parent
                                spacing: 0

                                Glyph {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: tile.modelData.glyph
                                    color: tile.selected ? Theme.onAccent : Theme.text
                                    font.pixelSize: Math.min(Tokens.fontIcon, grid.slotHeight * 0.4)
                                }

                                Label {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: Math.min(implicitWidth, grid.slotWidth - Tokens.spacingSnug)
                                    horizontalAlignment: Text.AlignHCenter
                                    text: tile.modelData.label
                                    color: tile.selected ? Theme.onAccent : Theme.text
                                    elide: Text.ElideRight
                                    font.pixelSize: Tokens.fontMicro
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.choose(tile.modelData.id)
                            }
                        }
                    }
                }
            }
        }
    }
}
