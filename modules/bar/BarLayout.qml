pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "../../config"
import "../connectivity"
import "connectivity"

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
        notched: root.style === "notch"
        radius: Theme.bar.widgetRadius
        shoulderRadius: Theme.bar.shoulderRadius
        color: Theme.colors.barBackground

        collapsedPillBounds: {
            if (root.expansion === 1)
                return [];

            const pills = [Qt.rect(core.x + clock.x, content.y + core.y + clock.y, clock.width, clock.height), Qt.rect(core.x + workspaces.x, content.y + core.y + workspaces.y, workspaces.width, workspaces.height)];
            if (content.volumeFeedback)
                pills.push(Qt.rect(content.volumeX, content.y + quickControls.y + volumeSlot.y, volumeSlot.width, volumeSlot.height));
            return pills;
        }
        expandedPillBounds: {
            const origin = core.x + core.width / 2;
            return Qt.rect(origin * (1 - root.expansion), height - content.height, width * root.expansion, content.height);
        }
        notchBounds: {
            const progress = root.expansion;
            const collapsedWidth = content.volumeFeedback ? content.volumeX + volumeSlot.width - core.x : core.width;
            return Qt.rect(core.x * (1 - progress), 0, collapsedWidth + (width - collapsedWidth) * progress, height);
        }

        Row {
            id: content

            readonly property bool volumeFeedback: volume.recentlyChanged || volume.muted
            readonly property bool expandedContentVisible: root.expansion > 0
            readonly property bool expandedContentInteractive: root.expansion === 1
            readonly property bool volumeVisible: expandedContentVisible || volumeFeedback
            readonly property bool volumeInteractive: expandedContentInteractive || volumeFeedback
            readonly property real volumeX: quickControls.x + volumeSlot.x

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

                DateDisplay {
                    id: date

                    color: Theme.colors.transparent
                    visible: content.expandedContentVisible
                    enabled: content.expandedContentInteractive
                }
            }

            Row {
                id: core

                spacing: Theme.bar.spacing

                Clock {
                    id: clock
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
