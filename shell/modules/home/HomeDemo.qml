import QtQuick
import "system" as System

QtObject {
    property Component clock: Component { ClockFace {} }
    property Component notifications: Component { System.NotificationsTile {} }
    property Component settings: Component { System.SettingsLinksTile {} }

    function demoComponent(id, variant, rest) {
        if (id === "clock")
            return !rest || variant === "with-date" || variant === "without-date" ? clock : null;
        if (rest)
            return null;
        if (variant !== "2x2" && variant !== "3x3")
            return null;
        if (id === "notifications")
            return notifications;
        if (id === "settings")
            return settings;
        return null;
    }
}
