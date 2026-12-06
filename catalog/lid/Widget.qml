import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import qs.core
import qs.services
import qs.modules.home
import qs.widgets

Item {
    id: root

    property string moduleId: ""
    property var moduleData: ({})
    property string tileSize: "1x1"
    property var fixture: null
    property bool bg: true
    readonly property bool active: fixture ? fixture.active : LidOpen.active
    readonly property string policy: fixture ? fixture.policy : LidOpen.policy
    readonly property string inhibitor: fixture ? fixture.inhibitor : LidOpen.inhibitor

    Loader {
        anchors.fill: parent
        sourceComponent: root.tileSize.endsWith("x1") ? compact : large
    }

    Component {
        id: compact
        HomeTile {
            property string moduleId: root.moduleId
            tileSize: root.tileSize
            bg: root.bg
            glyph: "󰛐"
            caption: "Lid"
            glyphColor: root.active ? Theme.accent : Theme.textDim
            captionColor: root.active ? Theme.text : Theme.textDim
            onClicked: if (!root.fixture) LidOpen.toggle()
        }
    }

    Component {
        id: large
        Rectangle {
            radius: Tokens.radiusRow
            color: root.bg ? Theme.card : "transparent"

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 5
                spacing: 3

                Label {
                    Layout.fillWidth: true
                    text: "Lid: " + root.policy
                    font.pixelSize: Tokens.fontCaption
                    elide: Text.ElideRight
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Repeater {
                        model: ["suspend", "ignore", "lock"]
                        Rectangle {
                            required property string modelData
                            readonly property bool selected: root.policy === modelData
                            Layout.fillWidth: true
                            Layout.preferredWidth: policyLabel.implicitWidth + 4
                            Layout.preferredHeight: 19
                            color: selected ? Theme.accent : Theme.faint
                            radius: Tokens.radiusChip
                            Label {
                                id: policyLabel
                                anchors.centerIn: parent
                                text: parent.modelData
                                color: parent.selected ? Theme.onAccent : Theme.text
                                font.pixelSize: Tokens.fontMicro
                            }
                        }
                    }
                }
                Label {
                    text: "System policy (read-only)"
                    color: Theme.textDim
                    font.pixelSize: Tokens.fontMicro
                    HoverHandler { id: policyHint }
                    Controls.ToolTip.visible: policyHint.hovered
                    Controls.ToolTip.delay: 400
                    Controls.ToolTip.text: "Policy is declarative system config; switching needs an approved privileged backend."
                }
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 20
                    color: root.active ? Theme.accent : Theme.faint
                    radius: Tokens.radiusChip
                    Label {
                        anchors.centerIn: parent
                        text: root.active ? "Stop ignoring" : "Ignore lid"
                        color: root.active ? Theme.onAccent : Theme.text
                        font.pixelSize: Tokens.fontCaption
                    }
                    TapHandler {
                        enabled: !root.fixture && !LidOpen.switching
                        onTapped: LidOpen.toggle()
                    }
                }
                Label {
                    text: "Inhibitor: " + root.inhibitor
                    color: Theme.textDim
                    font.pixelSize: Tokens.fontMicro
                }
            }
        }
    }
}
