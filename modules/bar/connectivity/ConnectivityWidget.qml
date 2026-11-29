pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
import "../../../config"
import "../../connectivity"

Row {
    id: root

    required property Connectivity connectivity

    readonly property bool wifiOpen: popup.visible && popup.page === wifiPage
    readonly property bool bluetoothOpen: popup.visible && popup.page === bluetoothPage

    spacing: Theme.bar.spacing

    onEnabledChanged: if (!enabled)
        popup.visible = false
    onWifiOpenChanged: {
        if (wifiOpen)
            connectivity.wifi.requestScan(root);
        else
            connectivity.wifi.releaseScan(root);
    }
    onBluetoothOpenChanged: {
        if (bluetoothOpen)
            connectivity.bluetooth.requestScan(root);
        else
            connectivity.bluetooth.releaseScan(root);
    }

    Component.onDestruction: {
        connectivity?.wifi?.releaseScan(root);
        connectivity?.bluetooth?.releaseScan(root);
    }

    component StatusButton: T.AbstractButton {
        id: button

        required property string glyph
        property point opticalOffset: Qt.point(0, 0)

        implicitWidth: contentItem.implicitWidth + Theme.bar.widgetPadding * 2
        implicitHeight: Theme.bar.widgetHeight
        Accessible.name: text

        HoverHandler {
            enabled: button.enabled
            cursorShape: Qt.PointingHandCursor
        }

        background: Rectangle {
            radius: Theme.bar.widgetRadius
            color: button.visualFocus ? Theme.colors.menuSelection : Theme.colors.transparent
        }

        contentItem: Item {
            implicitWidth: icon.implicitWidth

            Text {
                id: icon

                readonly property rect inkBounds: iconMetrics.tightBoundingRect(text)

                x: (parent.width - inkBounds.width) / 2 - inkBounds.x + button.opticalOffset.x
                y: (parent.height - inkBounds.height) / 2 - inkBounds.y - baselineOffset + button.opticalOffset.y
                text: button.glyph
                color: Theme.colors.text
                renderType: Theme.typography.textRenderType
                font.family: Theme.typography.iconFontFamily
                font.styleName: Theme.typography.iconFontStyle
                font.pixelSize: Theme.typography.volumeIconFontPixelSize
                font.hintingPreference: Theme.typography.fontHintingPreference
            }

            FontMetrics {
                id: iconMetrics
                font: icon.font
            }
        }
    }

    StatusButton {
        id: wifiButton

        text: "Wi-Fi"
        opticalOffset: Qt.point(1, 1)
        glyph: !root.connectivity.wifi.powered ? "\u{f05aa}" : root.connectivity.wifi.connected ? "\u{f05a9}" : "\u{f092f}"
        onClicked: popup.toggle(wifiButton, wifiPage)
    }

    StatusButton {
        id: bluetoothButton

        text: "Bluetooth"
        glyph: !root.connectivity.bluetooth.powered ? "\u{f00b2}" : root.connectivity.bluetooth.connected ? "\u{f00b1}" : "\u{f00af}"
        onClicked: popup.toggle(bluetoothButton, bluetoothPage)
    }

    Component {
        id: wifiPage

        WifiMenu {
            controller: root.connectivity.wifi
        }
    }

    Component {
        id: bluetoothPage

        BluetoothMenu {
            controller: root.connectivity.bluetooth
        }
    }

    ConnectivityPopup {
        id: popup
    }
}
