import QtQuick
import qs.services
import qs.core

QtObject {
    id: root

    readonly property string style: Settings.get("style.surface") ?? "filled"

    readonly property color card: style === "outline" ? "transparent" : style === "tinted" ? Qt.alpha(Theme.accent, 0.12) : Qt.alpha(Theme.text, 0.07)
    readonly property color border: style === "outline" ? Theme.faint : "transparent"
    readonly property int borderWidth: style === "outline" ? 1 : 0
}
