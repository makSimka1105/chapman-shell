pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import qs.core

Singleton {
    id: root

    readonly property bool enabled: Settings.get("features.notifications") ?? true
    property var queue: []
    readonly property bool dnd: Settings.get("notifications.dnd") ?? false
    readonly property var dndTimer: Settings.get("notifications.dndTimer") ?? ({})
    readonly property double expiry: dndTimer.expiry ?? 0
    readonly property string mode: dndTimer.mode ?? "indefinite"
    property double now: Date.now()
    readonly property int remaining: dnd ? Math.max(0, Math.ceil((expiry - now) / 1000)) : 0
    readonly property real progress: remaining ? remaining / Math.ceil(dndTimer.duration / 1000) : 0
    property int bypassCount: 0

    onDndChanged: if (!dnd) {
        bypassCount = 0;
        Qt.callLater(clearStoppedTimer);
    }

    function clearStoppedTimer() {
        if (!dnd && Settings.isOverride("notifications.dndTimer"))
            Settings.reset("notifications.dndTimer");
    }
    readonly property var history: server.item ? server.item.trackedNotifications.values : []
    readonly property var current: queue[0] ?? null

    function timeoutFor(notification) {
        if (notification.urgency === NotificationUrgency.Critical)
            return Settings.get("notifications.timeout.critical") ?? 5000;
        if (notification.urgency === NotificationUrgency.Low)
            return Settings.get("notifications.timeout.low") ?? 1500;
        return Settings.get("notifications.timeout.normal") ?? 2500;
    }

    function startTimer(duration, mode) {
        now = Date.now();
        Settings.set("notifications.dndTimer", { expiry: duration ? now + duration : 0, duration, mode });
        Settings.set("notifications.dnd", true);
    }

    function toggleDnd() {
        if (dnd)
            Settings.set("notifications.dnd", false);
        else
            startTimer(0, "indefinite");
    }

    Timer {
        running: root.dnd && root.expiry > 0
        repeat: true
        triggeredOnStart: true
        interval: 1000
        onTriggered: {
            root.now = Date.now();
            if (root.expiry > 0 && root.expiry <= root.now)
                Settings.set("notifications.dnd", false);
        }
    }

    function next() {
        queue = queue.slice(1);
    }

    function activate(notification) {
        notification.actions.find(a => a.identifier === "default")?.invoke();
        notification.dismiss();
    }

    function clear() {
        for (const item of history.slice())
            item.dismiss();
        queue = [];
    }

    function forget(notification) {
        queue = queue.filter(n => n && n !== notification);
    }

    Loader {
        id: server
        active: root.enabled
        sourceComponent: NotificationServer {
            keepOnReload: false
            bodySupported: true
            imageSupported: true
            actionsSupported: true
            persistenceSupported: true
            onNotification: notification => {
                notification.tracked = true;
                notification.closed.connect(() => root.forget(notification));
                const critical = notification.urgency === NotificationUrgency.Critical;
                if (root.dnd && critical)
                    root.bypassCount++;
                if (!root.dnd || critical)
                    root.queue = [...root.queue, notification];
            }
        }
    }

    FileView {
        path: (Quickshell.env("CHAPMAN_STATE") || Quickshell.env("HOME") + "/.local/state/chapman-shell") + "/dnd"
        blockLoading: true
        printErrors: false
        onLoaded: {
            if (text().trim() === "1" && !Settings.isOverride("notifications.dnd"))
                Settings.set("notifications.dnd", true);
        }
    }
}
