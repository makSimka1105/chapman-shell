import QtQuick
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    required property var row
    readonly property bool stacked: row.type === "choice" || row.type === "themes" || row.type === "wallpapers" || row.type === "module" || row.type === "tiles"
    readonly property bool persistent: row.path !== undefined
    readonly property bool modified: root.persistent && Settings.isOverride(root.row.path)

    objectName: root.row.key ?? ""

    readonly property real sliderMin: row.min ?? 0
    readonly property real sliderMax: row.max ?? 1

    function read() {
        if (!root.persistent)
            return root.row.read();
        const value = Settings.get(root.row.path);
        return value === undefined ? (root.row.fallback ?? "") : value;
    }

    function write(value) {
        if (root.persistent)
            Settings.set(root.row.path, value);
        else
            root.row.write(value);
    }

    function revert() {
        Settings.reset(root.row.path);
    }

    function sliderValue(fraction) {
        const raw = sliderMin + fraction * (sliderMax - sliderMin);
        return row.step ? Number((Math.round(raw / row.step) * row.step).toFixed(3)) : raw;
    }

    implicitHeight: stacked ? stack.implicitHeight + 2 * Tokens.settingsCompact : Tokens.settingsRowHeight

    Column {
        id: labels

        anchors.left: parent.left
        anchors.leftMargin: Tokens.marginRow
        anchors.verticalCenter: root.stacked ? undefined : parent.verticalCenter
        width: Math.max(0, root.width - 2 * Tokens.marginRow - controls.width - Tokens.spacingMedium)
        visible: !root.stacked
        spacing: Tokens.spacingHairline

        objectName: root.row.key === undefined ? "" : "row-label-" + root.row.key

        Label {
            width: parent.width
            text: root.row.title ?? ""
            elide: Text.ElideRight
            font.pixelSize: Tokens.fontMedium
        }

        Label {
            width: parent.width
            text: root.row.subtitle ?? ""
            visible: text !== ""
            elide: Text.ElideRight
            font.pixelSize: Tokens.fontCaption
            color: Theme.textDim
        }
    }

    Row {
        id: controls

        anchors.right: parent.right
        anchors.rightMargin: Tokens.marginRow
        anchors.verticalCenter: parent.verticalCenter
        visible: !root.stacked
        spacing: Tokens.spacingItem

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.modified
            implicitWidth: badge.implicitWidth + 2 * Tokens.marginInner
            implicitHeight: badge.implicitHeight + Tokens.spacingMid
            radius: Tokens.radiusChip
            color: Theme.cardTint

            Label {
                id: badge
                anchors.centerIn: parent
                text: "changed"
                font.pixelSize: Tokens.fontCaption
                color: Theme.accent
            }
        }

        IconButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.modified
            glyph: "↺"
            onClicked: root.revert()
        }

        Loader {
            anchors.verticalCenter: parent.verticalCenter
            sourceComponent: ({ slider: slider, toggle: toggle, actions: actions, input: input, info: info, segments: segments, swatches: swatches })[root.row.type] ?? unknown
        }
    }

    Column {
        id: stack
        x: Tokens.marginRow
        y: Tokens.settingsCompact
        width: root.width - 2 * Tokens.marginRow
        visible: root.stacked
        spacing: Tokens.settingsCompact

        Label {
            text: root.row.title ?? ""
            visible: text !== ""
            font.pixelSize: Tokens.fontMedium
        }

        Loader {
            width: parent.width
            active: root.stacked
            sourceComponent: ({ choice: choice, themes: cards, wallpapers: cards, module: moduleSurface, tiles: tiles })[root.row.type]
        }
    }

    Component {
        id: slider

        Row {
            spacing: Tokens.spacingMedium

            Slider {
                width: Tokens.settingsControlWidth
                anchors.verticalCenter: parent.verticalCenter
                objectName: root.row.key === undefined ? "" : root.row.key + "-slider"
                value: (root.read() - root.sliderMin) / (root.sliderMax - root.sliderMin)
                onMoved: value => root.write(root.sliderValue(value))
            }

            Label {
                width: root.row.format ? Tokens.settingsValueWidth : Tokens.settingsPercentWidth
                anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignRight
                text: root.row.format ? root.row.format(root.read()) : Math.round(root.read() * 100) + "%"
                font.pixelSize: Tokens.fontBody
                color: Theme.textDim
            }
        }
    }

    Component {
        id: toggle

        Toggle {
            width: 7 * Tokens.settingsCompact
            height: 4 * Tokens.settingsCompact
            checked: root.read()
            onToggled: root.write(!checked)
        }
    }

    Component {
        id: actions

        Row {
            spacing: Tokens.spacingMedium

            Repeater {
                model: root.row.actions

                IconButton {
                    required property var modelData

                    implicitHeight: 6 * Tokens.settingsCompact
                    glyph: modelData.glyph ?? ""
                    label: modelData.label ?? ""
                    onClicked: modelData.run()
                }
            }
        }
    }

    Component {
        id: input

        TextField {
            width: Tokens.settingsControlWidth
            placeholder: root.row.placeholder ?? ""
            onAccepted: value => {
                root.write(value);
                text = "";
            }
        }
    }

    Component {
        id: info

        Label {
            text: root.read()
            font.pixelSize: Tokens.fontBody
            color: Theme.textDim
        }
    }

    Component {
        id: unknown

        Label {
            text: "Unknown type: " + root.row.type
            font.pixelSize: Tokens.fontBody
            color: Theme.warning
        }
    }

    Component {
        id: choice

        SettingsChoice {
            options: root.row.options()
            current: root.read()
            key: root.row.key ?? "choice"
            onPicked: id => root.write(id)
        }
    }

    Component {
        id: segments

        SettingsSegment {
            segmentWidth: root.row.segmentWidth ?? Tokens.settingsSegmentWidth
            options: root.row.options()
            current: root.read()
            key: root.row.key ?? ""
            onPicked: id => root.write(id)
        }
    }

    Component {
        id: swatches

        SettingsSwatches {
            items: root.row.items()
            current: root.read()
            key: root.row.key ?? "swatch"
            onPicked: id => root.write(id)
        }
    }

    Component {
        id: tiles

        SettingsTiles {
            items: root.row.items()
            current: root.read()
            key: root.row.key ?? "tile"
            onPicked: id => root.write(id)
        }
    }

    Component {
        id: cards

        SettingsCards {
            row: root.row
        }
    }

    Component {
        id: moduleSurface

        Loader {
            width: parent.width
            sourceComponent: root.row.component
            source: root.row.source ?? ""
            onLoaded: {
                if (item.moduleId !== undefined)
                    item.moduleId = root.row.moduleId;
                if (item.moduleData !== undefined)
                    item.moduleData = Qt.binding(() => ModuleService.data(root.row.moduleId));
            }
        }
    }
}
