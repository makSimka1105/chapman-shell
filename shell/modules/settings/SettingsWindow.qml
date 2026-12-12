import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import qs.services

FloatingWindow {
    id: root

    property string currentKey: "appearance"
    property string currentPageKey
    property int cursor: -1
    property string query
    property string activeQuery
    property bool restored: false
    property bool touched: false
    property alias page: pageLoader.item

    readonly property var section: catalog.sections.find(candidate => candidate.key === currentKey) ?? catalog.sections[0]
    readonly property int sectionIndex: catalog.sections.findIndex(candidate => candidate.key === currentKey)
    readonly property var activePage: section.pages.find(candidate => candidate.key === currentPageKey) ?? section.pages[0] ?? null
    readonly property var pageOptions: section.pages.map(entry => ({ id: entry.key, label: entry.title }))
    readonly property var found: catalog.search(activeQuery)
    readonly property bool searching: activeQuery !== ""
    readonly property string runtime: Quickshell.env("CHAPMAN_STATE") || Quickshell.env("HOME") + "/.local/state/chapman-shell"

    function show() {
        visible = false;
        visible = true;
    }

    function toggle() {
        if (visible && sidebar.Window.active)
            visible = false;
        else
            show();
    }

    function open(target) {
        const parts = target.split("/");
        touched = true;
        currentKey = parts[0];
        currentPageKey = parts[1] ?? "";
        show();
    }

    function restore(state) {
        restored = true;
        if (touched)
            return;
        if (state.section !== undefined)
            currentKey = state.section;
        currentPageKey = state.page ?? "";
    }

    function remember() {
        if (restored)
            memory.save(currentKey, currentPageKey ?? "");
    }

    function focusSection(key) {
        cursor = catalog.sections.findIndex(candidate => candidate.key === key);
    }

    function step(delta) {
        const index = Math.max(0, Math.min(catalog.sections.length - 1, (cursor < 0 ? 0 : cursor) + delta));
        cursor = index;
    }

    function stepSection(delta) {
        const index = Math.max(0, Math.min(catalog.sections.length - 1, root.sectionIndex + delta));
        const target = catalog.sections[index];
        if (target === undefined)
            return;
        root.focusSection(target.key);
        root.open(target.key);
    }

    function clearQuery() {
        sidebar.clearSearch();
        query = "";
        activeQuery = "";
    }

    function opened() {
        if (searching && found.entries.length > 0) {
            openHit(found.entries[0]);
            return;
        }
        const target = catalog.sections[cursor >= 0 ? cursor : 0];
        if (target !== undefined)
            open(target.key);
    }

    function openHit(hit) {
        clearQuery();
        open(hit.page === "" ? hit.section : hit.section + "/" + hit.page);
    }

    function actionsIn(item, found) {
        if (item === null || item === undefined)
            return found;
        if (typeof item.label === "string" && item.label !== "" && item.visible && item.width > 0)
            found.push(item);
        for (const child of item.children ?? [])
            actionsIn(child, found);
        return found;
    }

    function actionBox(label) {
        const action = actionsIn(root.page, []).find(candidate => candidate.label === label);
        if (action === undefined)
            return null;
        const center = action.mapToItem(root.contentItem, action.width / 2, action.height / 2);
        return { x: Math.round(center.x), y: Math.round(center.y) };
    }

    function namedIn(item, name) {
        if (item === null || item === undefined)
            return null;
        if (item.objectName === name)
            return item;
        for (const child of item.children ?? []) {
            const found = namedIn(child, name);
            if (found !== null)
                return found;
        }
        return null;
    }

    function elementBox(name) {
        const item = namedIn(root.contentItem, name);
        if (item === null)
            return null;
        const corner = item.mapToItem(root.contentItem, 0, 0);
        return { x: Math.round(corner.x), y: Math.round(corner.y), width: Math.round(item.width), height: Math.round(item.height) };
    }

    function handleKey(event) {
        if (event.key === Qt.Key_Escape) {
            if (query !== "")
                clearQuery();
            else
                visible = false;
        } else if (event.key === Qt.Key_Up) {
            step(-1);
        } else if (event.key === Qt.Key_Down) {
            step(1);
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            opened();
        } else if (event.key === Qt.Key_Slash || (event.key === Qt.Key_F && event.modifiers === Qt.ControlModifier)) {
            sidebar.focusSearch();
        } else {
            return;
        }
        event.accepted = true;
    }

    title: Quickshell.env("CHAPMAN_SETTINGS_TITLE") || "chapman-settings"
    implicitWidth: Tokens.settingsWidth
    implicitHeight: Tokens.settingsHeight
    color: Theme.body
    visible: false
    onVisibleChanged: if (visible) Display.refresh()

    IpcHandler {
        target: "modules"

        function install(id: string): void {
            if (shell.lockActive) return;
            ModuleService.install(id);
        }

        function uninstall(id: string): void {
            if (shell.lockActive) return;
            ModuleService.uninstall(id);
        }
    }

    IpcHandler {
        target: "island"

        function edit(on: bool): void {
            if (shell.lockActive) return;
            IslandConfig.homeEditing = on;
        }

        function dragBegin(index: int): void {
            if (shell.lockActive) return;
            if (IslandConfig.editGrid)
                IslandConfig.editGrid.beginDrag(index);
        }

        function dragTo(x: real, y: real): void {
            if (shell.lockActive) return;
            if (IslandConfig.editGrid)
                IslandConfig.editGrid.updateDragTarget(x, y);
        }

        function dragEnd(): void {
            if (shell.lockActive) return;
            if (IslandConfig.editGrid)
                IslandConfig.editGrid.endDrag();
        }

        function resize(index: int, span: int, rowSpan: int): void {
            if (shell.lockActive) return;
            if (IslandConfig.editGrid)
                IslandConfig.editGrid.commitChange(index, { span: span, rowSpan: rowSpan });
        }

        function resizePreview(index: int, span: int, rowSpan: int, row: int): void {
            if (shell.lockActive) return;
            if (IslandConfig.editGrid) {
                const changes = { span: span, rowSpan: rowSpan };
                if (row >= 0)
                    changes.row = row;
                IslandConfig.editGrid.previewSize(index, changes);
            }
        }

        function resizeEnd(): void {
            if (shell.lockActive) return;
            if (IslandConfig.editGrid)
                IslandConfig.editGrid.commitSize();
        }

        function remove(index: int): void {
            if (shell.lockActive) return;
            if (IslandConfig.editGrid)
                IslandConfig.editGrid.removeRequested(index);
        }

        function state(): string {
            const grid = IslandConfig.editGrid;
            return JSON.stringify({
                editing: IslandConfig.homeEditing,
                tiles: IslandConfig.homeItems,
                slots: grid ? grid.slotLayout.slots : [],
                dragIndex: grid ? grid.draggingSourceIndex : -1,
                dragCell: grid ? grid.dragCell : null
            });
        }

        function restEdit(on: bool): void {
            if (shell.lockActive) return;
            IslandConfig.restEditing = on;
        }

        function restState(): string {
            const zones = IslandConfig.restZones;
            const report = {};
            for (const key of ["left", "center", "right"]) {
                const slot = zones ? zones[key] : null;
                const items = IslandConfig.data.rest[key].items ?? [];
                report[key] = {
                    items: items.map(entry => entry.id),
                    slots: slot ? slot.visualOrder.map(slot => ({ id: slot.modelData.id, x: Math.round(slot.x), width: Math.round(slot.planWidth) })) : [],
                    dragIndex: slot ? slot.dragIndex : -1,
                    resizeIndex: slot ? slot.resizeIndex : -1
                };
            }
            report.editing = IslandConfig.restEditing;
            return JSON.stringify(report);
        }

        function restDragBegin(zone: string, index: int, x: real): void {
            if (shell.lockActive) return;
            const slot = IslandConfig.restZones ? IslandConfig.restZones[zone] : null;
            if (slot)
                slot.beginDrag(index, x);
        }

        function restDragMove(zone: string, x: real): void {
            if (shell.lockActive) return;
            const slot = IslandConfig.restZones ? IslandConfig.restZones[zone] : null;
            if (slot)
                slot.moveDrag(x);
        }

        function restDragEnd(zone: string): void {
            if (shell.lockActive) return;
            const slot = IslandConfig.restZones ? IslandConfig.restZones[zone] : null;
            if (slot)
                slot.endDrag();
        }

        function restResize(zone: string, index: int, width: real): void {
            if (shell.lockActive) return;
            const slot = IslandConfig.restZones ? IslandConfig.restZones[zone] : null;
            if (slot)
                slot.widthSlot(index, width);
        }

        function restRemove(zone: string, index: int): void {
            if (shell.lockActive) return;
            const slot = IslandConfig.restZones ? IslandConfig.restZones[zone] : null;
            if (slot)
                slot.removeAt(index);
        }
    }

    IpcHandler {
        target: "style"

        function state(): string {
            return JSON.stringify({
                section: root.currentKey,
                page: root.currentPageKey ?? "",
                theme: Theme.name,
                accent: Theme.accent.toString(),
                light: Theme.light,
                surface: Settings.get("style.surface") ?? "filled",
                spacing: Settings.get("style.spacing") ?? 1,
                radius: Settings.get("style.radius") ?? 1,
                motion: IslandConfig.get("motion.speed") ?? 1,
                notice: Appearance.notice,
                tokens: {
                    spacingMedium: Tokens.spacingMedium,
                    radiusCard: Tokens.radiusCard,
                    durationMove: Tokens.durationMove,
                    rowHeight: Tokens.settingsRowHeight,
                    segmentWidth: Tokens.settingsSegmentWidth
                }
            });
        }

        function box(id: string): string {
            const box = root.elementBox(id);
            return JSON.stringify(box === null ? { found: false, id: id } : Object.assign({ found: true, id: id }, box));
        }
    }

    IpcHandler {
        target: "presets"

        function list(): string {
            return JSON.stringify({ ok: true, presets: IslandConfig.presets.map(entry => ({ name: entry.name, created: entry.created })), undo: IslandConfig.canUndo });
        }

        function save(name: string): string {
            if (shell.lockActive) return JSON.stringify({ ok: false, error: "locked" });
            return JSON.stringify(IslandConfig.savePreset(name));
        }

        function apply(name: string, confirm: bool): string {
            if (shell.lockActive) return JSON.stringify({ ok: false, error: "locked" });
            return JSON.stringify(IslandConfig.applyPreset(name, confirm));
        }

        function remove(name: string): string {
            if (shell.lockActive) return JSON.stringify({ ok: false, error: "locked" });
            return JSON.stringify(IslandConfig.removePreset(name));
        }

        function undo(): string {
            if (shell.lockActive) return JSON.stringify({ ok: false, error: "locked" });
            return JSON.stringify(IslandConfig.undoPreset());
        }

        function confirmState(name: string): string {
            if (IslandConfig.findPreset(name) === null)
                return "none";
            return IslandConfig.presetConfirm === name ? "confirm" : "apply";
        }

        function buttonBox(label: string): string {
            const box = root.actionBox(label);
            return JSON.stringify(box === null ? { ok: false, error: "button not found", label: label } : { ok: true, label: label, x: box.x, y: box.y });
        }
    }

    Item {
        anchors.fill: parent
        focus: true

        Keys.onPressed: event => root.handleKey(event)

        SettingsCatalog {
            id: catalog
        }

        SettingsMemory {
            id: memory
            path: root.runtime + "/settings-ui.json"
            onLoaded: state => root.restore(state)
        }

        Rectangle {
            id: rail

            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.margins: Tokens.marginPanel
            width: Tokens.settingsSidebarWidth - 2 * Tokens.marginPanel
            radius: Tokens.radiusCard
            color: Theme.card
        }

        SettingsSidebar {
            id: sidebar
            anchors.left: rail.left
            anchors.right: rail.right
            anchors.top: rail.top
            anchors.bottom: rail.bottom
            anchors.margins: Tokens.marginTight
            sections: catalog.sections
            current: root.currentKey
            cursor: root.cursor
            onSearchEdited: text => root.query = text
            onPicked: key => {
                root.focusSection(key);
                root.currentKey = key;
            }
            onSubmitted: root.opened()
        }

        Flickable {
            id: scroller
            anchors.left: rail.right
            anchors.leftMargin: Tokens.marginPanel
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            contentWidth: width
            contentHeight: (root.searching ? hits.height : (pageLoader.item ? pageLoader.item.height : 0)) + Tokens.marginLarge
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            Loader {
                id: pageLoader

                x: (scroller.width - width) / 2
                width: Math.min(Tokens.settingsPageWidth, scroller.width - 2 * Tokens.marginField)
                active: root.visible
                visible: !root.searching
                sourceComponent: Component {
                    SettingsPage {
                        width: pageLoader.width
                        section: root.section
                        activePage: root.activePage
                        pageOptions: root.pageOptions
                        canBack: root.sectionIndex > 0
                        canForward: root.sectionIndex >= 0 && root.sectionIndex < catalog.sections.length - 1
                        onPagePicked: id => root.currentPageKey = id
                        onStepped: delta => root.stepSection(delta)
                    }
                }
            }

            SettingsResults {
                id: hits
                x: (scroller.width - width) / 2
                width: Math.min(Tokens.settingsPageWidth, scroller.width - 2 * Tokens.marginField)
                visible: root.searching
                found: root.found
                onOpenHit: hit => root.openHit(hit)
            }
        }

        Connections {
            target: root

            function onCurrentKeyChanged() {
                scroller.contentY = 0;
                if (page)
                    page.play();
                root.remember();
            }

            function onCurrentPageKeyChanged() {
                if (page)
                    page.play();
                root.remember();
            }

            function onQueryChanged() {
                debounce.restart();
            }

            function onVisibleChanged() {
                if (!root.visible)
                    return;
                root.clearQuery();
                root.focusSection(root.currentKey);
                root.remember();
            }
        }

        Timer {
            id: debounce
            interval: 150
            onTriggered: root.activeQuery = root.query
        }
    }
}
