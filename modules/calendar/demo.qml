import QtQuick

QtObject {
    readonly property var moment: new Date(2026, 11, 5)

    function demoState(variant) {
        return { date: moment, events: ["Design review", "Train to Espoo", "Team lunch"] };
    }
}
