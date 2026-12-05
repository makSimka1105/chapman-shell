import QtQuick
import qs.core
import qs.services
import qs.widgets

Rectangle {
    id: root

    property string placeholder
    readonly property alias text: input.text

    signal accepted(string text)
    signal edited(string text)

    function focusSearch() {
        input.forceActiveFocus();
    }

    function clearSearch() {
        input.text = "";
    }

    implicitHeight: 38
    radius: height / 2
    color: Qt.alpha(Theme.text, 0.07)
    border.width: input.activeFocus ? 1 : 0
    border.color: Qt.alpha(Theme.accent, 0.6)

    Glyph {
        id: marker

        anchors.left: parent.left
        anchors.leftMargin: Tokens.marginMedium
        anchors.verticalCenter: parent.verticalCenter
        text: "󰍉"
        font.pixelSize: Tokens.fontSmall
        color: Theme.textDim
    }

    TextInput {
        id: input
        anchors.left: marker.right
        anchors.leftMargin: Tokens.spacingItem
        anchors.right: parent.right
        anchors.rightMargin: Tokens.marginMedium
        anchors.verticalCenter: parent.verticalCenter
        clip: true
        color: Theme.text
        font.family: Theme.font
        font.pixelSize: Tokens.fontBody
        onAccepted: root.accepted(text)
        onTextChanged: root.edited(text)

        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text === ""
            text: root.placeholder
            color: Theme.textDim
            font.pixelSize: Tokens.fontBody
        }
    }
}
