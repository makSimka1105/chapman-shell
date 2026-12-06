import QtQuick
import qs.core
import qs.modules.notch.rest

Item {
    id: root

    required property string output
    readonly property var aliases: ({ "chapman/wifi": "wifi" })
    readonly property var map: ({
            status: statusWidget,
            workspaces: workspaces,
            equalizer: equalizer,
            clock: clock,
            layout: layout,
            bluetooth: bluetooth,
            battery: battery,
            wifi: wifi,
            notifications: notifications,
            media: media
        })

    function has(id) {
        return !!WidgetCatalog.supports(aliases[id] ?? id, false);
    }

    function owns(id) {
        return map[aliases[id] ?? id] !== undefined;
    }

    function component(id) {
        return map[aliases[id] ?? id] ?? ModuleService.widget(id);
    }

    Component {
        id: statusWidget

        RestStatus {}
    }

    Component {
        id: workspaces

        RestWorkspaces {
            output: root.output
        }
    }

    Component {
        id: equalizer

        RestEqualizer {}
    }

    Component {
        id: clock

        RestClock {}
    }

    Component {
        id: layout

        RestLayout {}
    }

    Component {
        id: bluetooth

        RestBluetooth {}
    }

    Component {
        id: battery

        RestBattery {}
    }

    Component {
        id: wifi

        RestWifi {}
    }

    Component {
        id: notifications

        RestNotifications {}
    }

    Component {
        id: media

        RestMedia {}
    }
}
