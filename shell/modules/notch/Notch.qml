import QtQuick
import qs.core
import qs.services
import qs.widgets
import qs.modules.home

Item {
    id: root

    property bool locked
    enabled: !locked
    onLockedChanged: if (locked) close()

    required property string output
    property string state: "rest"
    property bool pinned
    readonly property string mode: locked ? (Reactions.any ? "reaction" : "rest") : DragManager.active ? (DragManager.payload.rest ? "rest" : "home") : IslandConfig.restEditing ? "rest" : state === "menu" || state === "control" || state === "themes" || state === "search" ? state : Notifications.current ? "notification" : Osd.active && state === "rest" ? "osd" : Reactions.any && state === "rest" ? "reaction" : state

    readonly property int restWidth: typeof IslandConfig.data.rest.layout.width === "number" ? IslandConfig.data.rest.layout.width : IslandConfig.data.size.restWidth > 0 ? IslandConfig.data.size.restWidth : 340
    readonly property int restHeight: IslandConfig.data.size.restHeight > 0 ? IslandConfig.data.size.restHeight : 40
    readonly property size restSize: Qt.size(restWidth, restHeight)
    readonly property size homeSize: Qt.size(content.homeView.implicitWidth, content.homeView.implicitHeight)
    readonly property size notificationSize: Qt.size(480, 104)
    readonly property size osdSize: Qt.size(300, 56)
    readonly property size reactionSize: Qt.size(96, 44)
    readonly property real maxHeight: 700
    readonly property var sizes: ({
            rest: restSize,
            home: homeSize,
            notification: notificationSize,
            osd: osdSize,
            reaction: reactionSize
        })
    readonly property var radii: ({
            rest: 20,
            home: 36,
            notification: 30,
            osd: 24,
            reaction: 22,
            control: 32,
            themes: 36,
            menu: 32,
            search: 36
        })
    readonly property real widest: Math.max(restWidth, homeSize.width, notificationSize.width, content.control.implicitWidth, content.themes.implicitWidth, content.searchView.implicitWidth)
    readonly property size goal: mode === "menu" ? Qt.size(content.menu.implicitWidth, content.menu.implicitHeight) : mode === "control" ? Qt.size(content.control.implicitWidth, content.control.implicitHeight) : mode === "themes" ? Qt.size(content.themes.implicitWidth, content.themes.implicitHeight) : mode === "search" ? Qt.size(content.searchView.implicitWidth, content.searchView.implicitHeight) : sizes[mode]

    readonly property int morphDuration: Tokens.durationSlow
    readonly property bool hoverOpen: IslandConfig.data.behavior.hoverOpen
    property real radius: motion.currentTopLeftRadius
    property real squash: 1
    property real detach: state === "search" || IslandConfig.data.shape === "island" ? 1 : 0
    readonly property real detachOffset: Math.max(0, detach) * Tokens.islandDetachGap * (state === "search" ? 1 : 0.5)
    readonly property real flare: mode === "rest" ? 9 : mode === "home" ? 26 : 18
    readonly property real swell: press.pressed ? 1 - 4 / Math.max(goal.width, goal.height) : hover.hovered ? 1 + 6 / Math.max(goal.width, goal.height) : 1

    property bool keyboardNavigation: false
    readonly property bool menuFocused: content.menu.activeFocus && Window.active
    readonly property alias panel: registry
    PanelRegistry {
        id: registry
        onRouteChanged: {
            closeDelay.stop();
            if (route !== "menu") content.menu.focus = false;
            if (route !== "home" && route !== "menu" && !stack.includes("menu"))
                root.keyboardNavigation = false;
            if (!route) {
                root.keyboardNavigation = false;
                root.pinned = false;
                root.state = "rest";
            } else if (route === "home" || route === "menu" || route === "themes") {
                root.state = route;
                if (route === "home" && root.keyboardNavigation) {
                    content.homeView.forceActiveFocus();
                } else if (route === "menu") {
                    root.keyboardNavigation = true;
                    root.pinned = true;
                    content.menu.forceActiveFocus();
                } else if (route === "themes") {
                    root.pinned = true;
                    content.themes.open();
                }
            } else {
                content.control.page = route === "limits" ? "usage" : route;
                root.state = "control";
                content.control.forceActiveFocus();
            }
        }
    }

    onStateChanged: {
        if (state === "home") registry.open("home");
        else if (state === "rest" && registry.route) registry.close();
    }

    Keys.onEscapePressed: event => {
        if (state === "home") registry.back();
        else event.accepted = false;
    }

    function toggleSearch(query) {
        if (state === "search") {
            close();
            return;
        }
        closeDelay.stop();
        registry.close();
        pinned = true;
        state = "search";
        content.searchView.open(query);
    }

    function close() {
        pinned = false;
        state = "rest";
    }

    width: motion.currentWidth
    height: motion.currentHeight
    onModeChanged: if (IslandConfig.data.motion.squash) squashAnimation.restart()

    readonly property var motionTarget: ({
            width: goal.width,
            height: goal.height,
            offsetAlong: 0,
            offsetCross: 0,
            topLeftRadius: radii[mode],
            topRightRadius: radii[mode],
            bottomLeftRadius: radii[mode],
            bottomRightRadius: radii[mode]
        })

    onMotionTargetChanged: motion.setTarget(motionTarget)
    Component.onCompleted: motion.snapTo(motionTarget)

    VectorSpringMotion {
        id: motion
    }

    Behavior on detach {
        NumberAnimation {
            duration: Tokens.durationMove
            easing.type: Easing.OutBack
            easing.overshoot: Tokens.overshootSoft
        }
    }


    SequentialAnimation {
        id: squashAnimation
        NumberAnimation {
            target: root
            property: "squash"
            to: 0.9
            duration: root.morphDuration / 3
            easing.type: Easing.OutQuad
        }
        NumberAnimation {
            target: root
            property: "squash"
            to: 1
            duration: root.morphDuration * 2 / 3
            easing.type: Easing.OutBack
            easing.overshoot: Tokens.overshootStrong
        }
    }

    Timer {
        id: notificationTimer
        running: root.mode === "notification" && !hover.hovered
        interval: Notifications.current ? Notifications.timeoutFor(Notifications.current) : 0
        onTriggered: Notifications.next()
    }

    Connections {
        target: Notifications
        function onCurrentChanged() {
            notificationTimer.restart();
        }
    }

    Timer {
        id: openDelay
        interval: IslandConfig.data.behavior.hoverDelay
        onTriggered: if (root.state === "rest" && !IslandConfig.restEditing) root.state = "home"
    }

    Timer {
        id: closeDelay
        interval: root.holdAfterDrop ? IslandConfig.data.behavior.postDropHold : root.state === "control" || root.state === "themes" || root.state === "search" ? 700 : IslandConfig.data.behavior.closeDelay
        onTriggered: {
            if (IslandConfig.homeEditing)
                return;
            if (!root.pinnedBeforeDrop)
                root.pinned = false;
            if (!root.pinned && !content.control.typing)
                root.state = "rest";
            root.holdAfterDrop = false;
        }
    }

    property bool holdAfterDrop: false
    readonly property alias chromeRight: chrome.rightChrome
    readonly property alias chromeBottom: chrome.bottomChrome
    property bool pinnedBeforeDrop: false

    Connections {
        target: DragManager

        function onSettled(index) {
            root.pinnedBeforeDrop = root.pinned;
            root.holdAfterDrop = true;
            root.pinned = true;
            root.state = "home";
            closeDelay.restart();
        }
    }

    HoverHandler {
        id: hover
        onHoveredChanged: {
            if (hovered) {
                closeDelay.stop();
                if (root.hoverOpen)
                    openDelay.restart();
            } else {
                openDelay.stop();
                closeDelay.restart();
            }
        }
    }

    MouseArea {
        id: press
        anchors.fill: parent
        onClicked: {
            if (root.mode === "notification")
                Notifications.activate(Notifications.current);
            else if (root.mode === "home")
                root.pinned = !root.pinned;
            else if (root.mode === "rest") {
                if (IslandConfig.restEditing)
                    IslandConfig.restEditing = false;
                else
                    root.state = "home";
            }
        }
    }

    NotchBody {
        id: visual
        anchors.fill: parent
        radius: root.radius
        baseFlare: root.flare
        detach: Math.min(1, Math.max(0, root.detach))
        squash: root.squash
        targetSwell: root.swell
    }

    HomeChrome {
        id: chrome
        anchors.fill: parent
    }

    NotchContent {
        id: content
        notch: root
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width * root.squash * visual.swell
        height: parent.height * visual.swell
    }
}
