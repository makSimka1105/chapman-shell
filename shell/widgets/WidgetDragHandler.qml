import QtQuick
import qs.core

DragHandler {
    id: handler
    required property var payload
    target: null
    onGrabChanged: (transition, point) => {
        const p = DragManager.globalPoint(parent,point.position.x,point.position.y,payload.from === "catalog");
        if (transition === PointerDevice.GrabExclusive)
            DragManager.start(payload, parent, p.x, p.y, point.position.x, point.position.y);
        else if (DragManager.sourceItem === parent) {
            if (transition === PointerDevice.UngrabExclusive) { DragManager.move(p.x,p.y); DragManager.drop(); }
            else if (transition === PointerDevice.CancelGrabExclusive) DragManager.cancel();
        }
    }
    onCentroidChanged: if (active && DragManager.sourceItem === parent) {
        const p = DragManager.globalPoint(parent,centroid.position.x,centroid.position.y,payload.from === "catalog");
        DragManager.move(p.x,p.y);
    }
}
