import QtQuick
import "."

QtObject {
    Component.onCompleted: Ipad.hosted = true
    Component.onDestruction: Ipad.hosted = false
}
