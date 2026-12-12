import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam
import qs.core
import qs.services

Scope {
    id: root

    property bool demoOpened
    property string typed
    property int failures
    readonly property bool locked: session.locked

    function lock() {
        if (!(Settings.get("features.lock") ?? true))
            return;
        typed = "";
        const english = Compositor.layouts.findIndex(name => name.startsWith("English"));
        if (english >= 0 && english !== Compositor.layoutIndex)
            Spawn.run(["niri", "msg", "action", "switch-layout", String(english)]);
        session.locked = true;
    }

    function demo() {
        if (!(Settings.get("features.lock") ?? true))
            return;
        typed = "";
        demoOpened = true;
    }

    function closeDemo() {
        demoOpened = false;
    }

    PamContext {
        id: pam
        config: "swaylock"
        user: Quickshell.env("USER")

        onPamMessage: {
            if (responseRequired)
                respond(root.typed);
        }

        onCompleted: result => {
            if (result === PamResult.Success) {
                unlock.start();
            } else {
                root.typed = "";
                root.failures++;
            }
        }
    }

    Timer {
        id: unlock
        interval: Tokens.durationLong
        onTriggered: session.locked = false
    }

    WlSessionLock {
        id: session

        WlSessionLockSurface {
            color: "black"

            LockView {
                anchors.fill: parent
                closing: unlock.running
                busy: pam.active || unlock.running
                text: root.typed
                failures: root.failures
                onEdited: value => root.typed = value
                onSubmitted: {
                    if (root.typed !== "" && !pam.active)
                        pam.start();
                }
            }
        }
    }

    PanelWindow {
        screen: Quickshell.screens.find(s => s.name === Compositor.focusedOutput) ?? Quickshell.screens[0]
        visible: root.demoOpened
        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true
        color: "black"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "notch-lock-demo"
        WlrLayershell.keyboardFocus: root.demoOpened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        LockView {
            anchors.fill: parent
            demo: true
            text: root.typed
            failures: root.failures
            onEdited: value => root.typed = value
            onEscaped: root.closeDemo()
        }
    }
}
