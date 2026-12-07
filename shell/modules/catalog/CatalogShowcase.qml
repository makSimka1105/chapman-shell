import QtQuick
import qs.core
import qs.widgets
import qs.widgets.grid
import "../../widgets/grid/GridLayout.js" as GridUtils

Item {
    id: root

    required property var tiles
    required property real cellWidth
    required property real cellHeight
    property real viewportTop: 0
    property real viewportHeight: -1
    required property real gap
    required property int columns

    signal opened(string category)

    readonly property var list: root.tiles ?? []
    readonly property var packed: GridUtils.packCells(list, list.map((entry, i) => i), Math.max(1, columns), null)

    implicitWidth: columns * cellWidth + Math.max(columns - 1, 0) * gap
    implicitHeight: packed.rows * cellHeight + Math.max(packed.rows - 1, 0) * gap

    Repeater {
        model: root.list

        Loader {
            id: slot

            required property var modelData
            required property int index

            readonly property var cell: root.packed.cells[index] ?? null

            x: cell ? cell.col * (root.cellWidth + root.gap) : 0
            y: cell ? cell.row * (root.cellHeight + root.gap) : 0
            readonly property real tileTop: y
            active: root.viewportHeight < 0 || (tileTop < root.viewportTop + root.viewportHeight && tileTop + (cell?.rows ?? 1) * (root.cellHeight + root.gap) > root.viewportTop)
            asynchronous: root.viewportHeight >= 0
            sourceComponent: CatalogPreview {
                item: slot.modelData
                onClicked: root.opened(slot.modelData.kind.category)
            }
        }
    }
}
