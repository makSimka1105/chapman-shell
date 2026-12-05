import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
import qs.widgets
import qs.modules.home
import qs.modules.notch

PanelWindow {
    id: overlay
    screen: Quickshell.screens.find(s => s.name === DragManager.receiver?.output) ?? Quickshell.screens[0]
    visible: DragManager.active
    anchors { left: true; right: true; top: true; bottom: true }
    exclusiveZone: -1
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "chapman-widget-drag"
    HomeWidgets { id: home }
    RestWidgets { id: rest; output: overlay.screen.name }
    Item {
        id: surface
        anchors.fill: parent
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onPositionChanged: mouse => { DragManager.move(overlay.screen.x+mouse.x,overlay.screen.y+mouse.y); }
            onReleased: DragManager.drop()
        }
        Item {
            readonly property var payload: DragManager.payload
            readonly property var local: Qt.point(DragManager.pointerX-overlay.screen.x,DragManager.pointerY-overlay.screen.y)
            x: local.x - DragManager.grabX; y: local.y - DragManager.grabY
            width: payload?.rest ? 72 : (payload?.span ?? 1)*(IslandConfig.data.home.cell.width+IslandConfig.data.home.gap)-IslandConfig.data.home.gap
            height: payload?.rest ? 36 : (payload?.rowSpan ?? 1)*(IslandConfig.data.home.cell.height+IslandConfig.data.home.gap)-IslandConfig.data.home.gap
            opacity: 0.82; scale: 1.05
            Rectangle { anchors.fill: parent; anchors.margins: -3; radius: 14; color: "#77000000" }
            Loader {
                anchors.fill: parent; enabled: false; active: !!parent.payload && !parent.payload.rest
                sourceComponent: home.delegate
                onLoaded: item.tileData=Qt.binding(() => {
                    const payload = DragManager.payload;
                    const variant = payload?.from === "grid" ? IslandConfig.homeItems[payload.index]?.variant : payload?.variant;
                    return { id: payload?.kind ?? "", span: payload?.span, rowSpan: payload?.rowSpan, variant: variant ?? "" };
                })
            }
            Loader {
                anchors.centerIn: parent; enabled: false; active: !!parent.payload?.rest
                sourceComponent: active ? rest.component(parent.payload.kind) : null
                onLoaded: if ("variant" in item) item.variant=DragManager.payload.variant ?? ""
            }
            Label { anchors.top: parent.bottom; text: "No space"; visible: DragManager.cell !== null && !DragManager.preview }
        }
    }
}
