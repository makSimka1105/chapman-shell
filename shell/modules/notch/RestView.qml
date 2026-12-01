import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    required property string output
    readonly property var rest: IslandConfig.data.rest
    readonly property bool editing: IslandConfig.restEditing
    readonly property var zones: ({ left: leftSlot, center: centerSlot, right: rightSlot })

    onEditingChanged: {
        if (editing) {
            IslandConfig.homeEditing = false;
            parent.notch.pinned = true;
            parent.notch.state = "rest";
            forceActiveFocus();
        } else {
            parent.notch.pinned = false;
            focus = false;
        }
    }

    Keys.onEscapePressed: event => {
        if (!root.editing) {
            event.accepted = false;
            return;
        }
        IslandConfig.restEditing = false;
        event.accepted = true;
    }

    Component.onCompleted: IslandConfig.restZones = root.zones

    RestWidgets {
        id: restWidgets
        output: root.output
    }

    RestSlot {
        id: leftSlot
        anchors.left: parent.left
        anchors.leftMargin: Tokens.marginPanel
        zone: root.rest.left
        zoneKey: "left"
        layout: root.rest.layout
        widgets: restWidgets
        available: (root.width - centerSlot.width) / 2 - Tokens.marginPanel - root.rest.layout.zoneGap
    }

    RestSlot {
        id: centerSlot
        anchors.centerIn: parent
        zone: root.rest.center
        zoneKey: "center"
        layout: root.rest.layout
        widgets: restWidgets
    }

    RestSlot {
        id: rightSlot
        anchors.right: parent.right
        anchors.rightMargin: Tokens.marginWide
        anchors.verticalCenter: parent.verticalCenter
        zone: root.rest.right
        zoneKey: "right"
        layout: root.rest.layout
        widgets: restWidgets
        available: (root.width - centerSlot.width) / 2 - Tokens.marginWide - root.rest.layout.zoneGap - (root.editing ? 30 : 0)
    }

    Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: Tokens.marginWide + 6
        anchors.verticalCenter: parent.verticalCenter
        width: 24
        height: 24
        radius: 12
        visible: root.editing
        color: Qt.alpha(Theme.accent, 0.2)
        border.width: 1
        border.color: Theme.accent

        Glyph {
            anchors.centerIn: parent
            text: "+"
            color: Theme.accent
            font.pixelSize: Tokens.fontLabel
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: Spawn.run(["qs", "-p", Quickshell.shellDir, "ipc", "call", "catalog", "toggle", "right"])
        }
    }
}
