pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.config

Rectangle {
    id: root

    required property Notification notification
    property bool timeoutEnabled: true
    readonly property var actions: notification?.actions ?? []
    readonly property bool critical: notification?.urgency === NotificationUrgency.Critical
    readonly property int timeout: resolveTimeout()
    readonly property var buttons: actions.filter(action => action.identifier !== "default")

    function resolveTimeout(): int {
        if (critical)
            return 0;
        const expireTimeout = notification?.expireTimeout ?? 0;
        return expireTimeout < 0 ? Config.notificationTimeout : expireTimeout;
    }

    function activate(): void {
        const action = actions.find(action => action.identifier === "default");
        if (action)
            action.invoke();
        else
            notification?.dismiss();
    }

    function restartTimeout(): void {
        if (expiry.running)
            expiry.restart();
    }

    implicitHeight: content.implicitHeight + Theme.notifications.padding * 2
    radius: Theme.notifications.radius
    color: Theme.colors.menuBackground
    border.width: Theme.notifications.borderWidth
    border.color: critical ? Theme.colors.critical : Theme.colors.menuBorder

    Timer {
        id: expiry

        interval: Math.max(1, root.timeout)
        running: root.visible && root.timeoutEnabled && root.timeout > 0 && !hover.hovered

        onTriggered: root.notification?.expire()
    }

    Connections {
        function onSummaryChanged() {
            root.restartTimeout();
        }

        function onBodyChanged() {
            root.restartTimeout();
        }

        function onImageChanged() {
            root.restartTimeout();
        }

        function onAppIconChanged() {
            root.restartTimeout();
        }

        function onActionsChanged() {
            root.restartTimeout();
        }

        function onHintsChanged() {
            root.restartTimeout();
        }

        target: root.notification
    }

    HoverHandler {
        id: hover
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor

        onClicked: event => {
            if (event.button === Qt.LeftButton)
                root.activate();
            else
                root.notification?.dismiss();
        }
    }

    Column {
        id: content

        x: Theme.notifications.padding
        y: Theme.notifications.padding
        width: parent.width - Theme.notifications.padding * 2
        spacing: Theme.notifications.spacing

        Row {
            width: parent.width
            spacing: Theme.notifications.padding

            Image {
                id: icon

                readonly property string iconName: root.notification?.appIcon ?? ""
                readonly property string imagePath: root.notification?.image ?? ""

                function resolveIconSource(): string {
                    if (imagePath)
                        return imagePath;
                    if (!iconName)
                        return "";
                    if (iconName.startsWith("/") || iconName.includes(":"))
                        return iconName;
                    return Quickshell.iconPath(iconName);
                }

                width: Theme.notifications.iconSize
                height: width
                visible: source.toString().length > 0 && status !== Image.Error
                source: resolveIconSource()
                sourceSize: Qt.size(width, height)
                fillMode: Image.PreserveAspectFit
            }

            Column {
                width: parent.width - (icon.visible ? icon.width + parent.spacing : 0)
                spacing: Theme.notifications.spacing

                Text {
                    width: parent.width
                    text: root.notification?.summary || root.notification?.appName || ""
                    textFormat: Text.PlainText
                    color: Theme.colors.text
                    font.family: Theme.typography.fontFamily
                    font.pointSize: Theme.typography.notificationFontPointSize
                    font.bold: true
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    renderType: Theme.typography.textRenderType
                }

                Text {
                    width: parent.width
                    visible: text.length > 0
                    text: root.notification?.body ?? ""
                    textFormat: Text.StyledText
                    color: Theme.colors.text
                    font.family: Theme.typography.fontFamily
                    font.pointSize: Theme.typography.notificationFontPointSize
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    renderType: Theme.typography.textRenderType
                }
            }
        }

        Flow {
            width: parent.width
            spacing: Theme.notifications.spacing
            visible: root.buttons.length > 0

            Repeater {
                model: root.buttons

                delegate: Rectangle {
                    id: button

                    required property NotificationAction modelData

                    width: Math.min(content.width, label.implicitWidth + Theme.notifications.padding * 2)
                    height: label.implicitHeight + Theme.notifications.spacing * 2
                    radius: Theme.notifications.spacing
                    color: mouse.containsMouse ? Theme.colors.menuSelection : Theme.colors.transparent
                    border.color: Theme.colors.menuBorder

                    Connections {
                        function onTextChanged() {
                            root.restartTimeout();
                        }

                        target: button.modelData
                    }

                    Text {
                        id: label

                        anchors.centerIn: parent
                        width: parent.width - Theme.notifications.padding * 2
                        text: button.modelData.text
                        textFormat: Text.PlainText
                        color: Theme.colors.text
                        font.family: Theme.typography.fontFamily
                        font.pointSize: Theme.typography.notificationFontPointSize
                        elide: Text.ElideRight
                        renderType: Theme.typography.textRenderType
                    }

                    MouseArea {
                        id: mouse

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor

                        onClicked: button.modelData.invoke()
                    }
                }
            }
        }
    }
}
