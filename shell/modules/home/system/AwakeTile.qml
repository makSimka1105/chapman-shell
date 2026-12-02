import QtQuick
import qs.core
import qs.services
import qs.widgets

SystemTile {
    id: root

    icon: "󰅶"
    iconColor: KeepAwake.active ? Theme.accent : Theme.textDim
    pulseKey: KeepAwake.active
    value: KeepAwake.active ? (root.chosen > 0 ? root.chosen + "m" : "on") : "off"

    readonly property var durations: [30, 60, 120, 0]
    readonly property int chosen: Settings.get("awake.minutes") ?? 60

    Column {
        anchors.fill: parent
        spacing: Tokens.spacingCompact

        Row {
            width: root.value !== "" ? Math.max(24, parent.width - 32) : parent.width
            spacing: Tokens.spacingSmall

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                text: "󰅶"
                color: KeepAwake.active ? Theme.accent : Theme.textDim
                font.pixelSize: root.compact ? Tokens.fontIcon : Tokens.fontSubtitle
            }

            Label {
                anchors.verticalCenter: parent.verticalCenter
                visible: !root.compact
                width: parent.width - 22
                elide: Text.ElideRight
                text: KeepAwake.active ? "Awake" : "Sleeps"
                color: KeepAwake.active ? Theme.text : Theme.textDim
                font.pixelSize: Tokens.fontBody
                font.weight: Font.DemiBold
            }
        }


        Row {
            visible: root.large
            width: parent.width
            spacing: Tokens.spacingTight

            Repeater {
                model: root.durations

                Rectangle {
                    required property var modelData

                    width: (parent.width - 3 * parent.spacing) / 4
                    height: 22
                    radius: 11
                    color: root.chosen === modelData ? Theme.accent : Theme.fill

                    Label {
                        anchors.centerIn: parent
                        width: parent.width - 2
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: modelData === 0 ? "∞" : (modelData >= 60 ? modelData / 60 + "h" : modelData + "m")
                        color: root.chosen === modelData ? Theme.onAccent : Theme.onFill
                        font.pixelSize: Tokens.fontMicro
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Settings.set("awake.minutes", modelData);
                            if (!KeepAwake.active)
                                KeepAwake.toggle();
                        }
                    }
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        z: -1
        enabled: !root.large
        cursorShape: Qt.PointingHandCursor
        onClicked: KeepAwake.toggle()
    }
}
