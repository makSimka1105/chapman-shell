import QtQuick
import qs.core
import qs.services
import qs.widgets

Column {
    id: root

    readonly property real costTotal: Usage.allTotal("eq")
    readonly property real sinceInput: Usage.sinceTotal("", "i")
    readonly property real sinceOutput: Usage.sinceTotal("", "o")
    readonly property var nearest: Usage.nearestWindow
    readonly property var cards: [
        { title: "API equivalent, 7d", value: Usage.moneyText(costTotal), note: "all sources" },
        { title: "Actually paid", value: Usage.moneyText(Usage.keySpend), note: "keys, spend reported by servers" },
        { title: "Tokens " + Usage.sinceLabel, value: Usage.tokensText(sinceInput + sinceOutput), note: "in " + Usage.tokensText(sinceInput) + " · out " + Usage.tokensText(sinceOutput) },
        { title: "Nearest limit", value: nearest ? Usage.untilText(new Date(nearest.window.resets_at)) : "-", note: nearest ? Usage.sourceName(nearest.id) + ", " + nearest.window.label + ", " + Math.round(nearest.window.used * 100) + "%" : "no data" }
    ]
    readonly property var costSeries: Usage.tokenIds.map(id => ({
                values: Usage.series(id, "eq"),
                color: Usage.sourceColor(id)
            }))
    readonly property var limitRows: Usage.overviewRows

    spacing: Tokens.spacingMedium

    Row {
        width: parent.width
        spacing: Tokens.spacingItem

        Repeater {
            model: root.cards

            UsageKpi {
                required property var modelData

                width: (root.width - 24) / 4
                title: modelData.title
                value: modelData.value
                note: modelData.note
            }
        }
    }

    Row {
        width: parent.width
        height: Math.max(leftCard.implicitHeight, rightCard.implicitHeight)
        spacing: Tokens.spacingMedium

        UsageCard {
            id: leftCard
            height: parent.height
            width: (root.width - 12) * 0.58
            title: "Cost per day, equivalent"

            UsageBars {
                width: parent.width
                labels: Usage.windowDays.map(day => Usage.dayLabel(day))
                series: root.costSeries
                format: value => "$" + Math.round(value)
            }

            Row {
                spacing: Tokens.spacingLarge

                Repeater {
                    model: Usage.tokenIds

                    Label {
                        required property string modelData

                        text: "● " + Usage.sourceName(modelData)
                        color: Usage.sourceColor(modelData)
                        font.pixelSize: Tokens.fontSmall
                    }
                }
            }
        }

        UsageCard {
            id: rightCard
            height: parent.height
            width: (root.width - 12) * 0.42
            title: "Windows and limits"

            Repeater {
                model: root.limitRows

                UsageLimit {
                    required property var modelData

                    width: parent.width
                    title: modelData.title
                    note: modelData.note
                    used: modelData.used
                    pace: modelData.pace
                    showBar: modelData.showBar ?? true
                    tint: modelData.tint
                }
            }
        }
    }

    UsageCard {
        width: parent.width
        title: "Most expensive this week"

        UsageTable {
            width: parent.width
            rows: Usage.modelRows("").slice(0, 8)
            showSource: true
        }
    }
}
