import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import qs.core
import qs.services
import qs.widgets
import qs.modules.home
import qs.modules.notch
import "../../widgets/grid/GridLayout.js" as Grid

FloatingWindow {
    id: root

    property string zone: "home"
    property string category: ""
    property string message

    readonly property bool home: zone === "home"
    readonly property var grid: IslandConfig.data.home
    readonly property string filter: search.text.toLowerCase()
    readonly property var categories: WidgetCatalog.categories.filter(name => WidgetCatalog.kinds.some(entry => entry.category === name && WidgetCatalog.supports(entry.id, root.home)))
    readonly property var tiles: {
        const result = [];
        for (const kind of WidgetCatalog.kinds) {
            if (!WidgetCatalog.supports(kind.id, root.home))
                continue;
            if (root.category !== "" && kind.category !== root.category)
                continue;
            if (root.filter !== "" && !(kind.title + " " + kind.description + " " + kind.id).toLowerCase().includes(root.filter))
                continue;
            if (root.home)
                for (const size of kind.sizes) {
                    const dims = size.split("x").map(Number);
                    result.push({ kind: kind, size: size, span: dims[0], rowSpan: dims[1], variant: "", rest: false });
                }
            else
                for (const variant of kind.restVariant)
                    result.push({ kind: kind, size: variant === "" ? "1x1" : variant, span: 1, rowSpan: 1, variant: variant, rest: true });
        }
        return result;
    }

    function show(target) {
        zone = target || zone;
        message = "";
        search.text = "";
        visible = false;
        visible = true;
        search.forceActiveFocus();
    }

    function toggle(target) {
        if (visible)
            visible = false;
        else
            show(target);
    }

    function insert(target, id, variant) {
        const entry = WidgetCatalog.find(id);
        if (!entry || !WidgetCatalog.supports(id, target === "home"))
            return;
        if (target === "home") {
            const size = variant || entry.sizes[0];
            if (!entry.sizes.includes(size))
                return;
            const [w, h] = size.split("x").map(Number);
            const taken = IslandConfig.homeItems.map(i => ({ x: i.col, y: i.row, w: i.span ?? 1, h: i.rowSpan ?? 1 }));
            const cell = Grid.freeCell(taken, grid.columns, 0, w, h, grid.rows);
            if (!cell) {
                message = "No space";
                return;
            }
            IslandConfig.setHomeItems([...IslandConfig.homeItems, { id, enabled: true, col: cell.x, row: cell.y, span: w, rowSpan: h }]);
        } else {
            if (!["left", "center", "right"].includes(target))
                return;
            const path = "rest." + target + ".items";
            const value = variant || entry.restVariant[0];
            if (!entry.restVariant.includes(value))
                return;
            IslandConfig.set(path, [...IslandConfig.get(path), { id, enabled: true, variant: value }]);
        }
        message = "Added: " + entry.title;
    }

    title: Quickshell.env("CHAPMAN_CATALOG_TITLE") || "chapman-catalog"
    implicitWidth: 780
    implicitHeight: 560
    color: Theme.body
    visible: false

    Shortcut {
        sequence: "Escape"
        enabled: DragManager.active
        onActivated: DragManager.cancel()
    }

    HomeWidgets { id: homeWidgets }
    RestWidgets { id: restWidgets; output: Compositor.focusedOutput }

    component Tab: Label {
        id: tab
        property bool chosen
        signal clicked
        color: tab.chosen ? Theme.accent : Theme.textDim
        font.weight: tab.chosen ? Font.DemiBold : Font.Normal
        font.pixelSize: Tokens.fontBody
        MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: tab.clicked() }
    }

    Column {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10

        Keys.onEscapePressed: root.visible = false

        Controls.TextField {
            id: search
            width: parent.width
            placeholderText: "Search widgets"
        }

        Row {
            spacing: 14

            Tab { text: "Grid"; chosen: root.home; onClicked: root.show("home") }
            Tab { text: "Rest"; chosen: !root.home; onClicked: root.show("right") }
            Item { width: 8; height: 1 }
            Repeater {
                model: root.home ? root.categories : ["left", "center", "right"]
                Tab {
                    required property string modelData
                    required property int index
                    text: root.home ? modelData : ["left", "center", "right"][index]
                    chosen: root.home ? root.category === modelData : root.zone === modelData
                    onClicked: {
                        if (!root.home)
                            root.zone = modelData;
                        else
                            root.category = root.category === modelData ? "" : modelData;
                    }
                }
            }
        }

        Flickable {
            width: parent.width
            height: parent.height - y
            contentWidth: width
            contentHeight: flow.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Controls.ScrollBar.vertical: Controls.ScrollBar {}

            Flow {
                id: flow
                width: parent.width
                spacing: 14

                Repeater {
                    model: root.tiles

                    Item {
                        id: cell

                        required property var modelData
                        width: modelData.rest ? Math.max(56, natural.width) : modelData.span * (root.grid.cell.width + root.grid.gap) - root.grid.gap
                        height: modelData.rest ? 36 : modelData.rowSpan * (root.grid.cell.height + root.grid.gap) - root.grid.gap

                        Loader {
                            anchors.fill: parent
                            enabled: false
                            active: !cell.modelData.rest
                            sourceComponent: homeWidgets.delegate
                            onLoaded: item.tileData = Qt.binding(() => ({ id: cell.modelData.kind.id, span: cell.modelData.span, rowSpan: cell.modelData.rowSpan }))
                        }

                        Loader {
                            id: natural
                            anchors.centerIn: parent
                            enabled: false
                            active: cell.modelData.rest
                            sourceComponent: active ? restWidgets.component(cell.modelData.kind.id) : null
                            onLoaded: {
                                if ("variant" in item)
                                    item.variant = Qt.binding(() => cell.modelData.variant);
                                if ("moduleId" in item)
                                    item.moduleId = cell.modelData.kind.id;
                            }
                        }

                        WidgetDragHandler {
                            payload: ({ kind: cell.modelData.kind.id, span: cell.modelData.span, rowSpan: cell.modelData.rowSpan, rest: cell.modelData.rest, variant: cell.modelData.variant, from: "catalog" })
                        }
                    }
                }
            }
        }

        Label {
            width: parent.width
            text: root.message
            visible: text !== ""
            color: Theme.textDim
            font.pixelSize: Tokens.fontCaption
        }
    }
}
