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

                    CatalogSet {
                        width: parent.width
                        title: kindBlock.modelData.title + " · " + kindBlock.modelData.category
                        titleColor: Theme.textDim
                        titlePixelSize: Tokens.fontCaption
                        tiles: {
                            const tiles = [];
                            for (const size of kindBlock.modelData.sizes) {
                                const dims = size.split(":")[0].split("x").map(Number);
                                tiles.push({ kind: kindBlock.modelData, size: size, span: dims[0], rowSpan: dims[1], variant: size.split(":")[1] ?? "", rest: false });
                            }
                            return tiles;
                        }
                        cellWidth: root.cellWidth
                        cellHeight: root.cellHeight
                        gap: root.gap
                        interactive: false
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
