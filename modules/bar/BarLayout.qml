pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "../../config"
import "../connectivity"
import "widgets"

Item {
    id: root

    required property ShellScreen screen
    required property Connectivity connectivity
    required property string style
    required property bool expanded

    property real expansion: expanded ? 1 : 0

    Behavior on expansion {
        NumberAnimation {
            duration: Theme.animations.barDuration
            easing.type: Easing.InOutCubic
        }
    }

    BarSurface {
        id: surface

        x: (root.width - core.width) / 2 - core.x
        width: content.width
        height: root.height
        expansion: root.expansion
        coreBounds: Qt.rect(core.x, content.y + core.y, core.width, core.height)
        coreItemBounds: [content.slotBounds(core, clock), content.slotBounds(core, workspaces)]
        feedbackBounds: content.volumeFeedback ? content.slotBounds(quickControls, volumeSlot) : Qt.rect(0, 0, 0, 0)
        notched: root.style === "notch"
        radius: Theme.bar.widgetRadius
        shoulderRadius: Theme.bar.shoulderRadius
        color: Theme.colors.barBackground

        Row {
            id: content

            readonly property bool volumeFeedback: volume.recentlyChanged || volume.muted
            readonly property bool expandedContentVisible: root.expansion > 0
            readonly property bool expandedContentInteractive: root.expansion === 1
            readonly property bool volumeVisible: expandedContentVisible || volumeFeedback
            readonly property bool volumeInteractive: expandedContentInteractive || volumeFeedback

            function slotBounds(group: Item, slot: Item): rect {
                return Qt.rect(group.x + slot.x, y + group.y + slot.y, slot.width, slot.height);
            }

            y: {
                const gap = surface.height - height;
                return surface.notched ? gap / 2 : gap;
            }
            height: Theme.bar.widgetHeight
            spacing: Theme.bar.spacing

            // Slots retain their geometry while the surface reveals their content.
            Item {
                width: date.implicitWidth
                height: content.height

                DateTimeDisplay {
                    id: date

                    format: "ddd dd MMM"
                    color: Theme.colors.transparent
                    visible: content.expandedContentVisible
                    enabled: content.expandedContentInteractive
                }
            }

            Row {
                id: core

                spacing: Theme.bar.spacing

                DateTimeDisplay {
                    id: clock

                    format: "HH:mm"
                    color: Theme.colors.transparent
                }

                Workspaces {
                    id: workspaces
                    screen: root.screen
                    color: Theme.colors.transparent
                }
            }

            Row {
                id: quickControls

                Item {
                    width: (connectivityWidget.implicitWidth + Theme.bar.spacing) * root.expansion
                    height: content.height
                    clip: true

                    ConnectivityWidget {
                        id: connectivityWidget

                        connectivity: root.connectivity
                        visible: content.expandedContentVisible
                        enabled: content.expandedContentInteractive
                    }
                }

                Item {
                    id: volumeSlot

                    width: volume.implicitWidth
                    height: content.height

                    Volume {
                        id: volume

                        color: Theme.colors.transparent
                        visible: content.volumeVisible
                        enabled: content.volumeInteractive
                        detailProgress: volume.muted ? root.expansion : 1
                    }
                }
            }

            Item {
                width: tray.implicitWidth
                height: content.height
                visible: tray.hasItems

                Tray {
                    id: tray

                    color: Theme.colors.transparent
                    visible: content.expandedContentVisible
                    enabled: content.expandedContentInteractive
                }
            }
        }
    }
}
