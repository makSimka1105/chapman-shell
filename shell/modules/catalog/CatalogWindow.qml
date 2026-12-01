import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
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
    property string category: "Часы"
    property int selected: 0
    property int page: 0
    property string message
    readonly property bool home: zone === "home"
    readonly property var matches: WidgetCatalog.kinds.filter(entry => WidgetCatalog.supports(entry.id, home) && (search.text ? (entry.title + " " + entry.description + " " + entry.id).toLowerCase().includes(search.text.toLowerCase()) : entry.category === category))
    readonly property var kind: matches[selected] ?? matches[0]
    readonly property var options: kind ? (home ? kind.sizes : kind.restVariant) : []
    readonly property string option: options[page] ?? options[0] ?? ""
    readonly property var dims: home ? option.split("x").map(Number) : [1, 1]
    readonly property var grid: IslandConfig.data.home
    onKindChanged: { page = 0; message = ""; }
    function show(target) {
        zone = target || zone;
        selected = 0; page = 0; message = ""; search.text = "";
        visible = false; visible = true; search.forceActiveFocus();
    }
    function toggle(target) { if (visible) visible = false; else show(target); }
    function insert(target, id, variant) {
        const entry = WidgetCatalog.find(id);
        if (!entry || !WidgetCatalog.supports(id, target === "home")) return;
        if (target === "home") {
            const size = variant || entry.sizes[0];
            if (!entry.sizes.includes(size)) return;
            const [w,h] = size.split("x").map(Number);
            const items = IslandConfig.homeItems;
            const taken = items.map(i => ({ x: i.col, y: i.row, w: i.span ?? 1, h: i.rowSpan ?? 1 }));
            const cell = Grid.freeCell(taken, grid.columns, 0, w, h, grid.rows);
            if (!cell) { message = "Нет места"; return; }
            IslandConfig.setHomeItems([...items, { id, enabled: true, col: cell.x, row: cell.y, span: w, rowSpan: h }]);
        } else {
            if (!["left", "center", "right"].includes(target)) return;
            const path = "rest." + target + ".items";
            const value = variant || entry.restVariant[0];
            if (!entry.restVariant.includes(value)) return;
            IslandConfig.set(path, [...IslandConfig.get(path), { id, enabled: true, variant: value }]);
        }
        message = "Добавлено: " + entry.title;
        landing.restart();
    }
    title: Quickshell.env("CHAPMAN_CATALOG_TITLE") || "chapman-catalog"
    implicitWidth: 780
    implicitHeight: 560
    color: Theme.body
    visible: false
    Shortcut { sequence: "Escape"; enabled: DragManager.active; onActivated: DragManager.cancel() }
    HomeWidgets { id: homeWidgets }
    RestWidgets { id: restWidgets; output: Compositor.focusedOutput }
    component Chip: Rectangle {
        id: chip
        property string label
        property bool chosen
        signal clicked
        implicitWidth: caption.implicitWidth + 18
        implicitHeight: 32
        radius: 12
        color: chosen ? Theme.accent : Theme.card
        Label { id: caption; anchors.centerIn: parent; text: chip.label; color: chip.chosen ? Theme.onAccent : Theme.text }
        MouseArea { anchors.fill: parent; onClicked: chip.clicked() }
    }
    ColumnLayout {
        anchors.fill: parent; anchors.margins: 16; spacing: 12
        Keys.onEscapePressed: root.visible = false
        RowLayout {
            Layout.fillWidth: true
            Controls.TextField { id: search; Layout.fillWidth: true; placeholderText: "Найти виджет"; onTextChanged: root.selected = 0 }
            Chip { label: "Раскрытый"; chosen: root.home; onClicked: root.show("home") }
            Chip { label: "Покой"; chosen: !root.home; onClicked: root.show("right") }
        }
        RowLayout {
            Layout.fillHeight: true; Layout.fillWidth: true; spacing: 14
            ColumnLayout {
                Layout.preferredWidth: 156; Layout.maximumWidth: 156; Layout.alignment: Qt.AlignTop
                Repeater {
                    model: WidgetCatalog.categories
                    Rectangle {
                        required property string modelData
                        required property int index
                        Layout.fillWidth: true; implicitHeight: 52; radius: 12
                        color: root.category === modelData ? Theme.faint : Theme.card
                        Column {
                            anchors.verticalCenter: parent.verticalCenter; x: 8; width: parent.width - 16
                            Label { text: WidgetCatalog.icons[parent.parent.index] + "  " + parent.parent.modelData }
                            Label { width: parent.width; elide: Text.ElideRight; color: Theme.textDim; font.pixelSize: 11; text: WidgetCatalog.kinds.find(k => k.category === parent.parent.modelData && WidgetCatalog.supports(k.id, root.home))?.description ?? "" }
                        }
                        MouseArea { anchors.fill: parent; onClicked: { search.text = ""; root.category = parent.modelData; root.selected = 0; } }
                    }
                }
            }
            ColumnLayout {
                Layout.fillWidth: true; Layout.fillHeight: true; spacing: 12
                Controls.ComboBox { Layout.fillWidth: true; model: root.matches.map(k => k.title); currentIndex: root.selected; onActivated: index => root.selected = index }
                Label { text: root.kind?.description ?? "Ничего не найдено"; color: Theme.textDim }
                Rectangle {
                    Layout.fillWidth: true; Layout.fillHeight: true; color: Theme.card; radius: 20; clip: true
                    Item {
                        id: preview
                        WidgetDragHandler { enabled: !!root.kind; payload: ({kind:root.kind?.id, span:root.dims[0], rowSpan:root.dims[1], rest:!root.home, variant:root.option, from:"catalog"}) }
                        anchors.centerIn: parent
                        width: root.home ? (root.dims[0] || 1) * (root.grid.cell.width + root.grid.gap) - root.grid.gap : rest.implicitWidth
                        height: root.home ? (root.dims[1] || 1) * (root.grid.cell.height + root.grid.gap) - root.grid.gap : 40
                        Loader { anchors.fill: parent; active: root.home && !!root.kind; enabled: false; sourceComponent: homeWidgets.delegate; onLoaded: item.tileData = Qt.binding(() => ({ id: root.kind?.id ?? "", span: root.dims[0], rowSpan: root.dims[1] })) }
                        Loader { id: rest; anchors.centerIn: parent; enabled: false; active: !root.home && !!root.kind; sourceComponent: active ? restWidgets.component(root.kind.id) : null; onLoaded: { if ("variant" in item) item.variant = Qt.binding(() => root.option); if ("moduleId" in item) item.moduleId = root.kind.id; } }
                    }
                    NumberAnimation { id: landing; target: preview; property: "scale"; from: 0.88; to: 1; duration: 300; easing.type: Easing.OutBack }
                }
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    Chip { label: "‹"; enabled: root.page > 0; onClicked: root.page-- }
                    Label { text: root.option || "Стандартный" }
                    Chip { label: "›"; enabled: root.page + 1 < root.options.length; onClicked: root.page++ }
                }
                Row {
                    Layout.alignment: Qt.AlignHCenter; spacing: 5
                    Repeater { model: root.options.length; Rectangle { required property int index; width: 6; height: 6; radius: 3; color: index === root.page ? Theme.accent : Theme.faint } }
                }
                RowLayout {
                    visible: !root.home
                    Repeater { model: ["left", "center", "right"]; Chip { required property string modelData; required property int index; label: ["Слева", "Центр", "Справа"][index]; chosen: root.zone === modelData; onClicked: root.zone = modelData } }
                }
                RowLayout {
                    Chip { label: "+ Добавить"; chosen: true; enabled: !!root.kind; onClicked: root.insert(root.zone, root.kind.id, root.option) }
                    Label { text: root.message; color: Theme.textDim }
                }
            }
        }
    }
}
