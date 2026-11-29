import QtQuick
import qs.services

Section {
    key: "notifications"
    title: "Уведомления"
    glyph: "󰂚"
    subtitle: "Не беспокоить и история"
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
        }
    ]
}
