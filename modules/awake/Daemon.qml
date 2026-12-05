import QtQuick
import qs.services

QtObject {
    readonly property bool awake: KeepAwake.active
}
