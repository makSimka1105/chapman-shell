import QtQuick
import qs.core
import qs.services
import qs.widgets
import qs.modules.home
import "."

Item {
    id: root

    property string moduleId: ""
    property var moduleData: ({})
    property var fixture: null
    property bool bg: true
    readonly property var status: root.fixture ?? Ipad

    readonly property real cellWidth: IslandConfig.data.home.cell?.width ?? 58
    readonly property real cellHeight: IslandConfig.data.home.cell?.height ?? 46
    readonly property real cellGap: IslandConfig.data.home.gap ?? 8
    readonly property int columns: Math.max(1, Math.round((width + cellGap) / (cellWidth + cellGap)))
    readonly property int rows: Math.max(1, Math.round((height + cellGap) / (cellHeight + cellGap)))
    readonly property bool large: columns >= 2 && rows >= 2
    readonly property string sizeName: columns >= 3 && rows >= 3 ? "3x3" : "2x2"
    readonly property color tint: !root.status.known ? Theme.textDim : root.status.connected ? Theme.accent : root.status.outputOn ? Theme.warning : Theme.textDim

    function report() {
        if (root.fixture)
            return;
        Ipad.reportVariant(sizeName, Ipad.stateWord + " sunshine " + Ipad.sunshineWord);
        Ipad.reportIndicator(sizeName, Ipad.busy ? 1 : -1);
    }

    onSizeNameChanged: report()
    onLargeChanged: report()

    Connections {
        target: root.fixture ? null : Ipad

        function onStateWordChanged() {
            root.report();
        }

        function onSunshineWordChanged() {
            root.report();
        }

        function onBusyChanged() {
            root.report();
        }
    }

    Loader {
        anchors.fill: parent
        sourceComponent: root.large ? large : compact
    }

    Component {
        id: compact

        HomeTile {
            property string moduleId: root.moduleId

            tileSize: "1x1"
            bg: root.bg
            glyph: "󰍺"
            caption: "iPad"
            glyphColor: root.tint
            captionColor: root.status.connected ? Theme.text : Theme.textDim
            onClicked: if (!root.fixture) Ipad.toggle()
        }
    }

    Component {
        id: large

        Rectangle {
            radius: Tokens.radiusRow
            color: root.bg ? Theme.card : "transparent"

            Column {
                anchors.fill: parent
                anchors.margins: Tokens.spacingItem
                spacing: Tokens.spacingHairline

                Item {
                    id: header

                    width: parent.width
                    height: Tokens.fontCaption + Tokens.spacingHairline

                    Glyph {
                        id: mark

                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰍺"
                        color: root.tint
                        font.pixelSize: Tokens.fontCaption
                    }

                    Label {
                        anchors.left: mark.right
                        anchors.leftMargin: Tokens.spacingTight
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.status.stateWord
                        color: root.tint
                        elide: Text.ElideRight
                        font.pixelSize: Tokens.fontCaption
                        font.weight: Font.DemiBold
                    }
                }

                Label {
                    width: parent.width
                    text: "Sunshine " + root.status.sunshineWord
                    color: Theme.textDim
                    elide: Text.ElideRight
                    font.pixelSize: Tokens.fontMicro
                }

                Label {
                    width: parent.width
                    visible: root.status.known && root.status.outputOn
                    text: root.status.outputText
                    color: Theme.textDim
                    elide: Text.ElideRight
                    font.pixelSize: Tokens.fontMicro
                }

                Label {
                    width: parent.width
                    visible: root.rows >= 3
                    text: "Latency, battery: not in the ipad CLI"
                    color: Theme.faint
                    elide: Text.ElideRight
                    font.pixelSize: Tokens.fontMicro
                }

                Row {
                    width: parent.width
                    height: Tokens.fontHeading

                    Rectangle {
                        width: (parent.width - parent.spacing) / 2
                        height: parent.height
                        radius: Tokens.radiusChip
                        color: root.status.connected ? Theme.accent : Theme.fill

                        Label {
                            anchors.centerIn: parent
                            text: root.status.connected ? "Disconnect" : "Connect"
                            color: root.status.connected ? Theme.onAccent : Theme.onFill
                            font.pixelSize: Tokens.fontMicro
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: !root.status.busy && !root.fixture
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Ipad.toggle()
                        }
                    }

                    Rectangle {
                        width: (parent.width - parent.spacing) / 2
                        height: parent.height
                        radius: Tokens.radiusChip
                        color: Theme.faint

                        Label {
                            anchors.centerIn: parent
                            text: root.status.busy ? "Working" : "Reconnect"
                            color: Theme.text
                            font.pixelSize: Tokens.fontMicro
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: !root.status.busy && !root.fixture
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Ipad.reconnect()
                        }
                    }
                }
            }
        }
    }
}
