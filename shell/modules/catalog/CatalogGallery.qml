import QtQuick
import qs.core
import qs.services
import qs.widgets

Column {
    id: root

    required property var tiles
    required property real cellWidth
    required property real cellHeight
    required property real gap

    required property real viewportTop
    required property real viewportHeight

    spacing: 18

    readonly property var sections: {
        const result = [];
        for (const tile of root.tiles ?? []) {
            const last = result[result.length - 1];
            if (last !== undefined && last.kind.id === tile.kind.id)
                last.tiles.push(tile);
            else
                result.push({ kind: tile.kind, tiles: [tile] });
        }
        return result;
    }

    Repeater {
        model: root.sections

        CatalogSet {
            required property var modelData

            viewportTop: root.viewportTop - y
            viewportHeight: root.viewportHeight
            width: root.width
            title: modelData.kind.title
            tiles: modelData.tiles
            cellWidth: root.cellWidth
            cellHeight: root.cellHeight
            gap: root.gap
        }
    }
}
