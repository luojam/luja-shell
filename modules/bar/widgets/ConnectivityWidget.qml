pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
import qs.config
import qs.modules.bar.widgets.connectivity
import qs.modules.connectivity

Row {
    id: root

    required property Connectivity connectivity

    spacing: Theme.bar.spacing

    onEnabledChanged: if (!enabled)
        popup.visible = false

    ScanDemand.Request {
        demand: root.connectivity.wifi.scanDemand
        active: popup.visible && popup.pane === wifiPane
    }

    ScanDemand.Request {
        demand: root.connectivity.bluetooth.scanDemand
        active: popup.visible && popup.pane === bluetoothPane
    }

    StatusButton {
        id: wifiButton

        text: "Wi-Fi"
        opticalOffset: Qt.point(1, 1)
        glyph: {
            if (!root.connectivity.wifi.powered)
                return "\u{f05aa}";
            return root.connectivity.wifi.connected ? "\u{f05a9}" : "\u{f092f}";
        }

        onClicked: popup.toggle(wifiButton, wifiPane)
    }

    StatusButton {
        id: bluetoothButton

        text: "Bluetooth"
        glyph: {
            if (!root.connectivity.bluetooth.powered)
                return "\u{f00b2}";
            return root.connectivity.bluetooth.connected ? "\u{f00b1}" : "\u{f00af}";
        }

        onClicked: popup.toggle(bluetoothButton, bluetoothPane)
    }

    Component {
        id: wifiPane

        WifiPane {
            controller: root.connectivity.wifi
        }
    }

    Component {
        id: bluetoothPane

        BluetoothPane {
            controller: root.connectivity.bluetooth
        }
    }

    ConnectivityPopup {
        id: popup
    }

    component StatusButton: T.AbstractButton {
        id: button

        required property string glyph
        property point opticalOffset: Qt.point(0, 0)

        implicitWidth: contentItem.implicitWidth + Theme.bar.widgetPadding * 2
        implicitHeight: Theme.bar.widgetHeight
        Accessible.name: text

        background: Rectangle {
            radius: Theme.bar.widgetRadius
            color: button.visualFocus ? Theme.colors.menuSelection : Theme.colors.transparent
        }
        contentItem: Item { // qmllint disable deferred-property-id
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
                font.pixelSize: Theme.typography.barIconFontPixelSize
                font.hintingPreference: Theme.typography.fontHintingPreference
            }

            FontMetrics {
                id: iconMetrics

                font: icon.font
            }
        }

        HoverHandler {
            enabled: button.enabled
            cursorShape: Qt.PointingHandCursor
        }
    }
}
