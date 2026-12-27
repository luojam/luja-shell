pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs.config
import qs.modules.connectivity

Column {
    id: root

    required property BluetoothController controller
    property bool forgetMode: false
    property BluetoothDevice confirmForget: null

    spacing: Theme.menu.rowSpacing

    onForgetModeChanged: confirmForget = null

    Connections {
        function onPoweredChanged(): void {
            if (!root.controller.powered)
                root.forgetMode = false;
        }

        target: root.controller
    }

    PaneRow {
        width: root.width
        title: "Bluetooth"
        detail: root.controller.powerDetail
        enabled: root.controller.canTogglePower
        actionText: {
            if (!enabled)
                return "";
            return root.controller.powered ? "Turn off" : "Turn on";
        }

        onClicked: root.controller.togglePower()
    }

    PaneHeading {
        width: root.width
        visible: root.controller.powered
        title: "Paired devices"
        actionText: {
            if (pairedDevices.count === 0)
                return "";
            return root.forgetMode ? "Cancel" : "Forget…";
        }

        onClicked: root.forgetMode = !root.forgetMode
    }

    PaneRow {
        width: root.width
        visible: root.controller.powered && pairedDevices.count === 0
        title: "No paired devices"
        enabled: false
    }

    Repeater {
        id: pairedDevices

        model: ScriptModel {
            values: root.controller.pairedDevices
            comparisonMode: ObjectComparison.Identity
        }

        onCountChanged: if (count === 0)
            root.forgetMode = false

        PaneRow {
            id: pairedRow

            required property BluetoothDevice modelData
            readonly property bool confirming: root.confirmForget === modelData
            readonly property int status: root.controller.deviceStatus(modelData)

            function resolveDeviceDetail(): string {
                if (confirming)
                    return "Remove this pairing?";
                switch (status) {
                case BluetoothController.Connecting:
                    return "Connecting…";
                case BluetoothController.Disconnecting:
                    return "Disconnecting…";
                case BluetoothController.Blocked:
                    return "Blocked";
                case BluetoothController.ConnectFailed:
                    return "Could not connect · Retry";
                case BluetoothController.DisconnectFailed:
                    return "Could not disconnect · Retry";
                case BluetoothController.Connected:
                    if (modelData.batteryAvailable)
                        return "Connected · " + Math.round(modelData.battery * 100) + "% battery";
                    return "Connected";
                default:
                    return "Disconnected";
                }
            }

            function resolveActionText(): string {
                if (!enabled)
                    return "";
                if (confirming)
                    return "Confirm";
                if (root.forgetMode)
                    return "Forget…";
                return modelData.connected ? "Disconnect" : "Connect";
            }

            width: root.width
            visible: root.controller.powered
            title: modelData.name || modelData.address
            detail: resolveDeviceDetail()
            enabled: root.forgetMode ? root.controller.canForget(modelData) : root.controller.canToggleConnection(modelData)
            actionText: resolveActionText()

            onClicked: {
                if (root.forgetMode) {
                    if (confirming) {
                        root.forgetMode = false;
                        root.controller.forget(modelData);
                    } else {
                        root.confirmForget = modelData;
                    }
                } else {
                    root.controller.toggleConnection(modelData);
                }
            }
        }
    }

    PaneHeading {
        width: root.width
        visible: root.controller.powered
        title: {
            if (root.controller.scanStarting)
                return "Starting scan…";
            return root.controller.discovering ? "Scanning nearby…" : "Nearby devices";
        }
        actionText: {
            if (root.controller.canStopScan)
                return root.controller.scanStarting ? "Cancel" : "Stop";
            return root.controller.canStartScan ? "Scan" : "";
        }

        onClicked: root.controller.canStopScan ? root.controller.stopScan() : root.controller.startScan()
    }

    PaneRow {
        width: root.width
        visible: root.controller.powered && nearbyDevices.count === 0
        title: "No nearby devices"
        detail: "Put your device in pairing mode."
        enabled: false
    }

    Repeater {
        id: nearbyDevices

        model: ScriptModel {
            values: root.controller.nearbyDevices
            comparisonMode: ObjectComparison.Identity
        }

        PaneRow {
            required property BluetoothDevice modelData
            readonly property int status: root.controller.deviceStatus(modelData)

            function resolveDeviceDetail(): string {
                switch (status) {
                case BluetoothController.Blocked:
                    return "Blocked";
                case BluetoothController.Pairing:
                    return "Pairing… Check your pairing agent for a prompt.";
                case BluetoothController.PairingFailed:
                    return "Not paired · Check your pairing agent and retry.";
                default:
                    return modelData.address;
                }
            }

            width: root.width
            visible: root.controller.powered
            title: modelData.name || modelData.address
            detail: resolveDeviceDetail()
            enabled: root.controller.canTogglePairing(modelData)
            actionText: {
                if (!enabled)
                    return "";
                return status === BluetoothController.Pairing ? "Cancel" : "Pair";
            }

            onClicked: root.controller.togglePairing(modelData)
        }
    }
}
