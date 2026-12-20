pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import "../../config"
import "applications"
import "calculator"
import "clipboard"

PanelWindow {
    id: root

    visible: false
    implicitWidth: Theme.menu.width
    implicitHeight: Theme.menu.height
    color: Theme.colors.transparent
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "luja-menu"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    function selectTab(index: int): void {
        pages.currentIndex = index;
        visible = true;
        pages.currentPage.activate();
    }

    function cycleTab(direction: int): void {
        selectTab((pages.currentIndex + direction + pages.count) % pages.count);
    }

    function toggle(index: int): void {
        if (visible && pages.currentIndex === index) {
            visible = false;
            return;
        }

        if (!visible) {
            const monitorName = Hyprland.focusedMonitor?.name ?? Config.preferredOutput;
            screen = Config.screenForOutput(monitorName);
            for (const page of pages.children)
                page.reset();
        }
        selectTab(index);
    }

    Connections {
        target: root.visible ? pages.currentPage : null

        function onCloseRequested(): void {
            root.visible = false;
        }
    }

    HyprlandFocusGrab {
        windows: [root]
        active: root.visible
        onCleared: root.visible = false
    }

    Shortcut {
        sequence: "Escape"
        enabled: root.visible
        context: Qt.WindowShortcut
        onActivated: root.visible = false
    }

    Shortcut {
        sequence: "Tab"
        enabled: root.visible
        context: Qt.WindowShortcut
        onActivated: root.cycleTab(1)
    }

    Shortcut {
        sequence: "Shift+Tab"
        enabled: root.visible
        context: Qt.WindowShortcut
        onActivated: root.cycleTab(-1)
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.colors.menuBackground
        border.color: Theme.colors.menuBorder
        radius: Theme.menu.radius

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.menu.padding
            spacing: Theme.menu.padding

            Row {
                objectName: "menuTabs"

                Layout.alignment: Qt.AlignHCenter
                spacing: Theme.menu.tabDotSpacing

                Repeater {
                    model: pages.children

                    Rectangle {
                        id: tab

                        required property var modelData
                        required property int index

                        objectName: modelData.target + "Tab"
                        width: Theme.menu.tabDotSize
                        height: width
                        radius: width / 2
                        color: Accessible.selected ? Theme.colors.accent : Theme.colors.mutedText
                        Accessible.role: Accessible.PageTab
                        Accessible.name: modelData.title
                        Accessible.selected: pages.currentIndex === index

                        IpcHandler {
                            target: tab.modelData.target

                            function toggle(): void {
                                root.toggle(tab.index);
                            }
                        }
                    }
                }
            }

            StackLayout {
                id: pages

                readonly property var currentPage: children[currentIndex]

                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: root.visible
                enabled: visible

                Applications {
                    readonly property string target: "launcher"
                    readonly property string title: "Applications"
                }

                Clipboard {
                    readonly property string target: "clipboard"
                    readonly property string title: "Clipboard"
                }

                Calculator {
                    readonly property string target: "calculator"
                    readonly property string title: "Calculator"
                }
            }
        }
    }
}
