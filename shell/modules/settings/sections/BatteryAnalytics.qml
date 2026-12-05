import QtQuick
import Quickshell.Io
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    readonly property var spanOptions: [{ id: "24h", label: "24 h" }, { id: "10d", label: "10 d" }]
    readonly property var lines: [
        { title: "Charge now", value: BatteryHistory.levelNow + "%" },
        { title: "Time to full", value: root.durationText(BatteryHistory.fullInMinutes) },
        { title: "Charging sessions", value: String(BatteryHistory.sessionCount) }
    ]

    implicitHeight: body.height

    function durationText(minutes) {
        if (!(minutes > 0))
            return "-";
        const hours = Math.floor(minutes / 60);
        if (hours < 1)
            return minutes + " min";
        return hours + " h " + minutes % 60 + " min";
    }

    function screenBox(id) {
        const target = ({ span: picker, level: levelChart, usage: usageChart, empty: emptyLabel })[id];
        if (target === undefined)
            return null;
        const point = target.mapToItem(null, 0, 0);
        return { x: Math.round(point.x), y: Math.round(point.y), width: Math.round(target.width), height: Math.round(target.height) };
    }

    IpcHandler {
        target: "battery"

        function state(): string {
            return JSON.stringify(Object.assign(BatteryHistory.state(), { lines: root.lines }));
        }

        function box(id: string): string {
            const found = root.screenBox(id);
            return JSON.stringify(found === null ? { found: false, id: id } : Object.assign({ found: true, id: id }, found));
        }
    }

    component BarChart: Item {
        id: chart

        property var values: []
        property var labels: []
        property var captions: []
        property var marked: []
        property real ceiling: 1
        property real divisor: 1
        property string unit: ""
        property color tone: Theme.success
        property real plotHeight: 84

        readonly property real axisWidth: 34
        readonly property real slot: (width - axisWidth) / Math.max(1, chart.values.length)

        implicitHeight: plotHeight + Tokens.fontMicro + 2 * Tokens.spacingHairline + Tokens.spacingLarge

        Repeater {
            model: [0, 0.5, 1]

            Item {
                required property real modelData

                width: chart.width
                y: chart.plotHeight * (1 - modelData)

                Rectangle {
                    width: chart.width - chart.axisWidth
                    height: 1
                    color: Theme.faint
                }

                Label {
                    x: chart.width - chart.axisWidth + Tokens.spacingSmall
                    y: -height / 2
                    text: Math.round(chart.ceiling * modelData / chart.divisor) + chart.unit
                    color: Theme.textDim
                    font.pixelSize: Tokens.fontMicro
                }
            }
        }

        Repeater {
            model: chart.values.length

            Item {
                required property int index

                x: index * chart.slot
                width: chart.slot
                height: chart.plotHeight

                Rectangle {
                    visible: chart.marked[index] === true
                    x: Tokens.spacingHairline
                    width: parent.width - 2 * Tokens.spacingHairline
                    height: chart.plotHeight
                    radius: Tokens.radiusThin
                    color: Qt.alpha(Theme.success, 0.18)
                }

                Rectangle {
                    readonly property real size: chart.values[index] > 0 ? chart.values[index] / chart.ceiling * chart.plotHeight : 0

                    visible: size > 0
                    x: Tokens.spacingSnug
                    width: parent.width - 2 * Tokens.spacingSnug
                    height: Math.max(2, size)
                    y: chart.plotHeight - height
                    radius: Tokens.radiusThin
                    color: chart.tone
                }

                Label {
                    x: Tokens.spacingSnug
                    y: chart.plotHeight + Tokens.spacingHairline
                    text: chart.labels[index] ?? ""
                    color: Theme.textDim
                    font.pixelSize: Tokens.fontMicro
                }

                Label {
                    x: Tokens.spacingSnug
                    y: chart.plotHeight + Tokens.fontMicro + Tokens.spacingHairline
                    text: chart.captions[index] ?? ""
                    color: Theme.textDim
                    font.pixelSize: Tokens.fontMicro
                }
            }
        }
    }

    Column {
        id: body

        width: parent.width

        Item {
            width: parent.width
            height: picker.height + 2 * Tokens.spacingMedium

            SegmentedControl {
                id: picker

                x: Tokens.spacingHairline
                anchors.verticalCenter: parent.verticalCenter
                options: root.spanOptions
                current: BatteryHistory.span
                onPicked: id => BatteryHistory.span = id
            }
        }

        Label {
            id: emptyLabel

            width: parent.width
            visible: BatteryHistory.empty
            bottomPadding: Tokens.spacingMedium
            wrapMode: Text.WordWrap
            text: "No charge history yet. chapman-battery-history samples the battery every minute, so the charts fill up once it has run."
            color: Theme.textDim
            font.pixelSize: Tokens.fontBody
        }

        Column {
            id: filled

            width: parent.width
            visible: !BatteryHistory.empty

            Repeater {
                model: root.lines

                Item {
                    required property var modelData
                    required property int index

                    width: filled.width
                    height: Tokens.settingsRowHeight

                    Rectangle {
                        visible: index > 0
                        width: parent.width
                        height: 1
                        color: Theme.faint
                    }

                    Label {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.title
                        font.pixelSize: Tokens.fontMedium
                    }

                    Label {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.value
                        color: Theme.textDim
                        font.pixelSize: Tokens.fontBody
                    }
                }
            }

            Item {
                width: parent.width
                height: levelBlock.height + Tokens.spacingMedium

                Rectangle {
                    width: parent.width
                    height: 1
                    color: Theme.faint
                }

                Column {
                    id: levelBlock

                    anchors.top: parent.top
                    anchors.topMargin: Tokens.spacingMedium
                    width: parent.width
                    spacing: Tokens.spacingHairline

                    Label {
                        text: "Charge level"
                        font.pixelSize: Tokens.fontSmall
                        font.weight: Font.DemiBold
                    }

                    Label {
                        text: BatteryHistory.daily ? "Average per day, charging sessions tinted" : "Average per hour, charging sessions tinted"
                        color: Theme.textDim
                        font.pixelSize: Tokens.fontCaption
                    }

                    BarChart {
                        id: levelChart

                        width: parent.width
                        values: BatteryHistory.levels
                        labels: BatteryHistory.labels
                        captions: BatteryHistory.captions
                        marked: BatteryHistory.marks
                        ceiling: 100
                        divisor: 1
                        unit: "%"
                        tone: Theme.success
                    }
                }
            }

            Item {
                width: parent.width
                height: usageBlock.height + Tokens.spacingMedium

                Rectangle {
                    width: parent.width
                    height: 1
                    color: Theme.faint
                }

                Column {
                    id: usageBlock

                    anchors.top: parent.top
                    anchors.topMargin: Tokens.spacingMedium
                    width: parent.width
                    spacing: Tokens.spacingHairline

                    Label {
                        text: "Usage"
                        font.pixelSize: Tokens.fontSmall
                        font.weight: Font.DemiBold
                    }

                    Label {
                        text: "Estimated from recorded requests, two minutes each"
                        color: Theme.textDim
                        font.pixelSize: Tokens.fontCaption
                    }

                    Label {
                        visible: BatteryHistory.usageIncomplete
                        text: BatteryHistory.daily ? "Days without recorded requests stay empty" : "Hours before today are not recorded"
                        color: Theme.textDim
                        font.pixelSize: Tokens.fontCaption
                    }

                    BarChart {
                        id: usageChart

                        width: parent.width
                        values: BatteryHistory.usage
                        labels: BatteryHistory.labels
                        captions: BatteryHistory.captions
                        ceiling: BatteryHistory.usageCeiling
                        divisor: BatteryHistory.daily ? 60 : 1
                        unit: BatteryHistory.daily ? "h" : "m"
                        tone: Theme.info
                    }
                }
            }
        }
    }
}