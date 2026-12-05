import QtQuick
import qs.core
import qs.services
import qs.widgets
import qs.modules.settings.wifi

Column {
    id: root

    required property var section
    required property var activePage
    required property var pageOptions
    property bool canBack: true
    property bool canForward: true

    signal pagePicked(string id)
    signal stepped(int delta)

    readonly property var groups: root.activePage?.groups ?? root.section.groups
    readonly property var paths: {
        const found = [];
        for (const group of root.groups)
            for (const row of group.rows ?? [])
                if (row.path !== undefined)
                    found.push(row.path);
        return found;
    }
    readonly property int modifiedCount: root.paths.filter(path => Settings.isOverride(path)).length

    function play() {
        entrance.restart();
    }

    function revertAll() {
        for (const path of root.paths)
            Settings.reset(path);
    }

    spacing: Tokens.settingsGroupGap
    topPadding: Tokens.spacingItem
    bottomPadding: Tokens.marginMedium

    Item {
        width: parent.width
        height: history.height

        Rectangle {
            id: history

            width: historyRow.width + 2 * Tokens.spacingSnug
            height: Tokens.iconButtonSize
            radius: height / 2
            color: Theme.card

            Row {
                id: historyRow

                anchors.centerIn: parent

                Repeater {
                    model: [{ delta: -1, glyph: "‹", enabled: root.canBack }, { delta: 1, glyph: "›", enabled: root.canForward }]

                    Item {
                        id: step

                        required property var modelData

                        objectName: "history-" + (modelData.delta < 0 ? "back" : "next")
                        width: Tokens.iconButtonSize - 2 * Tokens.spacingSnug
                        height: Tokens.iconButtonSize

                        Glyph {
                            anchors.centerIn: parent
                            text: step.modelData.glyph
                            font.pixelSize: Tokens.fontHeading
                            color: step.modelData.enabled ? Theme.text : Theme.faint
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: step.modelData.enabled
                            onClicked: root.stepped(step.modelData.delta)
                        }
                    }
                }
            }
        }
    }

    SettingsHeader {
        width: parent.width
        section: root.section
    }

    Item {
        width: parent.width
        height: pageBar.height
        visible: root.activePage !== null

        SettingsSegment {
            id: pageBar
            anchors.left: parent.left
            key: "page"
            segmentWidth: Tokens.segmentWidth
            options: root.pageOptions
            current: root.activePage?.key ?? ""
            onPicked: id => root.pagePicked(id)
        }
    }

    Loader {
        width: parent.width
        readonly property string file: root.activePage?.file ?? root.section.file
        active: file !== ""
        visible: active
        source: file
    }

    Repeater {
        model: root.groups

        SettingsGroup {
            required property var modelData

            width: root.width
            group: modelData
        }
    }

    Label {
        anchors.horizontalCenter: parent.horizontalCenter
        topPadding: Tokens.marginScreen
        visible: !root.section.ready
        text: "Coming soon"
        font.pixelSize: Tokens.fontLabel
        color: Theme.textDim
    }

    Item {
        objectName: "footer"
        width: parent.width
        height: footer.height
        visible: root.modifiedCount > 0

        Row {
            id: footer

            anchors.right: parent.right
            spacing: Tokens.spacingItem

            IconButton {
                objectName: "footer-revert"
                glyph: "↺"
                label: "Revert changes"
                onClicked: root.revertAll()
            }
        }
    }

    transform: Translate {
        id: slide
    }

    ParallelAnimation {
        id: entrance

        NumberAnimation {
            target: root
            property: "opacity"
            from: 0
            to: 1
            duration: Tokens.durationSlow
        }

        NumberAnimation {
            target: slide
            property: "y"
            from: Tokens.marginField
            to: 0
            duration: Tokens.durationEntrance
            easing.type: Easing.OutBack
            easing.overshoot: Tokens.overshootSoft
        }
    }
}
