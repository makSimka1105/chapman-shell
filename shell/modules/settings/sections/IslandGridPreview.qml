import QtQuick
import qs.core
import qs.services
import qs.widgets
import qs.widgets.grid

Item {
    id: previewRoot

    readonly property real fitScale: width > 0 ? Math.min(1, width / preview.implicitWidth) : 1

    implicitHeight: preview.implicitHeight * fitScale + 12 + (blockLabel.visible ? blockLabel.implicitHeight + 4 : 0)

    Label {
        id: blockLabel

        anchors.top: parent.top
        anchors.topMargin: preview.implicitHeight * previewRoot.fitScale + 12
        anchors.horizontalCenter: parent.horizontalCenter
        visible: IslandConfig.layoutBlockReason !== ""
        text: IslandConfig.layoutBlockReason
        color: Theme.warning
        font.pixelSize: Tokens.fontCaption
        font.weight: Font.DemiBold
    }

    Item {
        y: 6
        anchors.horizontalCenter: parent.horizontalCenter
        width: preview.implicitWidth * previewRoot.fitScale
        height: preview.implicitHeight * previewRoot.fitScale

        EditableGrid {
            id: preview

            transform: Scale {
                xScale: previewRoot.fitScale
                yScale: previewRoot.fitScale
            }
            editMode: true
            sourceItems: IslandConfig.homeItems
            delegate: previewTile
            commitHandler: items => IslandConfig.saveLayout(IslandConfig.layout.withItems(items))
            onRemoveRequested: index => { preview.fadeOut(index); IslandConfig.saveLayout(IslandConfig.layout.withItems(IslandConfig.homeItems.filter((item, i) => i !== index))); }
        }
    }

    Component {
        id: previewTile

        Rectangle {
            property var tileData: ({ id: "", span: 1, rowSpan: 1 })

            radius: Tokens.radiusRow
            color: Theme.card

            Label {
                anchors.centerIn: parent
                width: parent.width - Tokens.spacingItem
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: previewRoot.tileName(parent.tileData.id)
                color: Theme.textDim
                font.pixelSize: Tokens.fontCaption
            }
        }
    }

    function tileName(id) {
        return WidgetCatalog.find(id)?.title ?? id;
    }
}