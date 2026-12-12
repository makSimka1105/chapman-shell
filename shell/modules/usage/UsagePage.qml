import QtQuick
import Quickshell.Io
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    property string selected: "all"
    readonly property real railWidth: 270
    readonly property real bodyHeight: 580
    readonly property var weekTotals: Usage.subscriptionIds.map(id => Usage.weekTokens(Usage.weeks(id)[Usage.weeks(id).length - 1]))
    readonly property real weekSum: weekTotals.reduce((sum, value) => sum + value, 0)
    readonly property real costSum: Math.max(0.000001, Usage.allTotal("eq"))
    readonly property string panel: detail.item?.objectName ?? ""
    readonly property var rails: [allRail].concat(Usage.sourceIds.map(id => sourceRail(id)), [historyRail])
    readonly property var allRail: ({
            key: "all",
            title: "Overview",
            tint: Theme.text,
            chip: Usage.tightWindow && Usage.tightWindow.window.used > 0.85 ? Usage.sourceName(Usage.tightWindow.id) + " " + Math.round(Usage.tightWindow.window.used * 100) + "%" : "ok",
            warn: Usage.tightWindow !== null && Usage.tightWindow.window.used > 0.85,
            figure: Usage.moneyText(costSum),
            unit: "equivalent, 7d",
            caption: "in " + Usage.tokensText(Usage.allTotal("i")) + " · out " + Usage.tokensText(Usage.allTotal("o")),
            segments: Usage.tokenIds.map(id => ({ ratio: Usage.total(id, "eq") / costSum, color: Usage.sourceColor(id) }))
        })
    readonly property var historyRail: ({
            key: "history",
            title: "History",
            tint: Theme.text,
            chip: "by weeks",
            figure: Usage.tokensText(weekSum),
            unit: "tokens, this limit week",
            caption: Usage.subscriptionIds.map((id, index) => Usage.sourceName(id) + " " + Usage.tokensText(weekTotals[index])).join(" · "),
            segments: Usage.subscriptionIds.map((id, index) => ({ ratio: weekTotals[index] / Math.max(1, weekSum), color: Usage.sourceColor(id) }))
        })

    signal back

    implicitHeight: Tokens.pageHeaderHeight + 10 + bodyHeight

    UsageDemo {
        id: demoFixtures
    }

    function sourceRail(id) {
        const item = Usage.source(id);
        const tokenCaption = Usage.hasTokens(id) ? "in " + Usage.tokensText(Usage.total(id, "i")) + " · out " + Usage.tokensText(Usage.total(id, "o")) : "no tokens for 7d";
        const rail = { key: id, title: item.name, tint: item.color, chip: Usage.statusText(item.status), warn: Usage.statusWarn(item.status), caption: tokenCaption };
        if (item.kind === "subscription")
            return Object.assign(rail, subscriptionRail(id, item));
        if (item.kind === "gateway")
            return Object.assign(rail, gatewayRail(id, item));
        return Object.assign(rail, keyRail(id, item));
    }

    function subscriptionRail(id, item) {
        const windows = item.live?.windows ?? [];
        if (windows.length === 0)
            return { figure: "-", unit: "limits unavailable", segments: [] };
        const first = windows[0];
        const warn = Usage.statusWarn(item.status) || windows.some(entry => entry.used > 0.85);
        return {
            chip: Usage.statusWarn(item.status) ? Usage.statusText(item.status) : first.resets_at ? "resets in " + Usage.untilText(new Date(first.resets_at)) : Usage.statusText(item.status),
            warn: warn,
            figure: Math.round(first.used * 100) + "%",
            unit: windows.slice(1).map(entry => Math.round(entry.used * 100) + "% " + entry.label).join(" · "),
            segments: [{ ratio: first.used, color: item.color }]
        };
    }

    function keyRail(id, item) {
        const live = item.live ?? ({});
        const hasLimit = (live.limit ?? 0) > 0;
        const amount = live.spend !== null && live.spend !== undefined ? Usage.moneyText(live.spend) : "-";
        return {
            chip: hasLimit ? Usage.resetText(live.resets_at) : Usage.statusText(item.status),
            figure: amount,
            unit: hasLimit ? "of " + Usage.moneyText(live.limit) + " cycle" : "cycle spend",
            segments: hasLimit && live.spend !== null ? [{ ratio: live.spend / live.limit, color: item.color }] : []
        };
    }

    function gatewayRail(id, item) {
        const live = item.live ?? ({});
        const models = live.models !== null && live.models !== undefined ? String(live.models) : "-";
        return {
            chip: Usage.gatewayText(id),
            warn: Usage.gatewayWarn(id),
            figure: models,
            unit: "models",
            segments: []
        };
    }

    IpcHandler {
        target: "usage"

        function select(key: string): void {
            if (shell.lockActive) return;
            root.selected = key;
        }

        function demo(variant: string): string {
            return JSON.stringify(demoFixtures.fixture(variant));
        }

        function state(): string {
            const bars = {};
            for (const rail of root.rails)
                bars[rail.key] = (rail.segments ?? []).length;
            return JSON.stringify({
                providers: Usage.sourceIds,
                status: Usage.sources.map(item => item.status),
                panel: root.panel,
                bars: bars,
                rows: Usage.overviewRows.map(entry => ({ title: entry.title, bar: entry.showBar })),
                gateway: Usage.gatewayState,
                gatewayModels: Usage.gatewayModels
            });
        }
    }

    PageHeader {
        id: header

        width: parent.width
        title: "AI Usage"
        onBack: root.back()

        Label {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: Usage.known ? "updated " + Qt.formatTime(Usage.updated, "HH:mm") : "no data"
            color: Theme.textDim
            font.pixelSize: Tokens.fontBody
            font.weight: Font.Medium
        }
    }

    Flickable {
        id: railScroller

        y: header.height + 10
        width: root.railWidth
        height: root.bodyHeight
        contentHeight: rail.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick

        Column {
            id: rail

            width: railScroller.width
            spacing: Tokens.spacingItem

            Repeater {
                model: root.rails

                UsageRail {
                    required property var modelData

                    width: rail.width
                    title: modelData.title
                    tint: modelData.tint
                    chip: modelData.chip
                    chipWarn: modelData.warn ?? false
                    figure: modelData.figure
                    unit: modelData.unit
                    caption: modelData.caption
                    segments: modelData.segments
                    selected: root.selected === modelData.key
                    onClicked: root.selected = modelData.key
                }
            }
        }
    }

    Flickable {
        id: scroller

        x: root.railWidth + 12
        y: header.height + 10
        width: root.width - x
        height: root.bodyHeight
        contentHeight: detail.item ? detail.item.implicitHeight : 0
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick

        Loader {
            id: detail

            width: scroller.width
            sourceComponent: root.panels[root.selected] ?? root.sourcePanel(root.selected)
        }
    }

    function sourcePanel(id) {
        const kind = Usage.source(id).kind;
        if (kind === "subscription")
            return subscriptionPanel;
        if (kind === "gateway")
            return gatewayPanel;
        return keyPanel;
    }

    readonly property var panels: ({
            all: overviewPanel,
            history: historyPanel
        })

    Component {
        id: overviewPanel
        UsageOverview { objectName: "overview" }
    }

    Component {
        id: historyPanel
        UsageHistory { objectName: "history" }
    }

    Component {
        id: subscriptionPanel
        UsageSubscriptionPage {
            objectName: "subscription"
            source: root.selected
        }
    }

    Component {
        id: keyPanel
        UsageKeyPage {
            objectName: "key"
            source: root.selected
        }
    }

    Component {
        id: gatewayPanel
        UsageGatewayPage {
            objectName: "gateway"
            source: root.selected
        }
    }
}