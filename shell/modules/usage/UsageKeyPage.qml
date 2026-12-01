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
    readonly property bool spendKnown: (live.spend ?? null) !== null
    readonly property bool exhausted: item.status === "out of budget"
    readonly property real input: Usage.total(source, "i")
    readonly property real output: Usage.total(source, "o")
    readonly property var cards: [
        { title: "Spent", value: spendKnown ? Usage.moneyText(live.spend) : "-", note: hasLimit ? "of " + Usage.moneyText(live.limit) : "no limit" },
        { title: "Left", value: live.remaining !== null && live.remaining !== undefined ? Usage.moneyText(live.remaining) : "-", note: exhausted ? "out of budget" : "key limit" },
        { title: "Tokens, 7d", value: Usage.tokensText(input + output), note: "in " + Usage.tokensText(input) + " · out " + Usage.tokensText(output) },
        { title: "Equivalent, 7d", value: Usage.moneyText(Usage.total(source, "eq")), note: "by OpenRouter prices" }
    ]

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

    UsageCard {
        width: parent.width
        title: "Key budget"

        UsageLimit {
            visible: root.hasLimit && root.spendKnown
            width: parent.width
            title: "Spend"
            note: Usage.moneyText(root.live.spend ?? 0) + " of " + Usage.moneyText(root.live.limit ?? 0)
            used: root.hasLimit && root.spendKnown ? root.live.spend / root.live.limit : 0
            tint: Usage.sourceColor(root.source)
        }

        Label {
            width: parent.width
            text: root.exhausted ? "Key budget exhausted: the server answers 402, requests fail." : "State: " + Usage.statusText(root.item.status)
            color: Usage.statusWarn(root.item.status) ? Theme.warning : Theme.textDim
            font.pixelSize: Tokens.fontBody
            wrapMode: Text.WordWrap
        }
    }

    UsageTokens {
        width: parent.width
        source: root.source
    }
}
