import QtQuick
import "."

QtObject {
    Component.onCompleted: Vpnbon.hosted = true
    Component.onDestruction: Vpnbon.hosted = false
}