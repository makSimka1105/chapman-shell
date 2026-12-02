import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.widgets
import qs.widgets.grid

Item {
    id: root

    required property string output
    readonly property real side: 36
    readonly property bool editing: IslandConfig.homeEditing
    property string picker
    property bool pinnedBeforeEdit: false

    signal pageRequested(string page)

    implicitWidth: grid.implicitWidth + side * 2 + (editing ? 56 : 0)
    implicitHeight: grid.implicitHeight + Tokens.homeInsetVertical * 2 + (editing ? 92 : 0)

    onVisibleChanged: if (!visible) picker = ""
    onEditingChanged: {
        if (editing) {
            picker = "";
            pinnedBeforeEdit = parent.notch.pinned;
            parent.notch.pinned = true;
            parent.notch.state = "home";
            forceActiveFocus();
        } else {
            parent.notch.pinned = pinnedBeforeEdit;
            focus = false;
        }
    }

    Keys.onEscapePressed: event => {
        if (DragManager.active) { DragManager.cancel(); return; }
        if (!root.editing) {
            event.accepted = false;
            return;
        }
        IslandConfig.homeEditing = false;
        event.accepted = true;
    }

    MouseArea {
        anchors.fill: parent
        z: -1
        onPressed: mouse => mouse.accepted = root.picker !== "" || root.editing
        onClicked: {
            if (root.editing)
                IslandConfig.homeEditing = false;
            root.picker = "";
        }
    }

    IconButton {
        visible: root.editing
        anchors.right: parent.right
        label: "+"
        onClicked: Spawn.run(["qs", "-p", Quickshell.shellDir, "ipc", "call", "catalog", "open", "home"])
    }

    HomeWidgets {
        id: homeWidgets
        onPageRequested: page => root.pageRequested(page)
        onPickerToggled: name => root.picker = root.picker === name ? "" : name
    }

    EditableGrid {
        id: grid
        outputName: root.output

        anchors.verticalCenter: parent.verticalCenter
        anchors.horizontalCenter: parent.horizontalCenter
        editMode: IslandConfig.homeEditing
        sourceItems: IslandConfig.homeItems
        columns: IslandConfig.data.home.columns ?? 10
        cellWidth: IslandConfig.data.home.cell.width ?? 58
        cellHeight: IslandConfig.data.home.cell.height ?? 46
        gap: IslandConfig.data.home.gap ?? 8
        isAvailable: item => item.enabled !== false && homeWidgets.available(item.id)
        delegate: homeWidgets.delegate
        commitHandler: items => IslandConfig.setHomeItems(items)
        onRemoveRequested: index => IslandConfig.setHomeItems(IslandConfig.homeItems.filter((item, i) => i !== index))

        Component.onCompleted: { IslandConfig.editGrid = grid; Qt.callLater(() => DragManager.register(root.output,grid,root.parent.restZones)); }
    }

    component Stepper: Column {
        id: step

        property string label
        property int value
        property int minimum: 1
        property int maximum: 16
        property var apply

        spacing: Tokens.spacingSnug

        Glyph {
            anchors.horizontalCenter: parent.horizontalCenter
            text: String(step.value)
            color: Theme.accent
            font.pixelSize: Tokens.fontCaption
        }

        IconButton {
            enabled: step.value < step.maximum
            label: "+"
            onClicked: step.apply(Math.min(step.maximum, step.value + 1))
        }

        IconButton {
            enabled: step.value > step.minimum
            label: "−"
            onClicked: step.apply(Math.max(step.minimum, step.value - 1))
        }
    }

    Stepper {
        visible: root.editing
        anchors.left: grid.right
        anchors.leftMargin: Tokens.spacingMedium
        anchors.verticalCenter: parent.verticalCenter
        label: "cols"
        value: grid.columns
        maximum: 16
        apply: count => IslandConfig.set("home.columns", count)
    }

    Stepper {
        visible: root.editing
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: grid.bottom
        anchors.topMargin: Tokens.spacingMedium
        label: "rows"
        value: grid.rows
        maximum: 16
        apply: count => IslandConfig.set("home.rows", count)
    }

    HoverPicker {
        anchors.right: parent.right
        anchors.rightMargin: root.side - 14
        anchors.verticalCenter: parent.verticalCenter
        held: root.picker === "layout"
        entries: Compositor.layouts.slice(0, 4).map((name, index) => ({
                    glyph: "󰌌",
                    title: name,
                    active: Compositor.layoutIndex === index
                }))
        onPicked: index => {
            Spawn.run(["niri", "msg", "action", "switch-layout", String(index)]);
            root.picker = "";
        }
    }

    HoverPicker {
        anchors.right: parent.right
        anchors.rightMargin: root.side - 14
        anchors.verticalCenter: parent.verticalCenter
        held: root.picker === "tiling"
        entries: Tiling.presets.map(entry => ({
                    glyph: entry.glyph,
                    title: entry.label,
                    active: Tiling.preset === entry.id
                })).concat([{ glyph: "󰕌", title: "Restore", active: false }])
        onPicked: index => {
            if (index < Tiling.presets.length)
                Tiling.apply(Tiling.presets[index].id);
            else
                Tiling.restore();
            root.picker = "";
        }
    }
}
