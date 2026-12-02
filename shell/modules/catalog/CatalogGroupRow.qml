import QtQuick
import qs.core
import qs.services
import qs.widgets

Item {
    id: row

    required property string name
    property bool chosen
    property string glyph

    signal clicked

    width: parent ? parent.width : 0
    height: 34

    Rectangle {
        anchors.fill: parent
        radius: Tokens.radiusRow
        color: row.chosen ? Qt.alpha(Theme.accent, 0.18) : hover.hovered ? Theme.faint : "transparent"
    }

    Glyph {
        id: icon
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        text: row.glyph
        color: row.chosen ? Theme.accent : Theme.textDim
        font.pixelSize: Tokens.fontBody
    }

    Label {
        anchors.left: icon.right
        anchors.leftMargin: 8
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        text: row.name
        elide: Text.ElideRight
        color: row.chosen ? Theme.text : Theme.textDim
        font.pixelSize: Tokens.fontBody
        font.weight: row.chosen ? Font.DemiBold : Font.Normal
    }

    HoverHandler {
        id: hover
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: row.clicked()
    }
}
