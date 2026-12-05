import QtQuick
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    required property var section
    readonly property real glyphSize: Tokens.settingsHeaderGlyph

    implicitHeight: Math.max(root.glyphSize, text.height)

    Rectangle {
        id: tile

        objectName: "header-glyph"
        width: root.glyphSize
        height: root.glyphSize
        radius: Tokens.radiusChip
        color: Theme.cardTint

        Glyph {
            anchors.centerIn: parent
            text: root.section.glyph
            font.pixelSize: Tokens.fontHeading
            color: Theme.accent
        }
    }

    Column {
        id: text

        anchors.left: tile.right
        anchors.leftMargin: Tokens.marginMedium
        anchors.right: parent.right
        anchors.verticalCenter: tile.verticalCenter
        spacing: Tokens.spacingHairline

        Label {
            objectName: "header-title"
            width: parent.width
            text: root.section.title
            elide: Text.ElideRight
            font.pixelSize: Tokens.fontLarge
            font.weight: Font.DemiBold
        }

        Label {
            objectName: "header-subtitle"
            width: parent.width
            text: root.section.subtitle ?? ""
            visible: text !== ""
            elide: Text.ElideRight
            font.pixelSize: Tokens.fontBody
            color: Theme.textDim
        }
    }
}
