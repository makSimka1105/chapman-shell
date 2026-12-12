import QtQuick
import QtQuick.Effects
import Quickshell
import qs.core
import qs.services
import qs.widgets

Label {
    required property real screenHeight
    text: Qt.formatDateTime(clock.date, "HH:mm")
    font.family: Tokens.fontClockFamily
    font.pixelSize: Tokens.lockClock(screenHeight)
    font.letterSpacing: -Tokens.lockClock(screenHeight) * 0.035
    font.weight: Font.DemiBold
    color: Qt.alpha(Qt.tint(Theme.text, Qt.alpha(Theme.accent, 0.32)), 0.86)
    layer.enabled: true
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowBlur: 0.8
        shadowVerticalOffset: Tokens.spacingItem
        shadowColor: "#99000000"
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
}
