import QtQuick
import QtQuick.Controls as Controls
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    required property var showcase
    required property var gridSections
    required property var restSections
    required property real cellWidth
    required property real cellHeight
    required property real gap
    required property int showcaseColumns

    signal opened(string category)

    readonly property alias offset: page.contentY
    readonly property bool atTop: page.contentY < 40

    function scrollTo(key) {
        const children = content.children;
        for (let index = 0; index < children.length; index++) {
            const child = children[index];
            if (child.sectionKey === key) {
                page.contentY = Math.max(0, child.y - 8);
                return;
            }
        }
    }

        Flickable {
            id: page

            anchors.fill: parent
            contentWidth: width
            contentHeight: content.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Controls.ScrollBar.vertical: Controls.ScrollBar {}

            Column {
                id: content

                width: page.width
                spacing: 22

                Label {
                    x: 4
                    text: "Featured"
                    color: Theme.textDim
                    font.pixelSize: Tokens.fontCaption
                    font.weight: Font.DemiBold
                }

                CatalogShowcase {
                    id: featured
                    viewportTop: page.contentY - y
                    viewportHeight: page.height

                    x: (content.width - width) / 2
                    tiles: root.showcase
                    cellWidth: root.cellWidth
                    cellHeight: root.cellHeight
                    gap: root.gap
                    columns: root.showcaseColumns
                    onOpened: category => root.opened(category)
                }

                Repeater {
                    model: root.gridSections

                    Column {
                        required property var modelData

                        readonly property string sectionKey: "grid:" + modelData.name

                        width: content.width
                        spacing: 10

                        Label {
                            x: 4
                            width: parent.width - 8
                            text: modelData.name
                            color: Theme.accent
                            font.pixelSize: Tokens.fontBody
                            font.weight: Font.DemiBold
                            wrapMode: Text.WordWrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }

                        CatalogGallery {
                            viewportTop: page.contentY - parent.y - y
                            viewportHeight: page.height
                            width: parent.width - 24
                            x: 12
                            tiles: modelData.tiles
                            cellWidth: root.cellWidth
                            cellHeight: root.cellHeight
                            gap: root.gap
                        }
                    }
                }

                Label {
                    id: restHeader

                    readonly property string sectionKey: "rest"

                    x: 4
                    text: "Rest"
                    color: Theme.accent
                    font.pixelSize: Tokens.fontMedium
                    font.weight: Font.DemiBold
                }

                Repeater {
                    model: root.restSections

                    Column {
                        required property var modelData

                        readonly property string sectionKey: "rest:" + modelData.name

                        width: content.width
                        spacing: 10

                        Label {
                            x: 4
                            width: parent.width - 8
                            text: modelData.name
                            color: Theme.textDim
                            font.pixelSize: Tokens.fontBody
                            font.weight: Font.DemiBold
                            wrapMode: Text.WordWrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }

                        CatalogGallery {
                            viewportTop: page.contentY - parent.y - y
                            viewportHeight: page.height
                            width: parent.width - 24
                            x: 12
                            tiles: modelData.tiles
                            cellWidth: root.cellWidth
                            cellHeight: root.cellHeight
                            gap: root.gap
                        }
                    }
                }
            }
        }
    }
