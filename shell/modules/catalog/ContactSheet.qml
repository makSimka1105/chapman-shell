import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import qs.core
import qs.services
import qs.widgets

FloatingWindow {
    id: root

    property string filter: ""

    readonly property var kinds: WidgetCatalog.kinds.filter(entry => (entry.sizes.length > 0 || entry.restVariant.length > 0) && (root.filter === "" || entry.category === root.filter || entry.id === root.filter))
    readonly property real cellWidth: IslandConfig.data.home.cell?.width ?? 58
    readonly property real cellHeight: IslandConfig.data.home.cell?.height ?? 46
    readonly property real gap: IslandConfig.data.home.gap

    title: "chapman-contact-sheet"
    implicitWidth: 1180
    implicitHeight: 720
    color: Theme.body
    visible: false

    function show(target, offset) {
        filter = target ?? "";
        visible = false;
        visible = true;
        Qt.callLater(() => view.contentY = Math.max(0, offset ?? 0));
    }

    Flickable {
        id: view

        anchors.fill: parent
        anchors.margins: Tokens.marginWide
        contentWidth: width
        contentHeight: sheet.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Controls.ScrollBar.vertical: Controls.ScrollBar {}

        Column {
            id: sheet

            width: parent.width
            spacing: Tokens.marginLarge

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

                    function tallest(sizes) {
                        let best = 0;
                        for (const size of sizes) {
                            const dims = size.split(":")[0].split("x").map(Number);
                            best = Math.max(best, dims[1] * (root.cellHeight + root.gap) - root.gap);
                        }
                        return best;
                    }

                    Row {
                        id: sizesRow

                        spacing: 12
                        height: kindBlock.tallest(kindBlock.modelData.sizes)

                        Repeater {
                            model: kindBlock.modelData.sizes

                            Item {
                                required property var modelData

                                readonly property var dims: modelData.split(":")[0].split("x").map(Number)

                                width: dims[0] * (root.cellWidth + root.gap) - root.gap
                                height: sizesRow.height

                                CatalogPreview {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.dims[0] * (root.cellWidth + root.gap) - root.gap
                                    height: parent.dims[1] * (root.cellHeight + root.gap) - root.gap
                                    item: ({ kind: kindBlock.modelData, size: modelData, span: parent.dims[0], rowSpan: parent.dims[1], variant: modelData.split(":")[1] ?? "", rest: false })
                                    interactive: false
                                }
                            }
                        }
                    }

                    Row {
                        visible: kindBlock.modelData.restVariant.length > 0
                        spacing: 12

                        Repeater {
                            model: kindBlock.modelData.restVariant

                            CatalogPreview {
                                required property var modelData
                                item: ({ kind: kindBlock.modelData, size: "1x1", span: 1, rowSpan: 1, variant: modelData, rest: true })
                                interactive: false
                            }
                        }
                    }
                }
            }
        }
    }
}
