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
    property string message
    readonly property bool home: zone === "home"
    readonly property var grid: IslandConfig.data.home
    readonly property string filter: search.text.toLowerCase()
    function grouped(mode) {
        return WidgetCatalog.categories.map((name, index) => ({ name: name, glyph: WidgetCatalog.icons[index], kinds: WidgetCatalog.kinds.filter(entry => entry.category === name && WidgetCatalog.supports(entry.id, mode) && (root.filter === "" || (entry.title + " " + entry.description + " " + entry.id).toLowerCase().includes(root.filter))) })).filter(group => group.kinds.length > 0);
    }
    readonly property var groups: grouped(home)
    function show(target) { zone = target || zone; message = ""; search.text = ""; visible = false; visible = true; search.forceActiveFocus(); }
    function toggle(target) { if (visible) visible = false; else show(target); }
    function insert(target, id, variant) {
        const entry = WidgetCatalog.find(id);
        if (!entry || !WidgetCatalog.supports(id, target === "home")) return;
        if (target === "home") {
            const size = variant || entry.sizes[0];
            if (!entry.sizes.includes(size)) return;
            const [w,h] = size.split("x").map(Number);
            const taken = IslandConfig.homeItems.map(i => ({ x: i.col, y: i.row, w: i.span ?? 1, h: i.rowSpan ?? 1 }));
            const cell = Grid.freeCell(taken, grid.columns, 0, w, h, grid.rows);
            if (!cell) { message = "Нет места"; return; }
            IslandConfig.setHomeItems([...IslandConfig.homeItems, { id, enabled: true, col: cell.x, row: cell.y, span: w, rowSpan: h }]);
        } else {
            if (!["left", "center", "right"].includes(target)) return;
            const path = "rest." + target + ".items";
            const value = variant || entry.restVariant[0];
            if (!entry.restVariant.includes(value)) return;
            IslandConfig.set(path, [...IslandConfig.get(path), { id, enabled: true, variant: value }]);
        }
        message = "Добавлено: " + entry.title;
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
        anchors.fill: parent
        anchors.margins: 16
        spacing: 10
        Keys.onEscapePressed: root.visible = false
        RowLayout {
            Layout.fillWidth: true
            Controls.TextField { id: search; Layout.fillWidth: true; placeholderText: "Найти виджет" }
            Chip { label: "Раскрытый"; chosen: root.home; onClicked: root.show("home") }
            Chip { label: "Покой"; chosen: !root.home; onClicked: root.show("right") }
        }
        RowLayout {
            visible: !root.home
            Label { text: "Зона:"; color: Theme.textDim }
            Repeater {
                model: ["left", "center", "right"]
                Chip { required property string modelData; required property int index; label: ["Слева", "Центр", "Справа"][index]; chosen: root.zone === modelData; onClicked: root.zone = modelData }
            }
        }
        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: rows.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Controls.ScrollBar.vertical: Controls.ScrollBar {}
            Column {
                id: rows
                width: parent.width
                spacing: 14
                Repeater {
                    model: root.groups
                    Column {
                        id: group
                        required property var modelData
                        width: rows.width
                        spacing: 6
                        Label { x: 4; text: modelData.glyph + "  " + modelData.name; font.pixelSize: Tokens.fontBody; font.weight: Font.DemiBold; color: Theme.textDim }
                        Flickable {
                            width: parent.width
                            height: 250
                            contentWidth: strip.width
                            contentHeight: height
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds
                            Row {
                                id: strip
                                spacing: 10
                                Repeater {
                                    model: group.modelData?.kinds ?? []
                                    Rectangle {
                                        id: card
                                        required property var modelData
                                        property int page: 0
                                        readonly property var options: root.home ? modelData.sizes : modelData.restVariant
                                        readonly property string option: options[Math.min(page, options.length - 1)] ?? ""
                                        readonly property var dims: root.home ? option.split("x").map(Number) : [1, 1]
                                        readonly property real rawWidth: root.home ? dims[0] * (root.grid.cell.width + root.grid.gap) - root.grid.gap : 120
                                        readonly property real rawHeight: root.home ? dims[1] * (root.grid.cell.height + root.grid.gap) - root.grid.gap : 40
                                        readonly property real scale: Math.min(1, 168 / rawWidth, 96 / rawHeight)
                                        width: 190
                                        height: 246
                                        radius: 16
                                        color: Theme.card
                                        Column {
                                            anchors.fill: parent
                                            anchors.margins: 8
                                            spacing: 4
                                            Item {
                                                width: parent.width
                                                height: 96

                                                Item {
                                                    anchors.centerIn: parent
                                                    width: card.rawWidth * card.scale
                                                    height: card.rawHeight * card.scale

                                                    Item {
                                                        width: card.rawWidth
                                                        height: card.rawHeight
                                                        transform: Scale { xScale: root.home ? card.scale : Math.min(1, 150 / card.rawWidth, 76 / card.rawHeight); yScale: root.home ? card.scale : Math.min(1, 150 / card.rawWidth, 76 / card.rawHeight) }
                                                        Loader {
                                                            anchors.fill: parent
                                                            enabled: false
                                                            active: root.home
                                                            sourceComponent: homeWidgets.delegate
                                                            onLoaded: item.tileData = Qt.binding(() => ({ id: card.modelData.id, span: card.dims[0], rowSpan: card.dims[1] }))
                                                        }
                                                        Loader {
                                                            anchors.centerIn: parent
                                                            enabled: false
                                                            active: !root.home
                                                            sourceComponent: active ? restWidgets.component(card.modelData.id) : null
                                                            onLoaded: { if ("variant" in item) item.variant = Qt.binding(() => card.option); if ("moduleId" in item) item.moduleId = card.modelData.id; }
                                                        }
                                                    }
                                                }
                                            }

                                            Label {
                                                width: parent.width
                                                text: card.modelData.title
                                                horizontalAlignment: Text.AlignHCenter
                                                elide: Text.ElideRight
                                                font.pixelSize: Tokens.fontSmall
                                                font.weight: Font.DemiBold
                                            }

                                            Row {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                spacing: 6

                                                Chip { label: "‹"; implicitHeight: 22; visible: card.page > 0; onClicked: card.page-- }
                                                Label { anchors.verticalCenter: parent.verticalCenter; text: card.option || "—"; color: Theme.textDim; font.pixelSize: Tokens.fontCaption }
                                                Chip { label: "›"; implicitHeight: 22; visible: card.page + 1 < card.options.length; onClicked: card.page++ }
                                            }

                                            Row {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                spacing: 4

                                                Repeater {
                                                    model: card.options.length
                                                    Rectangle { required property int index; width: 5; height: 5; radius: 3; color: index === card.page ? Theme.accent : Theme.faint }
                                                }
                                            }

                                            Rectangle {
                                                width: parent.width
                                                height: 26
                                                radius: 13
                                                color: Theme.accent

                                                Label { anchors.centerIn: parent; text: "+ Добавить"; color: Theme.onAccent; font.pixelSize: Tokens.fontCaption; font.weight: Font.DemiBold }
                                                MouseArea { anchors.fill: parent; onClicked: root.insert(root.zone, card.modelData.id, card.option) }
                                            }

                                            Label {
                                                width: parent.width
                                                text: card.modelData.description
                                                horizontalAlignment: Text.AlignHCenter
                                                elide: Text.ElideRight
                                                color: Theme.textDim
                                                font.pixelSize: 10
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        Label { Layout.fillWidth: true; text: root.message; color: Theme.textDim; visible: text !== "" }
    }
}
