import QtQuick
import qs.services

Section {
    key: "notifications"
    title: "Уведомления"
    glyph: "󰂚"
    subtitle: "Не беспокоить, история и время показа"
    groups: [
        {
            title: "Режим",
            rows: [
                {
                    type: "toggle",
                    path: "notifications.dnd",
                    title: "Не беспокоить",
                    subtitle: "Критичные уведомления приходят всегда",
                    searchText: "dnd не беспокоить тишина уведомления"
                }
            ]
        },
        {
            title: "История",
            rows: [
                {
                    type: "info",
                    title: "Уведомлений в истории",
                    searchText: "история уведомлений history счётчик",
                    read: () => String(Notifications.history.length)
                },
                {
                    type: "actions",
                    title: "Очистить историю",
                    subtitle: "Убрать все сохранённые уведомления",
                    searchText: "очистить историю удалить clear history",
                    actions: [
                        { glyph: "󰆴", label: "Очистить", run: () => Notifications.clear() }
                    ]
                }
            ]
        },
        {
            title: "Время показа",
            rows: [
                {
                    type: "slider",
                    path: "notifications.timeout.low",
                    title: "Низкая важность",
                    searchText: "таймаут время показа low timeout уведомления",
                    min: 500,
                    max: 10000,
                    step: 250,
                    format: value => (value / 1000).toFixed(1) + " с"
                },
                {
                    type: "slider",
                    path: "notifications.timeout.normal",
                    title: "Обычная важность",
                    searchText: "таймаут время показа normal timeout уведомления",
                    min: 500,
                    max: 10000,
                    step: 250,
                    format: value => (value / 1000).toFixed(1) + " с"
                },
                {
                    type: "slider",
                    path: "notifications.timeout.critical",
                    title: "Критичная важность",
                    searchText: "таймаут время показа critical timeout уведомления",
                    min: 500,
                    max: 10000,
                    step: 250,
                    format: value => (value / 1000).toFixed(1) + " с"
                }
            ]
        }
    ]
}