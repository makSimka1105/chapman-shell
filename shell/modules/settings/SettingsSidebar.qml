import QtQuick
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    required property var sections
    property string current
    property int cursor: -1

    readonly property var groups: root.buildGroups()
    readonly property string highlightKey: root.cursor >= 0 && root.sections[root.cursor] !== undefined ? root.sections[root.cursor].key : root.current

    signal picked(string key)
    signal submitted()
    signal searchEdited(string query)

    function buildGroups() {
        const groups = [];
        for (const section of sections) {
            const name = section.group ?? "";
            const tail = groups[groups.length - 1];
            if (tail !== undefined && tail.name === name)
                tail.sections.push(section);
            else
                groups.push({ name: name, sections: [section] });
        }
        return groups;
    }

    function focusSearch() {
        search.focusSearch();
    }

    function clearSearch() {
        search.clearSearch();
    }

    Column {
        anchors.fill: parent
        spacing: Tokens.spacingMedium

        SettingsSearch {
            id: search
            width: parent.width
            placeholder: "Search"
            onAccepted: root.submitted()
            onEdited: text => root.searchEdited(text)
        }

        Flickable {
            width: parent.width
            height: parent.height - search.height - parent.spacing
            contentWidth: width
            contentHeight: list.height
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            Column {
                id: list

                width: parent.width
                spacing: Tokens.settingsGroupGap

                Repeater {
                    model: root.groups

                    Column {
                        id: group

                        required property var modelData

                        width: list.width
                        spacing: Tokens.spacingSnug

                        Label {
                            x: Tokens.marginRow
                            height: Tokens.sidebarCaptionHeight
                            text: group.modelData.name
                            visible: text !== ""
                            verticalAlignment: Text.AlignVCenter
                            font.pixelSize: Tokens.fontCaption
                            font.weight: Font.DemiBold
                            color: Theme.textDim
                        }

                        Repeater {
                            model: group.modelData.sections

                            Item {
                                id: entry

                                required property var modelData
                                readonly property bool selected: modelData.key === root.highlightKey

                                objectName: "sidebar-" + modelData.key
                                width: root.width
                                height: Tokens.sidebarItemHeight

                                Rectangle {
                                    anchors.fill: parent
                                    radius: height / 2
                                    color: entry.selected ? Theme.accent : Qt.alpha(Theme.text, 0.06)
                                    opacity: entry.selected ? 1 : area.containsMouse ? 1 : 0

                                    Behavior on opacity {
                                        NumberAnimation {
                                            duration: Tokens.durationHover
                                        }
                                    }
                                }

                                Glyph {
                                    id: icon

                                    anchors.left: parent.left
                                    anchors.leftMargin: Tokens.marginMedium
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: entry.modelData.glyph
                                    font.pixelSize: Tokens.fontIcon
                                    color: entry.selected ? Theme.onAccent : Theme.textDim
                                }

                                Label {
                                    anchors.left: icon.right
                                    anchors.leftMargin: Tokens.spacingRelaxed
                                    anchors.right: parent.right
                                    anchors.rightMargin: Tokens.marginMedium
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: entry.modelData.title
                                    elide: Text.ElideRight
                                    font.pixelSize: Tokens.fontMedium
                                    font.weight: entry.selected ? Font.DemiBold : Font.Normal
                                    color: entry.selected ? Theme.onAccent : Theme.text
                                }

                                MouseArea {
                                    id: area
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: root.picked(entry.modelData.key)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
