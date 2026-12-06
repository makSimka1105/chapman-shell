import QtQuick
import QtQuick.Layouts
import qs.core
import qs.services
import qs.widgets

Rectangle {
    id: root

    required property string title
    required property string glyph
    required property bool active
    required property int remaining
    required property real progress
    required property string mode
    property int bypassCount: -1
    property bool bg: true
    property bool readOnly: false
    property bool pickingTime: false
    property int hour: 0
    property int minute: 0
    signal toggleRequested
    signal timerRequested(double duration, string mode)

    radius: Tokens.radiusRow
    color: root.bg ? Theme.card : "transparent"

    component Chip: Rectangle {
        id: chip
        required property string label
        property bool selected: false
        signal clicked
        Layout.fillWidth: true
        Layout.preferredHeight: 20
        radius: Tokens.radiusChip
        color: selected ? Theme.accent : Theme.faint
        Label {
            anchors.centerIn: parent
            text: chip.label
            color: chip.selected ? Theme.onAccent : Theme.text
            font.pixelSize: Tokens.fontMicro
        }
        TapHandler {
            enabled: !root.readOnly && chip.enabled
            onTapped: chip.clicked()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 5
        spacing: 3

        RowLayout {
            visible: !root.pickingTime
            Layout.fillHeight: true
            Layout.fillWidth: true
            spacing: 5

            Ring {
                Layout.preferredWidth: Math.min(42, root.height - 58)
                Layout.preferredHeight: width
                thickness: 3
                value: root.active && root.mode === "indefinite" ? 1 : root.progress
                fillColor: Theme.accent
                text: ""
                Glyph {
                    anchors.centerIn: parent
                    text: root.glyph
                    color: root.active ? Theme.accent : Theme.textDim
                    font.pixelSize: Math.min(17, parent.width / 2)
                }
                TapHandler {
                    enabled: !root.readOnly
                    onTapped: root.toggleRequested()
                }
            }

            ColumnLayout {
                spacing: 0
                Label {
                    text: root.title
                    color: Theme.text
                    font.pixelSize: Tokens.fontCaption
                }
                Label {
                    text: root.active ? root.remaining > 0 ? Math.floor(root.remaining / 60) + ":" + String(root.remaining % 60).padStart(2, "0") : "Indefinite" : root.mode === "expired" ? "Expired" : "Off"
                    color: root.active ? Theme.accent : Theme.textDim
                    font.pixelSize: Tokens.fontCaption
                }
                Label {
                    visible: root.active && root.bypassCount >= 0
                    text: root.bypassCount + " bypassed"
                    color: Theme.textDim
                    font.pixelSize: Tokens.fontMicro
                }
            }
        }

        RowLayout {
            visible: !root.pickingTime
            Layout.fillWidth: true
            spacing: 2
            Repeater {
                model: [15, 30, 60, 0]
                Chip {
                    required property int modelData
                    label: modelData ? String(modelData) : "\u221e"
                    selected: root.active && !modelData && root.mode === "indefinite"
                    onClicked: {
                        root.pickingTime = false;
                        root.timerRequested(modelData * 60000, modelData ? "preset" : "indefinite");
                    }
                }
            }
        }

        GridLayout {
            visible: root.pickingTime
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 3
            rowSpacing: 2
            columnSpacing: 3

            Chip { label: "-"; onClicked: root.hour = (root.hour + 23) % 24 }
            Label { text: String(root.hour).padStart(2, "0") + " h"; font.pixelSize: Tokens.fontCaption }
            Chip { label: "+"; onClicked: root.hour = (root.hour + 1) % 24 }
            Chip { label: "-"; onClicked: root.minute = (root.minute + 59) % 60 }
            Label { text: String(root.minute).padStart(2, "0") + " m"; font.pixelSize: Tokens.fontCaption }
            Chip { label: "+"; onClicked: root.minute = (root.minute + 1) % 60 }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 3
            Chip {
                visible: !root.pickingTime
                label: "Until time"
                selected: root.active && root.mode === "until"
                onClicked: {
                    const time = new Date();
                    root.hour = time.getHours();
                    root.minute = time.getMinutes();
                    root.pickingTime = true;
                }
            }
            Chip {
                visible: !root.pickingTime
                label: root.active ? "Off" : "On"
                onClicked: root.toggleRequested()
            }
            Chip {
                visible: root.pickingTime
                label: "Set"
                onClicked: {
                    const now = new Date();
                    const end = new Date(now.getTime());
                    end.setHours(root.hour, root.minute, 0, 0);
                    if (end <= now)
                        end.setDate(end.getDate() + 1);
                    root.timerRequested(end - now, "until");
                    root.pickingTime = false;
                }
            }
            Chip {
                visible: root.pickingTime
                label: "Back"
                onClicked: root.pickingTime = false
            }
        }
    }
}
