import QtQuick
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    property var fixture: null
    readonly property bool known: root.fixture !== null || Usage.known
    readonly property real cellWidth: (root.width - 2 * Tokens.spacingMedium - 2 * Tokens.spacingItem) / 3
    readonly property real cellHeight: Math.min(36, (root.height - Tokens.spacingRelaxed - 2 * Tokens.spacingItem) / 2)
    readonly property var cells: [
        { key: "codex-5h", label: "CX 5h", source: "codex", window: "five_hour" },
        { key: "codex-7d", label: "CX 7d", source: "codex", window: "seven_day" },
        { key: "openrouter", label: "OR", source: "openrouter", money: true },
        { key: "qwen", label: "QW", source: "qwen-token-plan", gateway: true },
        { key: "" }
    ]

    signal clicked

    width: parent.width
    height: parent.height

    function live(id) {
        if (root.fixture)
            return root.fixture.sources?.[id]?.live ?? ({});
        return Usage.source(id).live ?? ({});
    }

    function colorOf(id) {
        return root.fixture ? Theme.accent : Usage.sourceColor(id);
    }

    function windowOf(id, windowId) {
        return (live(id).windows ?? []).find(entry => entry.id === windowId) ?? ({});
    }

    function ratio(id) {
        const limit = live(id).limit ?? 0;
        return limit > 0 ? (live(id).spend ?? 0) / limit : 0;
    }

    function gatewayText(id) {
        const state = live(id).state;
        return state === "active" ? "active" : state === "dead" ? "dead" : "-";
    }

    function footText(cell) {
        if (cell.window !== undefined) {
            const moment = new Date(root.windowOf(cell.source, cell.window).resets_at ?? 0);
            return isNaN(moment.getTime()) || moment.getTime() <= 0 ? "" : Usage.untilText(moment);
        }
        if (cell.money)
            return "of " + Usage.moneyText(root.live(cell.source).limit ?? 0);
        const models = root.live(cell.source).models;
        return models === null || models === undefined ? "" : models + " models";
    }

    function valueText(cell) {
        if (cell.window !== undefined)
            return Math.round((root.windowOf(cell.source, cell.window).used ?? 0) * 100) + "%";
        if (cell.money)
            return Usage.moneyText(root.live(cell.source).spend ?? 0);
        return root.gatewayText(cell.source);
    }

    function used(cell) {
        if (cell.window !== undefined)
            return root.windowOf(cell.source, cell.window).used ?? 0;
        return cell.money ? root.ratio(cell.source) : 0;
    }

    Grid {
        id: usageGrid
        anchors.centerIn: parent
        columns: 3
        rowSpacing: Tokens.spacingRelaxed
        columnSpacing: Tokens.spacingMedium

        Repeater {
            model: root.cells

            Item {
                id: cell

                required property var modelData
                readonly property bool spare: modelData.key === ""
                readonly property bool bar: modelData.window !== undefined || modelData.money === true
                readonly property real used: root.used(modelData)

                width: root.cellWidth
                height: root.cellHeight

                Rectangle {
                    visible: cell.spare
                    anchors.fill: parent
                    radius: Tokens.radiusChip
                    color: "transparent"
                    border.color: Theme.faint
                    border.width: 1.5

                    Label {
                        anchors.centerIn: parent
                        text: "+"
                        color: Theme.faint
                        font.pixelSize: Tokens.fontSubtitle
                    }
                }

                Column {
                    visible: !cell.spare
                    width: parent.width
                    spacing: Tokens.spacingCompact

                    Item {
                        width: parent.width
                        height: valueLabel.height

                        Label {
                            anchors.baseline: valueLabel.baseline
                            text: cell.modelData.label ?? ""
                            color: Theme.textDim
                            font.pixelSize: Tokens.fontMicro
                            font.weight: Font.DemiBold
                        }

                        Label {
                            id: valueLabel
                            anchors.right: parent.right
                            text: root.known ? root.valueText(cell.modelData) : "-"
                            color: cell.modelData.gateway === true && root.valueText(cell.modelData) !== "active" ? Theme.warning : Theme.text
                            font.pixelSize: Tokens.fontBody
                            font.weight: Font.DemiBold
                        }
                    }

                    Rectangle {
                        visible: cell.bar
                        width: parent.width
                        height: 5
                        radius: height / 2
                        color: Theme.faint

                        Rectangle {
                            width: root.known && cell.used > 0 ? Math.max(parent.height, parent.width * Math.min(1, cell.used)) : 0
                            height: parent.height
                            radius: height / 2
                            color: cell.used > 0.85 ? Theme.warning : root.colorOf(cell.modelData.source)

                            Behavior on width {
                                NumberAnimation {
                                    duration: Tokens.durationLong
                                    easing.type: Easing.OutCubic
                                }
                            }
                        }
                    }

                    Label {
                        text: root.known ? root.footText(cell.modelData) : ""
                        color: Theme.textDim
                        font.pixelSize: Tokens.fontMicro
                    }
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        anchors.margins: -8
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
