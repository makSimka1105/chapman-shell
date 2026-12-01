import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.widgets

FloatingWindow {
    id: root

    property string zone: "right"
    readonly property var zoneNames: ({ home: "Сетка", left: "Слева", center: "Центр", right: "Справа" })
    readonly property var widgets: ({
            workspaces: { name: "Рабочие столы", variants: ["dots", "numbers"] },
            equalizer: { name: "Эквалайзер", variants: [] },
            clock: { name: "Часы", variants: ["time", "seconds", "date"] },
            layout: { name: "Раскладка", variants: ["code"] },
            bluetooth: { name: "Bluetooth", variants: ["icon"] },
            battery: { name: "Батарея", variants: ["icon", "both", "percent", "ring"] },
            wifi: { name: "Wi-Fi", variants: ["icon"] },
            notifications: { name: "Уведомления", variants: ["icon"] },
            media: { name: "Медиа", variants: ["icon"] }
        })
    readonly property var variantNames: ({
            icon: "значок",
            both: "значок и процент",
            percent: "процент",
            ring: "кольцо",
            dots: "точки",
            numbers: "номера",
            time: "время",
            seconds: "с секундами",
            date: "дата",
            code: "код"
        })

    readonly property var rows: {
        if (zone === "home")
            return ["clock", "calendarClock", "battery", "wifi", "bluetooth", "notifications", "media", "usage", "settings", ...ModuleService.list.map(entry => entry.id)].map(id => ({ id: id, title: id === "calendarClock" ? "Часы с датой" : ModuleService.entries[id]?.name ?? widgets[id]?.name ?? id, subtitle: "Сетка", variant: "", taken: false }));
        const placed = IslandConfig.get("rest." + zone + ".items") ?? [];
        const result = [];
        for (const id of Object.keys(widgets)) {
            const entry = widgets[id];
            const variants = entry.variants.length > 0 ? entry.variants : [""];
            for (const variant of variants)
                result.push({
                    id: id,
                    variant: variant,
                    title: entry.name,
                    subtitle: variant === "" ? "без варианта" : variantNames[variant] ?? variant,
                    taken: placed.some(item => item.id === id && (item.variant ?? "") === variant)
                });
        }
        for (const entry of ModuleService.list)
            result.push({
                id: entry.id,
                variant: "",
                title: entry.name,
                subtitle: "модуль",
                taken: placed.some(item => item.id === entry.id)
            });
        return result;
    }

    function show(target) {
        zone = target === "" ? zone : target;
        visible = false;
        visible = true;
        panel.forceActiveFocus();
    }

    function toggle(target) {
        if (visible) {
            visible = false;
            return;
        }
        show(target);
    }

    function add(id, variant) {
        insert(zone, id, variant);
    }

    function insert(target, id, variant) {
        if (target === "home") {
            IslandConfig.setHomeItems([...IslandConfig.homeItems, { id: id, span: id === "calendarClock" ? 2 : 1, rowSpan: id === "calendarClock" || id === "clock" ? 2 : 1 }]);
            visible = false;
            return;
        }
        const items = (IslandConfig.get("rest." + target + ".items") ?? []).slice();
        const entry = { id: id, enabled: true };
        if (variant !== "")
            entry.variant = variant;
        items.push(entry);
        IslandConfig.set("rest." + target + ".items", items);
        visible = false;
    }

    title: Quickshell.env("CHAPMAN_CATALOG_TITLE") || "chapman-catalog"
    implicitWidth: 380
    implicitHeight: 520
    color: Theme.body
    visible: false

    Item {
        id: panel

        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: root.visible = false

        Column {
            id: body

            anchors.fill: parent
            anchors.margins: Tokens.marginPanel
            spacing: Tokens.spacingMedium

            Label {
                text: "Добавить виджет"
                font.pixelSize: Tokens.fontHeading
                font.weight: Font.DemiBold
            }

            Row {
                spacing: Tokens.spacingItem

                Repeater {
                    model: ["home", "left", "center", "right"]

                    Rectangle {
                        required property var modelData
                        readonly property bool chosen: modelData === root.zone

                        width: label.implicitWidth + 2 * Tokens.marginInner
                        height: 28
                        radius: Tokens.radiusChip
                        color: chosen ? Qt.alpha(Theme.accent, 0.18) : Theme.card

                        Label {
                            id: label
                            anchors.centerIn: parent
                            text: root.zoneNames[modelData]
                            font.pixelSize: Tokens.fontBody
                            color: chosen ? Theme.accent : Theme.textDim
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.show(modelData)
                        }
                    }
                }
            }

            ListView {
                width: parent.width
                height: parent.height - y
                clip: true
                spacing: Tokens.spacingSnug
                model: root.rows

                delegate: ListRow {
                    required property var modelData

                    width: ListView.view.width
                    title: modelData.title
                    subtitle: modelData.subtitle + (modelData.taken ? " - уже в зоне" : "")
                    active: modelData.taken
                    onClicked: if (!modelData.taken)
                        root.add(modelData.id, modelData.variant)
                }
            }
        }
    }
}
