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
    property string group: ""
    property int index: 0
    property string message
    readonly property alias carousel: carousel

    readonly property bool home: zone === "home"
    readonly property var grid: IslandConfig.data.home
    readonly property var groups: WidgetCatalog.categories.filter(name => WidgetCatalog.kinds.some(entry => entry.category === name && WidgetCatalog.supports(entry.id, root.home)))
    readonly property var showcase: WidgetCatalog.showcase(root.home)
    readonly property var tiles: {
        const result = [];
        for (const kind of WidgetCatalog.kinds) {
            if (!WidgetCatalog.supports(kind.id, root.home) || kind.category !== root.group)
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

    readonly property real contentWidth: width - 2 * 14 - 156 - 16
    readonly property int showcaseColumns: Math.max(2, Math.min(6, Math.floor(contentWidth / (grid.cell.width + grid.gap))))

    onGroupChanged: index = 0

    function show(target) {
        zone = target || zone;
        message = "";
        visible = false;
        visible = true;
    }

    function toggle(target) {
        if (visible)
            visible = false;
        else
            show(target);
    }

    function openGroup(name) {
        group = name;
        index = 0;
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

    Column {
        id: sidebar

        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.margins: 14
        width: 156
        spacing: 2

        Label {
            x: 10
            text: root.home ? "Grid" : "Rest"
            color: Theme.textDim
            font.pixelSize: Tokens.fontCaption
            font.weight: Font.DemiBold
        }

        CatalogGroupRow {
            name: "Featured"
            glyph: "󰅐"
            chosen: root.group === ""
            onClicked: root.openGroup("")
        }

        Repeater {
            model: root.groups

            CatalogGroupRow {
                required property string modelData
                required property int index
                name: modelData
                glyph: WidgetCatalog.icons[WidgetCatalog.categories.indexOf(modelData)]
                chosen: root.group === modelData
                onClicked: root.openGroup(modelData)
            }
        }

        Item { width: 1; height: 8 }

        CatalogGroupRow {
            name: root.home ? "Show rest bar" : "Show grid"
            glyph: root.home ? "󰒅" : "󰍜"
            onClicked: root.show(root.home ? "right" : "home")
        }

        Repeater {
            model: root.home ? [] : ["left", "center", "right"]

            CatalogGroupRow {
                required property string modelData
                name: ["Left", "Center", "Right"][["left", "center", "right"].indexOf(modelData)]
                glyph: "󰓾"
                chosen: root.zone === modelData
                onClicked: root.zone = modelData
            }
        }
    }

    Item {
        id: stage

        anchors.left: sidebar.right
        anchors.leftMargin: 16
        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.top: parent.top
        anchors.topMargin: 14
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 14

        Flickable {
            anchors.fill: parent
            visible: root.group === ""
            contentWidth: width
            contentHeight: showcase.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Controls.ScrollBar.vertical: Controls.ScrollBar {}

            CatalogShowcase {
                id: showcase
                x: (parent.width - width) / 2
                tiles: root.showcase
                cellWidth: root.grid.cell.width
                cellHeight: root.grid.cell.height
                gap: root.grid.gap
                columns: root.showcaseColumns
                onOpened: category => root.openGroup(category)
            }
        }

        CatalogCarousel {
            id: carousel
            anchors.fill: parent
            visible: root.group !== ""
            tiles: root.tiles
            index: root.index
            onMoved: value => root.index = value
        }
    }

    Label {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 6
        text: root.message
        visible: text !== ""
        color: Theme.textDim
        font.pixelSize: Tokens.fontCaption
    }
}
