import QtQuick
import qs.core
import qs.services
import qs.widgets

Column {
    id: root

    required property string source
    readonly property var item: Usage.source(source)
    readonly property var live: item.live ?? ({})
    readonly property real input: Usage.total(source, "i")
    readonly property real output: Usage.total(source, "o")
    readonly property real requests: Usage.total(source, "reqs")
    readonly property var models: live.models
    readonly property string state: Usage.gatewayText(source)
    readonly property var cards: [
        { title: "Key", value: state, note: Usage.statusText(item.status) },
        { title: "Models", value: models !== null && models !== undefined ? String(models) : "-", note: "token plan catalog" },
        { title: "Tokens, 7d", value: Usage.tokensText(input + output), note: "in " + Usage.tokensText(input) + " · out " + Usage.tokensText(output) },
        { title: "Requests, 7d", value: Math.round(requests).toString(), note: requests > 0 ? Usage.tokensText((input + output) / requests) + " per request" : "none" }
    ]

    spacing: Tokens.spacingMedium

    function stateNote() {
        if (live.state === "active")
            return "The token plan has no quota endpoint: the models listing answers, so the key works. Tokens and requests below come from the local logs.";
        if (live.state === "dead")
            return "The models listing answers 401, the key is dead or expired. Replace it in the secrets directory to count this provider again.";
        if (live.state === "none")
            return "No key file for the token plan, this provider stays unproven.";
        return "The models listing did not answer, the last known model count is shown.";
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
                tint: modelData.value === "dead" || modelData.value === "unknown" ? Theme.warning : Theme.text
            }
        }
    }

    UsageCard {
        width: parent.width
        title: "Key state"

        Label {
            width: parent.width
            text: root.stateNote()
            color: Usage.gatewayWarn(root.source) ? Theme.warning : Theme.textDim
            font.pixelSize: Tokens.fontBody
            wrapMode: Text.WordWrap
        }
    }

    UsageCard {
        width: parent.width
        title: "Local usage, 7 days"

        Label {
            width: parent.width
            text: "No limit share is known for the token plan, so there is no bar: only the tokens and requests this machine logged."
            color: Theme.textDim
            font.pixelSize: Tokens.fontBody
            wrapMode: Text.WordWrap
        }
    }

    UsageTokens {
        width: parent.width
        source: root.source
    }
}
