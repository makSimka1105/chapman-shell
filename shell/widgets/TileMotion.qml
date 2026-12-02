pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property int swapOut: 120
    readonly property int swapIn: 180
    readonly property int press: 100
    readonly property int release: 180
    readonly property int hover: 120
    readonly property int appear: 280
    readonly property int disappear: 150
    readonly property int stagger: 40

    readonly property real pressScale: 0.94
    readonly property real hoverScale: 1.03
    readonly property real hoverOverlay: 0.06
    readonly property real appearFrom: 0.7
    readonly property real disappearTo: 0.85
    readonly property real overshoot: 1.2

    readonly property int spring: 3
    readonly property real damping: 0.3
}
