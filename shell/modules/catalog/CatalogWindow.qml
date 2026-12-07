import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import qs.core
import qs.services
import qs.widgets
import qs.modules.home
import qs.modules.notch

FloatingWindow {
    id: root

    property string zone: "home"
    property string message

    readonly property bool home: zone === "home"
    readonly property var grid: IslandConfig.data.home
    readonly property var showcase: WidgetCatalog.showcase(true)
    readonly property var gridSections: sectionsFor(false)
    readonly property var restSections: sectionsFor(true)

    function tilesFor(category, restMode) {
        const result = [];
        for (const kind of WidgetCatalog.kinds) {
            if (!WidgetCatalog.supports(kind.id, restMode ? false : true) || kind.category !== category)
                continue;
            if (!restMode)
                for (const size of kind.sizes) {
                    const [dimensions, variant = ""] = size.split(":");
                    const dims = dimensions.split("x").map(Number);
                    result.push({ kind: kind, size: size, span: dims[0], rowSpan: dims[1], variant: variant, rest: false });
                }
            else
                for (const variant of kind.restVariant)
                    result.push({ kind: kind, size: variant === "" ? "1x1" : variant, span: 1, rowSpan: 1, variant: variant, rest: true });
        }
        return result;
    }

    function sectionsFor(restMode) {
        return WidgetCatalog.categories
            .map(name => ({ name: name, tiles: tilesFor(name, restMode) }))
            .filter(section => section.tiles.length > 0);
    }

    readonly property var current: null
    property alias pageView: pageLoader.item

    readonly property real contentWidth: width - 2 * 14 - 156 - 16
    readonly property int showcaseColumns: Math.max(2, Math.min(6, Math.floor(contentWidth / ((grid.cell?.width ?? 58) + (grid.gap ?? 8)))))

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

    function scrollTo(key) {
        if (pageView)
            pageView.scrollTo(key);
    }

    function insert(target, id, variant) {
        const entry = WidgetCatalog.find(id);
        if (!entry || !WidgetCatalog.supports(id, target === "home"))
            return;
        if (target === "home") {
            const size = variant || entry.sizes[0];
            if (!entry.sizes.includes(size))
                return;
            const [dimensions, homeVariant] = size.split(":");
            const [w, h] = dimensions.split("x").map(Number);
            const cell = IslandConfig.layout.freeCell(w, h, -1);
            if (!cell) {
                message = "No space";
                return;
            }
            const item = { id, enabled: true, col: cell.col, row: cell.row, span: w, rowSpan: h };
            if (homeVariant)
                item.variant = homeVariant;
            IslandConfig.saveLayout(IslandConfig.layout.withItems([...IslandConfig.homeItems, item]));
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
    implicitWidth: 900
    implicitHeight: 560
    color: Theme.body
    visible: false

    Column {
        id: sidebar

        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.margins: 14
        width: 156
        spacing: 2

        CatalogGroupRow {
            name: "Featured"
            glyph: "󰅐"
            chosen: pageView ? pageView.atTop : false
            onClicked: root.scrollTo("featured")
        }

        Repeater {
            model: root.gridSections

            CatalogGroupRow {
                required property var modelData
                name: modelData.name
                glyph: WidgetCatalog.icons[WidgetCatalog.categories.indexOf(modelData.name)]
                onClicked: root.scrollTo("grid:" + modelData.name)
            }
        }

        Item { width: 1; height: 10 }

        CatalogGroupRow {
            name: "Rest"
            glyph: "󰒅"
            onClicked: root.scrollTo("rest")
        }

        Repeater {
            model: root.restSections

            CatalogGroupRow {
                required property var modelData
                name: modelData.name
                glyph: WidgetCatalog.icons[WidgetCatalog.categories.indexOf(modelData.name)]
                onClicked: root.scrollTo("rest:" + modelData.name)
            }
        }
    }

    Item {
        id: stage

        focus: true
        Keys.onEscapePressed: event => {
            if (DragManager.active)
                DragManager.cancel();
            else
                root.visible = false;
            event.accepted = true;
        }

        anchors.left: sidebar.right
        anchors.leftMargin: 16
        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.top: parent.top
        anchors.topMargin: 14
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 14

        Loader {
            id: pageLoader

            anchors.fill: parent
            active: root.visible
            asynchronous: true
            sourceComponent: Component {
                CatalogPage {
                    anchors.fill: parent
                    showcase: root.showcase
                    gridSections: root.gridSections
                    restSections: root.restSections
                    cellWidth: root.grid.cell?.width ?? 58
                    cellHeight: root.grid.cell?.height ?? 46
                    gap: root.grid.gap ?? 8
                    showcaseColumns: root.showcaseColumns
                    onOpened: category => root.scrollTo("grid:" + category)
                }
            }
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
