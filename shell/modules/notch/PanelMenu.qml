import QtQuick
import qs.core
import qs.services

FocusScope {
    id: root
    required property PanelRegistry panel
    implicitWidth: 280
    implicitHeight: choices.height + 24
    Shortcut {
        sequence: "Escape"
        enabled: root.visible
        onActivated: root.panel.back()
    }

    Column {
        id: choices
        anchors.centerIn: parent
        Repeater {
            model: root.panel.ids
            delegate: Item {
                required property int index
                required property string modelData
                Shortcut {
                    sequence: root.panel.letters[index]
                    enabled: root.visible
                    onActivated: root.panel.open(modelData)
                }
                width: 220
                height: 32
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.panel.letters[index].toUpperCase() + "    " + modelData
                    color: Theme.text
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: root.panel.open(modelData)
                }
            }
        }
    }
}
