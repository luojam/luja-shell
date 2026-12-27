pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.config
import qs.modules.connectivity
import qs.modules.screens

Variants {
    id: root

    required property Connectivity connectivity

    model: Screens.primary ? [Screens.primary] : []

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
            function toggle(): void {
                bar.expanded = !bar.expanded;
            }

            function toggleStyle(): void {
                Config.barStyle = Config.barStyle === "pill" ? "notch" : "pill";
            }

            target: "bar"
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
