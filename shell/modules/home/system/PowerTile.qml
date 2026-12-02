import QtQuick
import Quickshell.Services.UPower
import qs.core
import qs.services
import qs.widgets

SystemTile {
    id: root

    icon: root.current.glyph
    iconColor: PowerProfiles.profile === PowerProfile.Performance ? Theme.warning : Theme.accent
    pulseKey: PowerProfiles.profile
    value: root.current.label

    readonly property var profiles: [
        { profile: PowerProfile.PowerSaver, glyph: "󰌪", label: "Saver" },
        { profile: PowerProfile.Balanced, glyph: "󰾅", label: "Balance" },
        { profile: PowerProfile.Performance, glyph: "󱐋", label: "Perf" }
    ].filter(entry => entry.profile !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile)

    readonly property var current: profiles.find(entry => entry.profile === PowerProfiles.profile) ?? profiles[0]

    Column {
        anchors.fill: parent
        spacing: Tokens.spacingCompact

        Row {
            width: root.value !== "" ? Math.max(24, parent.width - 32) : parent.width
            spacing: Tokens.spacingSmall

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                text: root.current.glyph
                color: PowerProfiles.profile === PowerProfile.Performance ? Theme.warning : Theme.accent
                font.pixelSize: root.compact ? Tokens.fontIcon : Tokens.fontSubtitle
            }

            Label {
                anchors.verticalCenter: parent.verticalCenter
                visible: !root.compact
                width: parent.width - 22
                elide: Text.ElideRight
                text: root.current.label
                font.pixelSize: Tokens.fontBody
                font.weight: Font.DemiBold
            }
        }

        Row {
            visible: root.large
            width: parent.width
            spacing: Tokens.spacingTight

            Repeater {
                model: root.large ? root.profiles : []

                Rectangle {
                    required property var modelData

                    width: Math.max(22, (parent.width - 2 * parent.spacing) / 3)
                    height: 22
                    radius: 8
                    color: PowerProfiles.profile === modelData.profile ? Theme.accent : Theme.fill

                    Row {
                        anchors.centerIn: parent
                        spacing: 2

                        Glyph {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.glyph
                            color: PowerProfiles.profile === modelData.profile ? Theme.onAccent : Theme.onFill
                            font.pixelSize: Tokens.fontCaption
                        }


                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: PowerProfiles.profile = modelData.profile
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
        onClicked: {
            const index = root.profiles.findIndex(entry => entry.profile === PowerProfiles.profile);
            PowerProfiles.profile = root.profiles[(index + 1) % root.profiles.length].profile;
        }
    }
}
