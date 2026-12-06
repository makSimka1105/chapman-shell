import QtQuick
import qs.services
import qs.core

QtObject {
    id: root

    readonly property string style: Settings.get("style.surface") ?? "filled"

    readonly property color surface: style === "outline" ? "transparent" : style === "tinted" ? Theme.cardTint : Theme.cardRaised
    readonly property color card: Qt.alpha(surface, surface.a * Tokens.glassOpacity)
    readonly property color border: style === "outline" ? Theme.faint : "transparent"
    readonly property int borderWidth: style === "outline" ? 1 : 0
}
