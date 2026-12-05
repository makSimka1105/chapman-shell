pragma Singleton
import QtQuick
import Quickshell
import qs.core
import qs.services

Singleton {
    id: root
    property var payload: null
    readonly property bool active: payload !== null
    property Item sourceItem
    property real pointerX: 0
    property real pointerY: 0
    property real grabX: 0
    property real grabY: 0
    property var preview: null
    property var cell: null
    property string zone: ""
    property int insertion: -1
    property var screens: ({})
    property var receiver: null
    function register(output, grid, zones) {
        screens = Object.assign({}, screens, { [output]: { grid:grid, zones:zones, output:output } });
    }
    function globalPoint(item, x, y, centered) {
        const local = item.mapToItem(null,x,y), window = item.Window.window, screen = Quickshell.screens.find(s => s.name === item.Screen.name) ?? Quickshell.screens[0];
        const left = (screen.width-window.width)/2;
        const top = centered ? (screen.height-window.height)/2 : 0;
        return Qt.point(screen.x+left+local.x,screen.y+top+local.y);
    }
    function localPoint(item) {
        const origin=globalPoint(item,0,0,false);
        return Qt.point(pointerX-origin.x,pointerY-origin.y);
    }
    signal settled(int index)
    signal aborted

    function start(data, source, x, y, offsetX, offsetY) {
        cancel();
        sourceItem = source;
        payload = data;
        grabX = offsetX;
        grabY = offsetY;
        move(x,y);
    }
    function move(x,y) {
        if (!active) return;
        pointerX = x; pointerY = y;
        const screen=Quickshell.screens.find(s => x>=s.x && x<s.x+s.width && y>=s.y && y<s.y+s.height);
        const next=screens[screen?.name] ?? null;
        if (next!==receiver) { receiver=next; cell=null; preview=null; zone=""; }
        if (!receiver) return;
        if (payload.rest) targetRest(); else targetGrid();
    }
    onSourceItemChanged: if (active && !sourceItem) cancel()
    Timer {
        interval: 60000; running: root.active
        onTriggered: root.cancel()
    }
    function targetGrid() {
        const grid = receiver.grid;
        if (!grid) return;
        const p = localPoint(grid);
        const w = payload.span, h = payload.rowSpan;
        const x = Math.floor((p.x-grabX) / (grid.cellWidth + grid.gap)), y = Math.floor((p.y-grabY) / (grid.cellHeight + grid.gap));
        if (x < 0 || y < 0 || p.x-grabX >= grid.width || p.y-grabY >= grid.height) { cell = null; preview = null; return; }
        if (cell && cell.col === x && cell.row === y) return;
        cell = {col:x,row:y}; preview = null;
        if (x+w > grid.columns || y+h > grid.rows) return;
        const items = IslandConfig.homeItems.slice();
        const index = payload.from === "grid" ? payload.index : items.length;
        items[index] = Object.assign({}, items[index], {id:payload.kind,col:x,row:y,span:w,rowSpan:h,enabled:true});
        if (payload.from === "catalog" && payload.variant)
            items[index].variant = payload.variant;
        const model = grid.model;
        const target = {col:x,row:y,cols:w,rows:h};
        const others = model.occupancyFor(items).filter(tile => tile.index !== index);
        const displaced = others.filter(tile => model.intersects(target, tile));
        const taken = others.filter(tile => displaced.every(entry => entry.index !== tile.index));
        taken.push(target);
        for (const tile of displaced) {
            const free = model.freeCellTaken(taken, tile.cols, tile.rows);
            if (!free) {
                IslandConfig.layoutBlockReason = "No space for " + (WidgetCatalog.find(tile.id)?.title ?? tile.id);
                return;
            }
            taken.push({col:free.col,row:free.row,cols:tile.cols,rows:tile.rows});
            items[tile.index] = Object.assign({}, items[tile.index], {col:free.col,row:free.row});
        }
        preview=items;
    }
    function targetRest() {
        zone=""; insertion=-1;
        for (const key of ["left","center","right"]) {
            const slot=receiver.zones[key];
            if (!slot) continue;
            const p=localPoint(slot);
            if (p.y<0 || p.y>slot.height || p.x < -5 || p.x>Math.max(12,slot.width)+5) continue;
            zone=key;
            const next=slot.visualOrder.find(s => p.x < s.x+s.planWidth/2);
            insertion=next ? slot.modelIndexes[next.index] : slot.zone.items.length;
            return;
        }
    }
    function drop() {
        if (!active) return;
        if (payload.rest && zone) {
            const rest=Object.assign({},IslandConfig.data.rest);
            const list=rest[zone].items.slice();
            const item=payload.from === "rest" ? rest[payload.zone].items[payload.index] : {id:payload.kind,variant:payload.variant,enabled:true};
            let at=insertion;
            if (payload.from === "rest") {
                const old=payload.zone===zone ? list : rest[payload.zone].items.slice();
                old.splice(payload.index,1);
                rest[payload.zone]=Object.assign({},rest[payload.zone],{items:old});
                if (payload.zone===zone && payload.index<at) at--;
            }
            list.splice(at,0,item); rest[zone]=Object.assign({},rest[zone],{items:list});
            IslandConfig.set("rest",rest);
        } else if (preview) {
            const index=payload.from === "grid" ? payload.index : preview.length-1;
            IslandConfig.layoutBlockReason = "";
            IslandConfig.saveLayout(IslandConfig.layout.withItems(preview)); Qt.callLater(() => settled(index));
        }
        cancel();
    }
    function cancel() { if (active) aborted(); payload=null; preview=null; cell=null; zone=""; insertion=-1; sourceItem=null; grabX=0; grabY=0; }
}
