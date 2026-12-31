pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import qs.config

Rectangle {
    id: root

    required property ShellScreen screen
    readonly property HyprlandMonitor monitor: Hyprland.monitors.values.find(output => output.name === root.screen?.name) ?? null
    readonly property bool specialWorkspaceActive: (monitor?.lastIpcObject.specialWorkspace?.name ?? "") !== ""

    implicitWidth: workspaceRow.implicitWidth + Theme.workspaces.padding * 2
    implicitHeight: Theme.bar.widgetHeight
    radius: Theme.bar.widgetRadius
    color: Theme.colors.barBackground

    Connections {
        function onRawEvent(event: HyprlandEvent): void {
            if (event.name === "activespecial")
                Hyprland.refreshMonitors();
        }

        target: Hyprland
    }

    Row {
        id: workspaceRow

        anchors.centerIn: parent

        Repeater {
            model: Hyprland.workspaces

            delegate: Shape {
                id: indicator

                required property HyprlandWorkspace modelData
                readonly property bool occupied: modelData.toplevels.values.length > 0
                property real barWidth: modelData.active && !root.specialWorkspaceActive ? Theme.workspaces.activeWidth : Theme.workspaces.inactiveWidth
                property color barColor: resolveBarColor()

                function resolveBarColor(): color {
                    if (modelData.active)
                        return Theme.colors.workspaceSelected;
                    if (modelData.urgent)
                        return Theme.colors.workspaceUrgent;
                    return occupied ? Theme.colors.workspaceOccupied : Theme.colors.workspaceEmpty;
                }

                width: Theme.workspaces.slotSize
                height: Theme.workspaces.slotSize
                visible: root.monitor !== null && modelData.monitor === root.monitor && !modelData.name.startsWith("special:")
                preferredRendererType: Shape.CurveRenderer

                Behavior on barWidth {
                    NumberAnimation {
                        duration: Theme.animations.workspaceDuration
                        easing.type: Theme.animations.workspaceEasing
                        easing.bezierCurve: Theme.animations.workspaceCurve
                    }
                }
                Behavior on barColor {
                    ColorAnimation {
                        duration: Theme.animations.workspaceDuration
                        easing.type: Theme.animations.workspaceEasing
                        easing.bezierCurve: Theme.animations.workspaceCurve
                    }
                }

                ShapePath {
                    strokeWidth: -1
                    fillColor: indicator.barColor

                    PathRectangle {
                        x: (indicator.width - width) / 2
                        y: (indicator.height - height) / 2
                        width: indicator.barWidth
                        height: Theme.workspaces.activeHeight
                        radius: Theme.workspaces.indicatorRadius
                    }
                }
            }
        }
    }
}
