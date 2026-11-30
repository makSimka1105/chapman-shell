import QtQuick
import qs.core

Section {
    id: root

    key: "modules"
    title: "Модули"
    glyph: "󰐕"
    subtitle: "Кнопки челки: состав, каталог и настройки"
    pages: [
        {
            key: "installed",
            title: "Установленные",
            groups: [{ title: "Установленные", rows: root.installedRows }]
        },
        {
            key: "catalog",
            title: "Каталог",
            groups: [{ title: "Каталог модулей", rows: root.catalogRows }]
        }
    ]

    readonly property var installedRows: {
        const rows = [];
        for (const entry of ModuleService.list) {
            rows.push({
                type: "toggle",
                title: entry.name,
                subtitle: entry.id + " " + entry.version,
                searchText: (entry.name + " " + entry.id + " модуль module").toLowerCase(),
                read: () => ModuleService.isEnabled(entry.id),
                write: value => ModuleService.setEnabled(entry.id, value)
            });
            for (const field of entry.schema)
                rows.push(root.schemaRow(entry.id, field));
            if (entry.settings !== null)
                rows.push({
                    type: "module",
                    component: entry.settings,
                    moduleId: entry.id
                });
        }
        for (const id of Object.keys(ModuleService.errors))
            if (!ModuleService.list.some(entry => entry.id === id))
                rows.push({
                    type: "info",
                    title: id,
                    subtitle: "Ошибка загрузки",
                    searchText: (id + " ошибка error модуль module").toLowerCase(),
                    read: () => ModuleService.errors[id]
                });
        return rows;
    }

    readonly property var catalogRows: ModuleService.catalog.map(entry => ({
                type: "actions",
                title: entry.name,
                subtitle: root.catalogStatus(entry),
                searchText: (entry.name + " " + entry.id + " " + (entry.description ?? "") + " каталог catalog").toLowerCase(),
                actions: ModuleService.isInstalled(entry.id) ? [{ glyph: "󰆴", label: "Удалить", run: () => ModuleService.uninstall(entry.id) }] : [{ glyph: "󰐕", label: "Установить", run: () => ModuleService.install(entry.id) }]
            }))

    function catalogStatus(entry) {
        const error = ModuleService.errors[entry.id];
        if (error !== undefined)
            return "Ошибка: " + error;
        if (!ModuleService.isInstalled(entry.id))
            return entry.description ?? "";
        const state = ModuleService.isEnabled(entry.id) ? "установлен, включён" : "установлен, выключен";
        return entry.description !== undefined ? state + " - " + entry.description : state;
    }

    function schemaRow(id, field) {
        const path = "modules." + id + ".data." + field.key;
        return {
            type: field.type,
            title: field.title,
            subtitle: field.subtitle ?? "",
            min: field.min,
            max: field.max,
            step: field.step,
            searchText: (field.title + " " + entryName(id) + " " + id).toLowerCase(),
            read: () => Settings.get(path) ?? field.default,
            write: value => Settings.set(path, value)
        };
    }

    function entryName(id) {
        const entry = ModuleService.list.find(candidate => candidate.id === id);
        return entry ? entry.name : "";
    }
}