pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import "../../../config"
import "../../connectivity"

Column {
    id: root

    required property BluetoothController controller

    property bool forgetMode: false
    property BluetoothDevice confirmForget: null

    spacing: Theme.menu.rowSpacing

    Connections {
        target: root.controller

        function onPoweredChanged(): void {
            if (!root.controller.powered)
                root.forgetMode = false;
        }
    }

    onForgetModeChanged: confirmForget = null

    MenuRow {
        width: root.width
        title: "Bluetooth"
        detail: root.controller.powerDetail
        enabled: root.controller.canTogglePower
        actionText: enabled ? (root.controller.powered ? "Turn off" : "Turn on") : ""
        onClicked: root.controller.togglePower()
    }

    MenuHeading {
        width: root.width
        visible: root.controller.powered
        title: "Paired devices"
        actionText: pairedDevices.count === 0 ? "" : (root.forgetMode ? "Cancel" : "Forget…")
        onClicked: root.forgetMode = !root.forgetMode
    }

    MenuRow {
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

        MenuRow {
            id: pairedRow

            required property BluetoothDevice modelData
            readonly property bool changing: root.controller.isChanging(modelData)
            readonly property bool confirming: root.confirmForget === modelData
            readonly property int request: root.controller.deviceRequest(modelData)

            width: root.width
            visible: root.controller.powered
            title: modelData.name || modelData.address
            detail: {
                if (confirming)
                    return "Remove this pairing?";
                if (changing)
                    return modelData.state === BluetoothDeviceState.Connecting ? "Connecting…" : "Disconnecting…";
                if (modelData.blocked)
                    return "Blocked";
                if (request === BluetoothController.Connect && !modelData.connected)
                    return "Could not connect · Retry";
                if (request === BluetoothController.Disconnect && modelData.connected)
                    return "Could not disconnect · Retry";
                if (modelData.connected && modelData.batteryAvailable)
                    return "Connected · " + Math.round(modelData.battery * 100) + "% battery";
                return modelData.connected ? "Connected" : "Disconnected";
            }
            enabled: root.forgetMode ? root.controller.canForget(modelData) : root.controller.canToggleConnection(modelData)
            actionText: {
                if (!enabled)
                    return "";
                if (confirming)
                    return "Confirm";
                if (root.forgetMode)
                    return "Forget…";
                return modelData.connected ? "Disconnect" : "Connect";
            }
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

    MenuHeading {
        width: root.width
        visible: root.controller.powered
        title: root.controller.scanStarting ? "Starting scan…" : root.controller.discovering ? "Scanning nearby…" : "Nearby devices"
        actionText: {
            if (root.controller.canStopScan)
                return root.controller.scanStarting ? "Cancel" : "Stop";
            return root.controller.canStartScan ? "Scan" : "";
        }
        onClicked: root.controller.canStopScan ? root.controller.stopScan() : root.controller.startScan()
    }

    MenuRow {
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

        MenuRow {
            required property BluetoothDevice modelData

            width: root.width
            visible: root.controller.powered
            title: modelData.name || modelData.address
            detail: {
                if (modelData.blocked)
                    return "Blocked";
                if (modelData.pairing)
                    return "Pairing… Check your pairing agent for a prompt.";
                if (root.controller.deviceRequest(modelData) === BluetoothController.Pair)
                    return "Not paired · Check your pairing agent and retry.";
                return modelData.address;
            }
            enabled: root.controller.canTogglePairing(modelData)
            actionText: !enabled ? "" : modelData.pairing ? "Cancel" : "Pair"
            onClicked: root.controller.togglePairing(modelData)
        }
    }
}
