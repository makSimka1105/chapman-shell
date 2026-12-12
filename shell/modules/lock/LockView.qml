import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.modules.notch

Item {
    id: root

    property bool busy
    property bool demo
    property string text
    property int failures
    property real openT: 0
    property bool closing
    onClosingChanged: openT = closing ? 0 : 1

    signal edited(string value)
    signal submitted
    signal escaped

    Component.onCompleted: {
        openT = 1;
        password.forceActiveFocus();
    }

    Behavior on openT {
        NumberAnimation {
            duration: Tokens.durationLong
            easing.type: Easing.OutCubic
        }
    }

    LockWallpaper {
        anchors.fill: parent
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.BlankCursor
        onClicked: password.forceActiveFocus()
    }

    Notch {
        anchors.horizontalCenter: parent.horizontalCenter
        output: root.QsWindow.window?.screen?.name ?? ""
        locked: true
    }

    LockClock {
        id: clock
        screenHeight: root.height
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height * 0.38 - height / 2 - (1 - root.openT) * 30
        opacity: Math.min(1, root.openT * 1.6)
    }

    Column {
        id: login

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.height * 0.08
        opacity: Math.max(0, (root.openT - 0.4) / 0.6)
        scale: 0.9 + 0.1 * root.openT
        spacing: Tokens.spacingLarge

        LockLayoutWifi {
            anchors.horizontalCenter: parent.horizontalCenter
        }

        LockPassword {
            id: password
            anchors.horizontalCenter: parent.horizontalCenter
            busy: root.busy
            demo: root.demo
            text: root.text
            failures: root.failures
            onEdited: value => root.edited(value)
            onSubmitted: root.submitted()
            onEscaped: root.escaped()
        }
    }

    LockBatteryMedia {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: clock.bottom
        opacity: Math.max(0, Math.min(1, (root.openT - 0.18) * 1.5))
    }
}
