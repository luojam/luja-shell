pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../config"
import "../connectivity"

Scope {
    id: root

    required property Connectivity connectivity

    Variants {
        model: {
            const screen = Quickshell.screens.find(s => s.name === Config.preferredOutput) ?? Quickshell.screens[0];
            return screen ? [screen] : [];
        }

        PanelWindow {
            id: bar
            required property ShellScreen modelData
            property bool expanded: false

            screen: modelData
            implicitHeight: Theme.bar.height
            color: Theme.colors.transparent
            WlrLayershell.namespace: 'luja-bar'

            anchors {
                top: true
                left: true
                right: true
            }

            IpcHandler {
                target: "bar"

                function toggle(): void {
                    bar.expanded = !bar.expanded;
                }

                function toggleStyle(): void {
                    Config.barStyle = Config.barStyle === "pill" ? "notch" : "pill";
                }
            }

            BarLayout {
                anchors.fill: parent
                screen: bar.screen
                connectivity: root.connectivity
                style: Config.barStyle
                expanded: bar.expanded
            }
        }
    }
}
