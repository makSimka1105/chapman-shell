import QtQuick
import qs.core
import qs.services
import qs.modules.control
import qs.modules.home
import qs.modules.spotlight
import qs.modules.themes

Item {
    id: content

    required property Item notch
    property alias menu: menu
    property alias control: control
    property alias themes: themes
    property alias searchView: searchView
    property alias homeView: homeView

    clip: true

    readonly property alias restZones: restReceiver.zones
    RestView {
        id: restReceiver
        anchors.horizontalCenter: parent.horizontalCenter
        width: notch.restSize.width
        height: notch.restSize.height
        output: notch.output
        opacity: notch.mode === "rest" ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.durationHover
            }
        }
    }

    NotificationView {
        anchors.horizontalCenter: parent.horizontalCenter
        width: notch.notificationSize.width
        height: notch.notificationSize.height
        opacity: notch.mode === "notification" ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.durationNormal
                easing.type: Easing.InCubic
            }
        }
    }

    OsdView {
        anchors.horizontalCenter: parent.horizontalCenter
        width: notch.osdSize.width
        height: notch.osdSize.height
        opacity: notch.mode === "osd" ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.durationQuick
            }
        }
    }

    Item {
        anchors.horizontalCenter: parent.horizontalCenter
        width: notch.reactionSize.width
        height: notch.reactionSize.height
        opacity: notch.mode === "reaction" ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.durationQuick
            }
        }

        Rectangle {
            anchors.centerIn: parent
            width: 25
            height: 14
            radius: 3
            color: "transparent"
            border.color: Theme.charge
            border.width: 2

            Rectangle {
                anchors.left: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 3
                height: 6
                color: Theme.charge
            }
        }

        BoltEmit {
            id: reactionBolt

            anchors.centerIn: parent
            size: 22
            travel: 28
        }

        Connections {
            target: Reactions

            function onTriggered(name) {
                if (notch.mode === "reaction")
                    reactionBolt.emit();
            }
        }
    }

    HomeView {
        id: homeView
        anchors.horizontalCenter: parent.horizontalCenter
        width: notch.homeSize.width
        height: notch.homeSize.height
        output: notch.output
        opacity: notch.mode === "home" ? 1 : 0
        visible: opacity > 0
        onPageRequested: page => notch.panel.open(page)

        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.durationNormal
                easing.type: Easing.InCubic
            }
        }
    }

    PanelMenu {
        id: menu
        panel: notch.panel
        anchors.horizontalCenter: parent.horizontalCenter
        visible: notch.mode === "menu"
    }

    ControlView {
        id: control
        anchors.horizontalCenter: parent.horizontalCenter
        width: implicitWidth
        height: implicitHeight
        opacity: notch.mode === "control" ? 1 : 0
        visible: opacity > 0
        onClosed: notch.panel.back()

        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.durationNormal
                easing.type: Easing.InCubic
            }
        }
    }

    ThemesView {
        id: themes
        anchors.horizontalCenter: parent.horizontalCenter
        width: implicitWidth
        height: implicitHeight
        opacity: notch.mode === "themes" ? 1 : 0
        visible: opacity > 0
        onClosed: notch.panel.back()

        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.durationNormal
                easing.type: Easing.InCubic
            }
        }
    }

    SearchView {
        id: searchView
        anchors.horizontalCenter: parent.horizontalCenter
        width: implicitWidth
        height: implicitHeight
        opacity: notch.mode === "search" ? 1 : 0
        visible: opacity > 0
        onClosed: notch.close()

        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.durationNormal
                easing.type: Easing.InCubic
            }
        }
    }
}
