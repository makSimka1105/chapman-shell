import QtQuick
import QtQuick.Layouts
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
    readonly property int columns: fixture ? fixture.columns : Tiling.columns
    readonly property var presets: fixture ? fixture.presets : Tiling.presets
    readonly property var current: presets.find(entry => entry.id === preset)

    signal pickerToggled(string name)

    Loader {
        anchors.fill: parent
        sourceComponent: root.tileSize.endsWith("x1") ? compact : large
    }

    component Chip: Rectangle {
        id: chip
        required property string label
        property bool selected: false
        property bool available: true
        signal clicked
        Layout.fillWidth: true
        Layout.preferredHeight: 18
        radius: Tokens.radiusChip
        color: selected ? Theme.accent : Theme.faint
        Label {
            anchors.centerIn: parent
            text: chip.label
            color: chip.selected ? Theme.onAccent : chip.available ? Theme.text : Theme.textDim
            font.pixelSize: Tokens.fontMicro
        }
        TapHandler {
            enabled: chip.available && !root.fixture
            onTapped: chip.clicked()
        }
    }

    Component {
        id: compact
        HomeTile {
            property string moduleId: root.moduleId
            tileSize: root.tileSize
            bg: root.bg
            glyph: root.current?.glyph ?? "󰕰"
            caption: root.current?.label ?? "Tiling"
            glyphColor: root.current ? Theme.accent : Theme.textDim
            captionColor: root.current ? Theme.text : Theme.textDim
            onClicked: if (!root.fixture) root.pickerToggled("tiling")
        }
    }

    Component {
        id: large
        Rectangle {
            radius: Tokens.radiusRow
            color: root.bg ? Theme.card : "transparent"

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 5
                spacing: 3

                Label {
                    Layout.fillWidth: true
                    text: (root.current?.label ?? "Tiling") + " / " + root.columns + " col"
                    font.pixelSize: Tokens.fontCaption
                    elide: Text.ElideRight
                }
                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    rowSpacing: 2
                    columnSpacing: 2
                    Repeater {
                        model: root.presets
                        Chip {
                            required property var modelData
                            label: modelData.label
                            selected: root.preset === modelData.id
                            available: root.fixture !== null || Tiling.canArrange
                            onClicked: Tiling.apply(modelData.id)
                        }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Chip {
                        label: "Swap"
                        available: root.fixture !== null || (Tiling.canMoveColumn && root.columns > 1)
                        onClicked: Tiling.swap()
                    }
                    Chip {
                        label: "Master"
                        available: root.fixture !== null || Tiling.canMoveColumn
                        onClicked: Tiling.makeMaster()
                    }
                }
            }
        }
    }
}
