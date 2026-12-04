import QtQuick

QtObject {
    readonly property var ids: ["home", "wifi", "bluetooth", "limits", "themes", "usage", "notifications", "keyboard"]
    readonly property var letters: {
        const used = [];
        for (const id of ids)
            used.push([...id].find(letter => !used.includes(letter)));
        return used;
    }
    property var stack: []
    readonly property string route: stack[stack.length - 1] ?? ""

    function open(id) {
        if (route === id || (!ids.includes(id) && id !== "menu")) return;
        const index = stack.indexOf(id);
        stack = index < 0 ? stack.concat(id) : stack.slice(0, index + 1);
    }

    function back() {
        stack = stack.slice(0, -1);
    }

    function close() {
        stack = [];
    }
}
