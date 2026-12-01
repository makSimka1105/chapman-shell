import QtQuick
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    required property string output
    readonly property real side: 36
    readonly property bool editing: IslandConfig.homeEditing
    property string picker
    property bool pinnedBeforeEdit: false

    signal pageRequested(string page)

    implicitWidth: grid.implicitWidth
    implicitHeight: grid.implicitHeight + Tokens.homeInsetVertical * 2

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

    HomeGrid {
        id: grid
        widgets: homeWidgets
        inset: root.side
        anchors.verticalCenter: parent.verticalCenter
    }

    HomeWidgets {
        id: homeWidgets
        picker: root.picker
        onPageRequested: page => root.pageRequested(page)
        onPickerToggled: name => root.picker = root.picker === name ? "" : name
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
