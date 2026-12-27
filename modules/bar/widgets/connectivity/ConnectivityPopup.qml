import QtQuick
import QtQuick.Controls.Basic
import Quickshell
import "../../../../config"

PopupWindow {
    id: root

    property Component pane

    function toggle(button: Item, requestedPane: Component): void {
        const wasOpen = visible && pane === requestedPane;
        visible = false;
        if (!wasOpen) {
            anchor.item = button;
            pane = requestedPane;
            visible = true;
        }
    }

    grabFocus: true
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    color: Theme.colors.transparent
    implicitWidth: Math.min(320, screen?.width ?? 320)
    implicitHeight: Math.min(loader.implicitHeight + Theme.menu.padding * 2, Math.floor((screen?.height ?? 720) * 0.7))

    Shortcut {
        sequence: "Escape"
        enabled: root.visible

        onActivated: root.visible = false
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.colors.barBackground
        border.color: Theme.colors.menuBorder
        radius: Theme.menu.radius

        Flickable {
            id: scroll

            anchors.fill: parent
            anchors.margins: Theme.menu.padding
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: width
            contentHeight: loader.height

            ScrollBar.vertical: ScrollBar {}

            Loader {
                id: loader

                width: scroll.width
                active: root.visible
                sourceComponent: root.pane

                onLoaded: scroll.contentY = 0
            }
        }
    }
}
