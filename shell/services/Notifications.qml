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
    readonly property var history: server.item ? server.item.trackedNotifications.values : []
    readonly property var current: queue[0] ?? null

    function timeoutFor(notification) {
        if (notification.urgency === NotificationUrgency.Critical)
            return Settings.get("notifications.timeout.critical") ?? 5000;
        if (notification.urgency === NotificationUrgency.Low)
            return Settings.get("notifications.timeout.low") ?? 1500;
        return Settings.get("notifications.timeout.normal") ?? 2500;
    }

    function toggleDnd() {
        Settings.set("notifications.dnd", !dnd);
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
                if (!root.dnd || notification.urgency === NotificationUrgency.Critical)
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
