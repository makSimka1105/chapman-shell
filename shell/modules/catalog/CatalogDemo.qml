import QtQuick
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    property var state: null

    Loader {
        id: custom

        anchors.fill: parent
        sourceComponent: root.state?.component ?? null
        onLoaded: item.fixture = Qt.binding(() => root.state.fixture)
    }

    readonly property var rings: root.state?.rings ?? []
    readonly property var bars: root.state?.bars ?? []
    readonly property var levels: root.state?.levels ?? []
    readonly property var capsules: root.state?.capsules ?? []
    readonly property var grid: root.state?.grid ?? null
    readonly property var header: root.state?.header ?? []
    readonly property var cells: root.state?.cells ?? []
    readonly property bool cover: root.state?.cover ?? false
    readonly property bool card: custom.sourceComponent === null && root.rings.length === 0 && root.bars.length === 0 && root.levels.length === 0 && root.capsules.length === 0 && root.grid === null
    readonly property real ringSize: Math.min(46, (root.width - 8) / Math.max(1, root.rings.length) - 6, root.height - 8)
    readonly property int gridRows: root.grid?.rows ?? 0
    readonly property int gridColumns: root.grid?.columns ?? 0
    readonly property real gridHeader: root.header.length > 0 ? 10 : 0

    function toneOf(name) {
        if (name === "charge")
            return Theme.charge;
        if (name === "warning")
            return Theme.warning;
        if (name === "accent")
            return Theme.accent;
        if (name === "text")
            return Theme.text;
        if (name === "faint")
            return Theme.faint;
        return Theme.textDim;
    }

    component DashRing: Canvas {
        property color color: Theme.faint

        antialiasing: true
        onColorChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const center = width / 2;
            const radius = (Math.min(width, height) - 3.5) / 2;
            const count = 18;
            ctx.lineWidth = 3.5;
            ctx.lineCap = "round";
            ctx.strokeStyle = color;
            for (let index = 0; index < count; index++) {
                const start = -Math.PI / 2 + index * 2 * Math.PI / count;
                ctx.beginPath();
                ctx.arc(center, center, radius, start, start + 0.55 * Math.PI / count);
                ctx.stroke();
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: root.card && root.state?.bg !== false
        radius: Tokens.radiusRow
        color: Theme.card
    }

    Row {
        visible: root.rings.length > 0
        anchors.centerIn: parent
        spacing: Tokens.spacingSmall

        Repeater {
            model: root.rings

            Item {
                required property var modelData

                readonly property bool dashed: modelData.dashed ?? false
                readonly property color tint: root.toneOf(modelData.tone ?? "")

                width: root.ringSize
                height: root.ringSize

                Ring {
                    anchors.fill: parent
                    visible: !parent.dashed
                    thickness: 3.5
                    value: modelData.level ?? 0
                    text: ""
                    fillColor: parent.tint
                }

                DashRing {
                    anchors.fill: parent
                    visible: parent.dashed
                    color: parent.tint
                }

                Image {
                    anchors.centerIn: parent
                    visible: modelData.icon !== undefined
                    width: parent.width * 0.44
                    height: width
                    source: visible ? Qt.resolvedUrl("../../icons/" + modelData.icon + ".svg") : ""
                    sourceSize.width: 64
                    sourceSize.height: 64
                    opacity: (modelData.level ?? 0) > 0 ? 1 : 0.4
                }

                Glyph {
                    anchors.centerIn: parent
                    visible: modelData.glyph !== undefined
                    text: modelData.glyph ?? ""
                    color: parent.tint
                    font.pixelSize: parent.height * 0.4
                }

                Rectangle {
                    visible: modelData.charging ?? false
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    width: parent.width * 0.42
                    height: width
                    radius: width / 2
                    color: Theme.body

                    Glyph {
                        anchors.centerIn: parent
                        text: "󱐋"
                        color: Theme.charge
                        font.pixelSize: parent.height * 0.8
                    }
                }
            }
        }
    }

    Column {
        visible: root.bars.length > 0
        anchors.centerIn: parent
        width: root.width - 12
        spacing: Tokens.spacingSnug

        Repeater {
            model: root.bars

            Column {
                required property var modelData

                width: parent.width
                spacing: Tokens.spacingHairline

                Item {
                    width: parent.width
                    height: barLabel.height

                    Label {
                        id: barLabel
                        text: modelData.label ?? ""
                        color: Theme.textDim
                        font.pixelSize: Tokens.fontMicro
                        font.weight: Font.DemiBold
                    }

                    Label {
                        anchors.right: parent.right
                        anchors.baseline: barLabel.baseline
                        text: Math.round((modelData.level ?? 0) * 100) + "%"
                        color: Theme.text
                        font.pixelSize: Tokens.fontMicro
                        font.weight: Font.DemiBold
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 5
                    radius: height / 2
                    color: Theme.faint

                    Rectangle {
                        width: parent.width * Math.min(1, modelData.level ?? 0)
                        height: parent.height
                        radius: height / 2
                        color: root.toneOf(modelData.tone ?? "")
                    }
                }
            }
        }
    }

    Row {
        visible: root.levels.length > 0
        anchors.centerIn: parent
        spacing: Tokens.spacingTight
        height: Math.min(22, root.height - 8)

        Repeater {
            model: root.levels

            Rectangle {
                required property real modelData

                anchors.verticalCenter: parent.verticalCenter
                width: 3
                height: Math.max(3, parent.height * modelData)
                radius: width / 2
                color: Theme.accent
            }
        }
    }

    Row {
        visible: root.capsules.length > 0
        anchors.centerIn: parent
        spacing: Tokens.spacingSmall

        Repeater {
            model: root.capsules

            Rectangle {
                required property var modelData

                anchors.verticalCenter: parent.verticalCenter
                width: 8
                height: modelData.active ? 18 : 14
                radius: width / 2
                color: root.toneOf(modelData.tone ?? "")
            }
        }
    }

    Item {
        id: gridBox

        visible: root.grid !== null
        x: 8
        y: 8
        width: Math.max(0, root.width - 16)
        height: Math.max(0, root.height - 16)

        Row {
            id: headerRow

            visible: root.header.length > 0
            width: gridBox.width
            height: root.gridHeader

            Repeater {
                model: root.header

                Label {
                    required property string modelData

                    width: gridBox.width / Math.max(1, root.gridColumns)
                    height: headerRow.height
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: modelData
                    color: Theme.textDim
                    font.pixelSize: Math.min(8, headerRow.height)
                }
            }
        }

        Item {
            id: gridArea

            y: root.gridHeader > 0 ? root.gridHeader + 2 : 0
            width: parent.width
            height: parent.height - y

            readonly property real cellWidth: root.gridColumns > 0 ? width / root.gridColumns : 0
            readonly property real cellHeight: root.gridRows > 0 ? height / root.gridRows : 0

            Repeater {
                model: root.cells

                Item {
                    required property int index
                    required property var modelData

                    x: (index % Math.max(1, root.gridColumns)) * gridArea.cellWidth
                    y: Math.floor(index / Math.max(1, root.gridColumns)) * gridArea.cellHeight
                    width: gridArea.cellWidth
                    height: gridArea.cellHeight

                    Rectangle {
                        visible: root.grid?.bar === true && modelData.tone !== undefined
                        anchors.centerIn: parent
                        width: Math.max(0, parent.width - 2)
                        height: Math.max(1.5, parent.height - 2)
                        radius: height / 2
                        color: root.toneOf(modelData.tone ?? "")
                    }

                    Label {
                        anchors.centerIn: parent
                        visible: text !== ""
                        text: modelData.text ?? ""
                        color: root.toneOf(modelData.tone ?? "")
                        font.pixelSize: Math.min(Tokens.fontMicro, parent.height * 0.75)
                    }

                    Rectangle {
                        anchors.centerIn: parent
                        visible: modelData.ring ?? false
                        width: Math.min(parent.width, parent.height) - 2
                        height: width
                        radius: width / 2
                        color: "transparent"
                        border.width: 1
                        border.color: root.toneOf(modelData.tone ?? "accent")
                    }

                    Rectangle {
                        visible: modelData.dot ?? false
                        x: parent.width - 5
                        y: parent.height - 5
                        width: 4
                        height: 4
                        radius: 2
                        color: root.toneOf(modelData.dotTone ?? modelData.tone ?? "accent")
                    }
                }
            }
        }
    }

    Row {
        visible: root.card
        anchors.centerIn: parent
        spacing: Tokens.spacingSmall

        Rectangle {
            id: artwork
            anchors.verticalCenter: parent.verticalCenter
            visible: root.cover
            width: visible ? Math.min(root.height - 12, root.width * 0.4, 44) : 0
            height: width
            radius: Tokens.radiusChip
            color: Theme.faint

            Glyph {
                anchors.centerIn: parent
                text: "󰝚"
                color: Theme.text
                font.pixelSize: parent.height * 0.45
            }
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, root.width - (root.cover ? artwork.width + Tokens.spacingSmall : 0) - 16)
            spacing: Tokens.spacingHairline

            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: text !== ""
                text: root.state?.glyph ?? ""
                color: root.toneOf(root.state?.tone ?? "dim")
                font.pixelSize: Math.min(Tokens.fontIcon, root.height * 0.32)
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width
                spacing: Tokens.spacingTight

                Rectangle {
                    id: dotMark

                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.state?.dot ?? false
                    width: 6
                    height: 6
                    radius: 3
                    color: root.toneOf(root.state?.tone ?? "dim")
                }

                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(0, parent.width - (dotMark.visible ? dotMark.width + Tokens.spacingTight : 0))
                    horizontalAlignment: Text.AlignHCenter
                    visible: text !== ""
                    elide: Text.ElideRight
                    text: root.state?.value ?? ""
                    color: Theme.text
                    font.pixelSize: Math.min(Tokens.fontSubtitle, root.height * 0.28)
                    font.weight: Font.DemiBold
                }
            }

            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: root.height >= 46 && text !== ""
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: root.state?.label ?? ""
                color: Theme.textDim
                font.pixelSize: Math.min(Tokens.fontCaption, root.height * 0.22)
            }
        }
    }
}