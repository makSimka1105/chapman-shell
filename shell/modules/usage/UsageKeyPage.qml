import QtQuick
import qs.core
import qs.services
import qs.widgets

Column {
    id: root

    required property string source
    readonly property var item: Usage.source(source)
    readonly property var live: item.live ?? ({})
    readonly property bool hasLimit: (live.limit ?? 0) > 0
    readonly property bool spendKnown: live.spend !== null && live.spend !== undefined
    readonly property bool exhausted: item.status === "out of budget"
    readonly property var free: live.free_model_daily_requests ?? ({})
    readonly property real input: Usage.total(source, "i")
    readonly property real output: Usage.total(source, "o")
    readonly property var cards: [
        { title: "Spent, cycle", value: amount(live.spend), note: hasLimit ? "of " + Usage.moneyText(live.limit) : "no limit" },
        { title: "Remaining", value: amount(live.remaining), note: Usage.resetText(live.resets_at) },
        { title: "Tokens, 7d", value: Usage.tokensText(input + output), note: "in " + Usage.tokensText(input) + " · out " + Usage.tokensText(output) },
        { title: "Equivalent, 7d", value: Usage.moneyText(Usage.total(source, "eq")), note: "by OpenRouter prices" }
    ]

    spacing: Tokens.spacingMedium

    function amount(value) {
        return value === null || value === undefined ? "-" : Usage.moneyText(value);
    }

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

    UsageCard {
        width: parent.width
        title: "Cycle budget"

        UsageLimit {
            visible: root.hasLimit && root.spendKnown
            width: parent.width
            title: "Spend"
            note: Usage.moneyText(root.live.spend ?? 0) + " of " + Usage.moneyText(root.live.limit ?? 0)
            used: root.hasLimit && root.spendKnown ? root.live.spend / root.live.limit : 0
            tint: Usage.sourceColor(root.source)
        }

        Flow {
            width: parent.width
            spacing: Tokens.spacingLarge

            Label { text: "day " + root.amount(root.live.usage_daily); color: Theme.textDim; font.pixelSize: Tokens.fontSmall }
            Label { text: "week " + root.amount(root.live.usage_weekly); color: Theme.textDim; font.pixelSize: Tokens.fontSmall }
            Label { text: "month " + root.amount(root.live.usage_monthly); color: Theme.textDim; font.pixelSize: Tokens.fontSmall }
            Label { text: "cycle from " + Usage.resetText(root.live.resets_at).replace("resets ", ""); color: Theme.textDim; font.pixelSize: Tokens.fontSmall }
        }

        Label {
            width: parent.width
            text: root.exhausted ? "Key budget exhausted: the server answers 402, requests fail." : "State: " + Usage.statusText(root.item.status)
            color: Usage.statusWarn(root.item.status) ? Theme.warning : Theme.textDim
            font.pixelSize: Tokens.fontBody
            wrapMode: Text.WordWrap
        }
    }

    UsageCard {
        visible: (root.free.limit ?? 0) > 0
        width: parent.width
        title: "Free models today"

        UsageLimit {
            width: parent.width
            title: "Requests"
            note: (root.free.used ?? 0) + " of " + (root.free.limit ?? 0)
            used: (root.free.limit ?? 0) > 0 ? (root.free.used ?? 0) / root.free.limit : 0
            tint: Usage.sourceColor(root.source)
        }
    }

    UsageTokens {
        width: parent.width
        source: root.source
    }
}