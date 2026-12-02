import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import qs.core
import qs.services
import qs.widgets

FloatingWindow {
    id: root

    readonly property var kinds: WidgetCatalog.kinds.filter(entry => entry.sizes.length > 0)
    readonly property real cellWidth: IslandConfig.data.home.cell.width
    readonly property real cellHeight: IslandConfig.data.home.cell.height
    readonly property real gap: IslandConfig.data.home.gap

    title: "chapman-contact-sheet"
    implicitWidth: 1180
    implicitHeight: 720
    color: Theme.body
    visible: false

    function show() {
        visible = false;
        visible = true;
    }

    Flickable {
        anchors.fill: parent
        anchors.margins: 12
        contentWidth: width
        contentHeight: sheet.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Controls.ScrollBar.vertical: Controls.ScrollBar {}

        Column {
            id: sheet

            width: parent.width
            spacing: 16

            Repeater {
                model: root.kinds

                Column {
                    id: kindBlock
                    required property var modelData

                    width: sheet.width
                    spacing: 6

                    Label {
                        x: 4
                        text: modelData.title + " · " + modelData.category
                        color: Theme.textDim
                        font.pixelSize: Tokens.fontCaption
                        font.weight: Font.DemiBold
                    }

                    Row {
                        spacing: 12

                        Repeater {
                            model: kindBlock.modelData.sizes

                            Item {
                                required property var modelData

                                readonly property var dims: modelData.split("x").map(Number)

                                width: dims[0] * (root.cellWidth + root.gap) - root.gap
                                height: dims[1] * (root.cellHeight + root.gap) - root.gap

                                CatalogPreview {
                                    anchors.fill: parent
                                    item: ({ kind: kindBlock.modelData, size: modelData, span: dims[0], rowSpan: dims[1], variant: "", rest: false })
                                    interactive: false
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
