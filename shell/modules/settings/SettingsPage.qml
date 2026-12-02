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

    signal pagePicked(string id)

    function play() {
        entrance.restart();
    }

    spacing: 2 * Tokens.settingsCompact

    SettingsHeader {
        width: parent.width
        section: root.section
    }

    Item {
        width: parent.width
        height: pageBar.height
        visible: root.activePage !== null

        SegmentedControl {
            id: pageBar
            anchors.horizontalCenter: parent.horizontalCenter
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
        model: root.activePage?.groups ?? root.section.groups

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
