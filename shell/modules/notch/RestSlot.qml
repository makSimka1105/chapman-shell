import QtQuick
import qs.core
import qs.services

Item {
    id: root

    required property var zone
    required property string zoneKey
    required property var layout
    required property RestWidgets widgets
    property real available: 0
    property real contentWidth: 0
    property bool editing: IslandConfig.restEditing
    property bool animate: false
    property int dragIndex: -1
    property real dragX: 0
    property real dragGrab: 0
    property int resizeIndex: -1
    property real resizeStart: 0
    property real resizeWidth: 0
    property var visualOrder: []

    width: available > 0 ? available : contentWidth
    height: parent ? parent.height : 0
    readonly property string configPath: "rest." + zoneKey + ".items"
    readonly property var modelIndexes: {
        const indexes = [];
        const items = zone.items ?? [];
        for (let index = 0; index < items.length; index++)
            if (items[index].enabled !== false && widgets.has(items[index].id))
                indexes.push(index);
        return indexes;
    }

    Timer {
        interval: 0
        running: root.width > 0 && !root.animate
        onTriggered: root.animate = true
    }

    function naturalWidth(slot) {
        return slot.content.implicitWidth;
    }

    Rectangle {
        anchors.fill: parent
        visible: DragManager.receiver?.zones[root.zoneKey] === root && DragManager.zone === root.zoneKey
        color: Qt.alpha(Theme.accent,0.2); radius: 10
    }
    function baseWidth(slot) {
        if (!slot.content)
            return 0;
        return Math.max(naturalWidth(slot), slot.modelData.minWidth ?? 0);
    }

    function slotBase(slot) {
        return slot.index === resizeIndex ? Math.max(24, resizeWidth) : baseWidth(slot);
    }

    function totalWidth(shown) {
        return shown.reduce((sum, slot) => sum + slotBase(slot), 0) + layout.gap * Math.max(0, shown.length - 1);
    }

    function weakestIndex(shown) {
        let weakest = 0;
        for (let index = 1; index < shown.length; index++)
            if ((shown[index].modelData.priority ?? 0) <= (shown[weakest].modelData.priority ?? 0))
                weakest = index;
        return weakest;
    }

    function shownSlots() {
        const shown = [];
        for (let index = 0; index < repeater.count; index++) {
            const slot = repeater.itemAt(index);
            if (slot === null)
                continue;
            slot.shown = slot.content !== null && (editing || slot.content.present);
            if (slot.shown)
                shown.push(slot);
        }
        return shown;
    }

    function dragOrder(shown) {
        if (dragIndex < 0)
            return shown;
        const dragged = repeater.itemAt(dragIndex);
        if (dragged === null || shown.indexOf(dragged) < 0)
            return shown;
        const others = shown.filter(slot => slot !== dragged);
        let target = 0;
        let cursor = 0;
        for (const slot of others) {
            if (dragX + slotBase(dragged) / 2 <= cursor + slotBase(slot) / 2)
                break;
            target++;
            cursor += slotBase(slot) + layout.gap;
        }
        const order = others.slice();
        order.splice(target, 0, dragged);
        return order;
    }

    function arrange() {
        const shown = shownSlots();
        if (available > 0 && !editing)
            while (shown.length > 0 && totalWidth(shown) > available)
                shown.splice(weakestIndex(shown), 1)[0].shown = false;
        const order = dragOrder(shown);
        visualOrder = order;
        const total = totalWidth(order);
        const growSum = order.reduce((sum, slot) => sum + (slot.modelData.grow ?? 0), 0);
        const spare = available > 0 && growSum > 0 ? Math.max(0, available - total) : 0;
        const used = total + spare;
        const free = Math.max(0, width - used);
        const squeeze = used > width && width > 0 ? width / used : 1;
        let x = zone.justify === "end" ? free : zone.justify === "center" ? free / 2 : 0;
        const extra = zone.justify === "between" && order.length > 1 ? free / (order.length - 1) : 0;
        for (const slot of order) {
            const grow = slot.modelData.grow ?? 0;
            slot.planWidth = (slotBase(slot) + (grow > 0 ? spare * grow / growSum : 0)) * squeeze;
        }
        for (const slot of order) {
            if (slot.index === dragIndex) {
                slot.x = dragX;
                continue;
            }
            slot.x = x;
            x += slot.planWidth + layout.gap + extra;
        }
        contentWidth = used;
    }

    function sameOrder(first, second) {
        return first.length === second.length && first.every((entry, index) => entry === second[index]);
    }

    function commitOrder(order) {
        const positions = order.map(slot => modelIndexes[slot.index]).sort((first, second) => first - second);
        const items = zone.items.slice();
        order.forEach((slot, index) => items[positions[index]] = zone.items[modelIndexes[slot.index]]);
        if (sameOrder(items, zone.items)) {
            arrange();
            return;
        }
        IslandConfig.set(configPath, items);
    }

    function beginDrag(index, localX) {
        if (!editing)
            return;
        const slot = repeater.itemAt(index);
        if (slot === null || !slot.shown)
            return;
        dragIndex = index;
        dragGrab = localX - slot.x;
        dragX = slot.x;
    }

    function moveDrag(localX) {
        if (dragIndex < 0)
            return;
        dragX = Math.max(0, localX - dragGrab);
        arrange();
    }

    function endDrag() {
        if (dragIndex < 0)
            return;
        const order = visualOrder.slice();
        dragIndex = -1;
        commitOrder(order);
    }

    function beginResize(index) {
        if (!editing)
            return;
        const slot = repeater.itemAt(index);
        if (slot === null || !slot.shown)
            return;
        resizeIndex = index;
        resizeStart = slotBase(slot);
        resizeWidth = resizeStart;
    }

    function resizeTo(width) {
        if (resizeIndex < 0)
            return;
        resizeWidth = Math.max(24, width);
        arrange();
    }

    function endResize() {
        if (resizeIndex < 0)
            return;
        const slot = repeater.itemAt(resizeIndex);
        const width = Math.round(resizeWidth);
        resizeIndex = -1;
        if (slot === null)
            return;
        const target = modelIndexes[slot.index];
        const items = zone.items.map((entry, index) => index === target ? Object.assign({}, entry, { minWidth: width }) : entry);
        IslandConfig.set(configPath, items);
    }

    function removeAt(index) {
        if (index < 0 || index >= modelIndexes.length) {
            return;
        }
        const target = modelIndexes[index];
        IslandConfig.set(configPath, zone.items.filter((entry, position) => position !== target));
    }

    function moveSlot(from, to) {
        const order = visualOrder.slice();
        if (from < 0 || from >= order.length || to < 0 || to >= order.length)
            return;
        order.splice(to, 0, order.splice(from, 1)[0]);
        commitOrder(order);
    }

    function widthSlot(index, width) {
        beginResize(index);
        resizeTo(width);
        endResize();
    }

    onAvailableChanged: arrange()
    onWidthChanged: arrange()
    onZoneChanged: Qt.callLater(arrange)
    onModelIndexesChanged: Qt.callLater(arrange)
    onLayoutChanged: arrange()
    onEditingChanged: {
        if (!editing) {
            dragIndex = -1;
            resizeIndex = -1;
        }
        arrange();
    }

    Repeater {
        id: repeater

        model: root.zone.items.filter(entry => entry.enabled !== false && root.widgets.has(entry.id))
        onCountChanged: Qt.callLater(root.arrange)

        Item {
            id: slot

            required property int index
            required property var modelData
            property bool shown: false
            property real planWidth: 0
            readonly property bool dragging: root.dragIndex === index
            readonly property var content: widgetLoader.item

            anchors.verticalCenter: parent.verticalCenter
            width: planWidth
            height: root.height
            visible: shown
            z: dragging ? 2 : 0

            Loader {
                id: widgetLoader

                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                width: slot.modelData.grow > 0 ? parent.width : implicitWidth
                clip: true
                sourceComponent: root.widgets.component(slot.modelData.id)
                onLoaded: root.arrange()

                Binding {
                    target: widgetLoader.item
                    property: "variant"
                    value: slot.modelData.variant ?? ""
                    when: widgetLoader.item !== null
                }

                Connections {
                    target: widgetLoader.item

                    function onPresentChanged() {
                        root.arrange();
                    }

                    function onImplicitWidthChanged() {
                        root.arrange();
                    }

                    function onWidthChanged() {
                        root.arrange();
                    }
                }
            }

            Behavior on x {
                enabled: !slot.dragging && root.animate
                NumberAnimation {
                    duration: Tokens.durationMove
                    easing.type: Easing.OutCubic
                }
            }

            Behavior on width {
                enabled: !slot.dragging && root.animate
                NumberAnimation {
                    duration: Tokens.durationFast
                    easing.type: Easing.OutCubic
                }
            }

            RestEditChrome {
                payload: ({kind:slot.modelData.id,rest:true,from:"rest",zone:root.zoneKey,index:root.modelIndexes[slot.index],variant:slot.modelData.variant ?? ""})
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                width: slot.width
                height: Math.max(26, slot.height - 8)
                visible: root.editing
                onRemoveRequested: root.removeAt(slot.index)
                onDragStarted: sceneX => root.beginDrag(slot.index, root.mapFromItem(null, sceneX, 0).x)
                onDragMoved: sceneX => root.moveDrag(root.mapFromItem(null, sceneX, 0).x)
                onDragEnded: root.endDrag()
                onResizeStarted: root.beginResize(slot.index)
                onResizeMoved: offset => root.resizeTo(root.resizeStart + offset)
                onResizeEnded: root.endResize()
            }
        }
    }
}
