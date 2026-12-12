//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import qs.modules.corners
import qs.modules.catalog
import qs.modules.lock
import qs.modules.notch
import qs.modules.polkit
import qs.modules.power
import qs.modules.settings
import qs.modules.wallpaper

ShellRoot {
    id: shell
    readonly property bool lockActive: lockScreen.locked || lockScreen.demoOpened

    function toggleSearch(query) {
        if (shell.lockActive) return;
        const window = notchWindows.instances.find(candidate => candidate.modelData.name === Compositor.focusedOutput) ?? notchWindows.instances[0];
        window.island.toggleSearch(query);
    }

    Component.onCompleted: Clipboard.refresh()

    Connections {
        target: Status

        function onChargingChanged() {
            if (Status.charging)
                Reactions.trigger("charging");
        }
    }

    Variants {
        model: Quickshell.screens

        Wallpaper {
            required property var modelData

            screen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        ScreenCorners {
            required property var modelData

            screen: modelData
        }
    }

    IpcHandler {
        target: "spotlight"

        function toggle(): void {
            toggleSearch("");
        }

        function toggleQuery(query: string): void {
            toggleSearch(query);
        }
    }

    IpcHandler {
        target: "osd"

        function brightness(): void {
            if (shell.lockActive) return;
            Osd.showBrightness();
        }
    }

    PowerMenu {
        id: powerMenu
    }

    IpcHandler {
        target: "power"

        function toggle(): void {
            if (shell.lockActive) return;
            powerMenu.toggle();
        }

        function close(): void {
            powerMenu.close();
        }
    }

    PolkitDialog {}

    SettingsWindow {
        id: settingsWindow
    }

    DragOverlay {}

    ContactSheet {
        id: contactSheet
    }

    CatalogWindow {
        id: catalogWindow
    }

    IpcHandler {
        target: "catalog"
        function toggle(zone: string): void {
            if (shell.lockActive) return;
            catalogWindow.toggle(zone);
        }

        function open(zone: string): void {
            if (shell.lockActive) return;
            catalogWindow.show(zone);
        }

        function add(zone: string, id: string, variant: string): void {
            if (shell.lockActive) return;
            catalogWindow.insert(zone, id, variant);
        }

        function sheet(filter: string, offset: int): void {
            if (shell.lockActive) return;
            contactSheet.show(filter, offset);
        }

        function title(name: string): void {
            if (shell.lockActive) return;
            catalogWindow.title = name;
        }
    }

    IpcHandler {
        target: "reactions"

        function fire(name: string, timeout: int): void {
            Reactions.trigger(name, timeout > 0 ? timeout : undefined);
        }

        function state(): string {
            return JSON.stringify(Reactions.pending);
        }
    }

    IpcHandler {
        target: "editor"

        function open(): void {
            if (shell.lockActive) return;
            const shown = catalogWindow.visible && settingsWindow.visible;
            if (shown) {
                catalogWindow.visible = false;
                settingsWindow.visible = false;
                IslandConfig.homeEditing = false;
                IslandConfig.restEditing = false;
                notchWindows.instances.forEach(entry => {
                    entry.island.pinned = false;
                    entry.island.state = "rest";
                });
                return;
            }
            catalogWindow.show("home");
            settingsWindow.open("island");
            IslandConfig.homeEditing = true;
            notchWindows.instances.forEach(entry => {
                entry.island.pinned = true;
                entry.island.state = "home";
            });
        }
    }

    IpcHandler {
        target: "settings"

        function toggle(): void {
            if (shell.lockActive) return;
            settingsWindow.toggle();
        }

        function open(section: string): void {
            if (shell.lockActive) return;
            settingsWindow.open(section);
        }
    }

    LockScreen {
        id: lockScreen
    }

    IpcHandler {
        target: "lock"

        function lock(): void {
            lockScreen.lock();
        }

        function demo(): void {
            lockScreen.demo();
        }

        function closeDemo(): void {
            lockScreen.closeDemo();
        }
    }

    Variants {
        id: notchWindows
        model: Quickshell.screens

        PanelWindow {
            id: window

            required property var modelData
            readonly property int shadowRoom: 48
            readonly property int niriTopSpace: 26
            readonly property int windowGap: 8
            readonly property var zoneSetting: IslandConfig.get("bar.exclusiveZone") ?? "auto"
            readonly property Item island: notch

            screen: modelData
            anchors.top: true
            implicitWidth: notch.widest + shadowRoom * 2
            implicitHeight: notch.maxHeight + shadowRoom + Tokens.islandDetachGap
            exclusiveZone: window.zoneSetting === "auto" ? notch.restSize.height - window.niriTopSpace + window.windowGap : window.zoneSetting
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "notch"
            WlrLayershell.keyboardFocus: notch.keyboardNavigation || notch.state === "search" ? WlrKeyboardFocus.Exclusive : notch.state === "control" || notch.state === "themes" || IslandConfig.homeEditing || IslandConfig.restEditing ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
            mask: Region {
                item: notch
                Region { item: dropButton }
                Region { item: notch.chromeRight }
                Region { item: notch.chromeBottom }
            }

            readonly property bool testMode: Quickshell.env("CHAPMAN_TEST") === "1"

            Notch {
                id: notch
                locked: shell.lockActive
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                anchors.topMargin: notch.detachOffset + (window.testMode ? 96 : 0)
                output: window.modelData.name
            }

            Rectangle {
                id: dropButton
                anchors.horizontalCenter: notch.horizontalCenter
                y: notch.y + notch.height - height + progress * (height + 2)
                property real progress: IslandConfig.restEditing ? 1 : 0
                width: progress > 0 ? 28 : 0
                height: width
                radius: width / 2
                visible: progress > 0
                color: "black"
                Behavior on progress { NumberAnimation { duration: Tokens.durationMove; easing.type: Easing.OutBack } }
                Text { anchors.centerIn: parent; text: "+"; color: "white"; font.pixelSize: 20 }
                MouseArea { anchors.fill: parent; onClicked: if (!shell.lockActive) catalogWindow.show("right") }
            }

            IpcHandler {
                target: "panel"
                function open(id: string): void { if (!shell.lockActive) notch.panel.open(id); }
                function back(): void { if (!shell.lockActive) notch.panel.back(); }
                function close(): void { notch.panel.close(); }
                function menu(): void { if (!shell.lockActive) notch.panel.open("menu"); }
                function menuFocused(): bool { return notch.menuFocused; }
                function route(): string { return notch.panel.route; }
            }

            IpcHandler {
                target: "notch"

                function open(): void {
                    if (shell.lockActive) return;
                    notch.pinned = true;
                    notch.panel.open("home");
                }

                function close(): void {
                    notch.close();
                }

                function control(page: string): void {
                    if (shell.lockActive) return;
                    notch.panel.open(page || "usage");
                }

                function themes(): void {
                    if (shell.lockActive) return;
                    notch.panel.open("themes");
                }

                function state(): string {
                    return notch.state + (notch.pinned ? " pinned" : "");
                }
            }
        }
    }
}
