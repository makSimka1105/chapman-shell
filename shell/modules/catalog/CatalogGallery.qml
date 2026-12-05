import QtQuick
import qs.core
import qs.services
import qs.widgets

Column {
    id: root

    required property var tiles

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

        Column {
            required property var modelData

            width: root.width
            spacing: 8

            Label {
                x: 4
                text: modelData.kind.title
                color: Theme.textDim
                font.pixelSize: Tokens.fontBody
                font.weight: Font.DemiBold
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 14

                Repeater {
                    model: parent.parent.modelData.tiles

                    CatalogPreview {
                        required property var modelData

                        anchors.verticalCenter: parent.verticalCenter
                        item: modelData
                    }
                }
            }
        }
    }
}
