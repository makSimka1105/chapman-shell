import QtQuick
import qs.core
import qs.services
import qs.widgets
import "../../widgets/grid/GridLayout.js" as GridUtils

Column {
    id: root

    required property string title
    required property var tiles
    required property real cellWidth
    required property real cellHeight
    required property real gap

    property color titleColor: Theme.textDim
    property int titlePixelSize: Tokens.fontBody
    property bool interactive: true

    readonly property var list: root.tiles ?? []
    readonly property int columns: Math.max(1, Math.floor((width + gap) / (cellWidth + gap)))
    readonly property var packed: GridUtils.packCells(list, list.map((entry, index) => index), columns, null)

    spacing: 8

    Label {
        x: 4
        width: parent.width - 8
        text: root.title
        color: root.titleColor
        font.pixelSize: root.titlePixelSize
        font.weight: Font.DemiBold
        wrapMode: Text.WordWrap
        maximumLineCount: 2
        elide: Text.ElideRight
    }

    Item {
        id: pack

        width: parent.width
        implicitHeight: root.packed.rows > 0 ? root.packed.rows * (root.cellHeight + root.gap) - root.gap : 0

        Repeater {
            model: root.list

            CatalogPreview {
                required property var modelData
                required property int index

                readonly property var cell: root.packed.cells[index] ?? null

                x: cell ? cell.col * (root.cellWidth + root.gap) : 0
                y: cell ? cell.row * (root.cellHeight + root.gap) : 0
                reservedWidth: cell ? cell.cols * (root.cellWidth + root.gap) - root.gap : -1
                reservedHeight: cell ? cell.rows * (root.cellHeight + root.gap) - root.gap : -1
                item: modelData
                interactive: root.interactive
            }
        }
    }
}
