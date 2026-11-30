pragma Singleton
import QtQuick
import Quickshell
import qs.services

Singleton {
    id: root

    readonly property string name: Quickshell.env("NIRI_SOCKET") ? "niri" : Quickshell.env("SWAYSOCK") ? "sway" : Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ? "hyprland" : "unknown"
    readonly property var backend: name === "niri" ? Niri : null

    readonly property bool supportsWorkspaces: backend !== null
    readonly property bool supportsFocus: backend !== null
    readonly property bool supportsLayout: backend !== null
    readonly property bool supportsOutputs: backend !== null

    readonly property var workspaces: backend ? backend.workspaces : []
    readonly property var windows: backend ? backend.windows : ({})
    readonly property var focusedWindowId: backend ? backend.focusedWindowId : null
    readonly property var focusedWindow: backend ? backend.focusedWindow : null
    readonly property string focusedOutput: backend ? backend.focusedOutput : ""
    readonly property var layouts: backend ? backend.layouts : []
    readonly property int layoutIndex: backend ? backend.layoutIndex : 0
    readonly property string layoutCode: backend ? backend.layoutCode : ""

    function workspacesOn(output) {
        return backend ? backend.workspacesOn(output) : [];
    }

    function hasWindows(workspaceId) {
        return backend ? backend.hasWindows(workspaceId) : false;
    }
}