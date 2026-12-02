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

    implicitWidth: grid.implicitWidth + side * 2
    implicitHeight: grid.implicitHeight + Tokens.homeInsetVertical * 2

    readonly property int minColumns: Math.max(1, ...IslandConfig.homeItems.map(item => (item.col ?? 0) + (item.span ?? 1)))
    readonly property int minRows: Math.max(1, ...IslandConfig.homeItems.map(item => (item.row ?? 0) + (item.rowSpan ?? 1)))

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
            if (!parent.notch.pinned)
                parent.notch.state = "rest";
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
        cellWidth: IslandConfig.data.home.cell?.width ?? 58
        cellHeight: IslandConfig.data.home.cell?.height ?? 46
        gap: IslandConfig.data.home.gap ?? 8
        isAvailable: item => item.enabled !== false && homeWidgets.available(item.id)
        delegate: homeWidgets.delegate
        commitHandler: items => IslandConfig.setHomeItems(items)
        onRemoveRequested: index => { grid.fadeOut(index); IslandConfig.setHomeItems(IslandConfig.homeItems.filter((item, i) => i !== index)); }

        Component.onCompleted: { IslandConfig.editGrid = grid; Qt.callLater(() => DragManager.register(root.output,grid,root.parent.restZones)); }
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
