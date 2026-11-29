import QtQuick
import qs.core
import qs.modules.settings.sections

QtObject {
    id: root

    readonly property int limit: 50
    readonly property list<Section> sections: [
        WifiSection {},
        Section { key: "bluetooth"; title: "Bluetooth"; glyph: "󰂯"; ready: false },
        Section { key: "network"; title: "Сеть"; glyph: "󰛳"; ready: false },
        SoundSection {},
        DisplaysSection {},
        Section { key: "battery"; title: "Батарея"; glyph: "󰁹"; ready: false },
        AppearanceSection {},
        Section { key: "wallpaper"; title: "Обои"; glyph: "󰸉"; ready: false },
        NotificationsSection {},
        Section { key: "keyboard"; title: "Клавиатура"; glyph: "󰌌"; ready: false },
        Section { key: "lock"; title: "Экран блокировки"; glyph: "󰌾"; ready: false },
        Section { key: "tiling"; title: "Tiling"; glyph: "󰭮"; ready: false }
    ]

    function search(query) {
        const needle = query.trim().toLowerCase();
        if (needle === "")
            return ({ entries: [], capped: false });

        const entries = [];
        for (const section of sections) {
            if (section.file !== "")
                continue;
            const pages = section.pages.length > 0 ? section.pages : [{ key: "", groups: section.groups }];
            for (const page of pages) {
                if (page.file !== undefined)
                    continue;
                for (const group of page.groups ?? [])
                    for (const row of group.rows ?? []) {
                        const haystack = [row.title, row.subtitle, row.searchText].filter(part => part !== undefined).join(" ").toLowerCase();
                        if (!haystack.includes(needle))
                            continue;
                        if (entries.length >= limit)
                            return ({ entries: entries, capped: true });
                        entries.push({ section: section.key, page: page.key ?? "", sectionTitle: section.title, row: row });
                    }
            }
        }
        return ({ entries: entries, capped: false });
    }
}
