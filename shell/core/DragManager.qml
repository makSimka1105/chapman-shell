pragma Singleton
import QtQuick
import Quickshell
import qs.services
import "../widgets/grid/GridLayout.js" as Grid

Singleton {
    id: root
    property var payload: null
    readonly property bool active: payload !== null
    property Item sourceItem
    property real pointerX: 0
    property real pointerY: 0
    property var preview: null
    property var cell: null
    property string zone: ""
    property int insertion: -1
    property var screens: ({})
    property var receiver: null
    function register(output, grid, zones) {
        screens = Object.assign({}, screens, { [output]: { grid:grid, zones:zones, output:output } });
    }
    function globalPoint(item, x, y, catalog) {
        const local = item.mapToItem(null,x,y), window = item.Window.window, screen = Quickshell.screens.find(s => s.name === item.Screen.name) ?? Quickshell.screens[0];
        let left = (screen.width-window.width)/2, top = 0;
        if (catalog) {
            const layout = Niri.focusedWindow?.layout;
            if (layout?.tile_pos_in_workspace_view) {
                left = layout.tile_pos_in_workspace_view[0]+layout.window_offset_in_tile[0];
                top = layout.tile_pos_in_workspace_view[1]+layout.window_offset_in_tile[1];
            } else top = (screen.height-window.height)/2;
        }
        return Qt.point(screen.x+left+local.x,screen.y+top+local.y);
    }
    function localPoint(item) {
        const origin=globalPoint(item,0,0,false);
        return Qt.point(pointerX-origin.x,pointerY-origin.y);
    }
    signal settled(int index)

    function start(data, source, x, y) {
        cancel();
        sourceItem = source;
        payload = data;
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
        const x = Math.floor(p.x / (grid.cellWidth + grid.gap)), y = Math.floor(p.y / (grid.cellHeight + grid.gap));
        if (x < 0 || y < 0 || p.x >= grid.width || p.y >= grid.height) { cell = null; preview = null; return; }
        if (cell && cell.col === x && cell.row === y) return;
        cell = {col:x,row:y}; preview = null;
        if (x+w > grid.columns || y+h > grid.rows) return;
        const items = IslandConfig.homeItems.slice();
        const index = payload.from === "grid" ? payload.index : items.length;
        items[index] = Object.assign({}, items[index], {id:payload.kind,col:x,row:y,span:w,rowSpan:h,enabled:true});
        const taken = [{x:x,y:y,w:w,h:h}], displaced = [];
        items.forEach((item,i) => {
            if (i === index) return;
            const sw=item.span ?? 1, sh=item.rowSpan ?? 1;
            if (Grid.overlaps(taken,item.col,item.row,sw,sh)) displaced.push(i);
            else taken.push({x:item.col,y:item.row,w:sw,h:sh});
        });
        for (const i of displaced) {
            const item=items[i], free=Grid.freeCell(taken,grid.columns,0,item.span ?? 1,item.rowSpan ?? 1,grid.rows);
            if (!free) return;
            taken.push(free); items[i]=Object.assign({},item,{col:free.x,row:free.y});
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
            IslandConfig.setHomeItems(preview); Qt.callLater(() => settled(index));
        }
        cancel();
    }
    function cancel() { payload=null; preview=null; cell=null; zone=""; insertion=-1; sourceItem=null; }
}
