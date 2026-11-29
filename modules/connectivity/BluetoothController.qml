pragma ComponentBehavior: Bound

import QtQuick
import QtQml.Models
import Quickshell
import Quickshell.Bluetooth

Scope {
    id: root

    enum DeviceRequest {
        NoRequest,
        Connect,
        Disconnect,
        Pair
    }

    // Quickshell falls back to Disabled when BlueZ lacks PowerState, even if Powered is true.
    readonly property bool powered: state.adapter?.state === BluetoothAdapterState.Enabled || (state.adapter?.state === BluetoothAdapterState.Disabled && state.adapter.enabled)
    readonly property bool canTogglePower: powered || state.adapter?.state === BluetoothAdapterState.Disabled
    readonly property bool connected: state.devices.some(device => device.connected)
    readonly property string powerDetail: {
        if (!state.adapter)
            return "No Bluetooth adapter";
        switch (state.adapter.state) {
        case BluetoothAdapterState.Blocked:
            return "Blocked by radio switch";
        case BluetoothAdapterState.Enabling:
            return "Turning on…";
        case BluetoothAdapterState.Disabling:
            return "Turning off…";
        default:
            return powered ? state.adapter.name : "Powered off";
        }
    }

    readonly property var pairedDevices: state.devices.filter(device => device.paired)
    readonly property var nearbyDevices: state.devices.filter(device => !device.paired)
    readonly property bool discovering: state.adapter?.discovering ?? false
    readonly property bool canStopScan: state.adapter !== null && session.adapter === state.adapter && scanTimer.running && !state.stopRequested
    readonly property bool scanStarting: canStopScan && !discovering
    readonly property bool canStartScan: state.scanOwner !== null && powered && !discovering && !scanTimer.running && (!session.adapter || session.adapter === state.adapter)

    function togglePower(): void {
        if (canTogglePower)
            state.adapter.enabled = !powered;
    }

    function isChanging(device: BluetoothDevice): bool {
        return device.state === BluetoothDeviceState.Connecting || device.state === BluetoothDeviceState.Disconnecting;
    }

    function canForget(device: BluetoothDevice): bool {
        return state.hasDevice(device) && device.paired && !isChanging(device);
    }

    function forget(device: BluetoothDevice): void {
        if (canForget(device))
            device.forget();
    }

    function canToggleConnection(device: BluetoothDevice): bool {
        return canForget(device) && !device.blocked;
    }

    function deviceRequest(device: BluetoothDevice): int {
        return state.deviceRequests.get(device) ?? BluetoothController.NoRequest;
    }

    function toggleConnection(device: BluetoothDevice): void {
        if (!canToggleConnection(device))
            return;

        const connect = !device.connected;
        state.setDeviceRequest(device, connect ? BluetoothController.Connect : BluetoothController.Disconnect);
        device.connected = connect;
    }

    function canTogglePairing(device: BluetoothDevice): bool {
        return state.hasDevice(device) && !device.paired && !device.blocked;
    }

    function togglePairing(device: BluetoothDevice): void {
        if (!canTogglePairing(device))
            return;

        if (device.pairing) {
            state.setDeviceRequest(device, BluetoothController.NoRequest);
            device.cancelPair();
        } else {
            state.setDeviceRequest(device, BluetoothController.Pair);
            device.pair();
        }
    }

    function requestScan(owner: QtObject): void {
        state.scanOwner = owner;
    }

    function releaseScan(owner: QtObject): void {
        if (state.scanOwner === owner)
            state.scanOwner = null;
    }

    function startScan(): void {
        if (!canStartScan)
            return;

        state.autoStartPending = false;
        state.stopRequested = false;
        session.adapter = state.adapter;
        stopRetryTimer.stop();
        scanTimer.restart();
        state.adapter.discovering = true;
    }

    function stopScan(): void {
        state.autoStartPending = false;
        state.retryAfterPowerOn = false;
        state.requestStop();
    }

    onPoweredChanged: {
        if (powered && state.scanOwner)
            state.retryAfterPowerOn = true;
        Qt.callLater(state.syncDiscovery);
    }
    Component.onDestruction: stopScan()

    QtObject {
        id: state

        readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
        readonly property var devices: adapter?.devices.values ?? []
        property var deviceRequests: new Map()
        property QtObject scanOwner: null
        property bool stopRequested: false
        property bool autoStartPending: false
        property bool retryAfterPowerOn: false

        onAdapterChanged: Qt.callLater(syncDiscovery)
        onDevicesChanged: {
            if (deviceRequests.size)
                deviceRequests = new Map([...deviceRequests].filter(([device]) => devices.includes(device)));
        }
        onScanOwnerChanged: {
            if (scanOwner)
                Qt.callLater(syncDiscovery);
            else
                root.stopScan();
        }

        function hasDevice(device: BluetoothDevice): bool {
            return root.powered && device !== null && device.adapter === adapter;
        }

        function setDeviceRequest(device: BluetoothDevice, request: int): void {
            if (root.deviceRequest(device) === request)
                return;

            const requests = new Map(deviceRequests);
            if (request === BluetoothController.NoRequest)
                requests.delete(device);
            else
                requests.set(device, request);
            deviceRequests = requests;
        }

        function syncDiscovery(): void {
            autoStartPending = scanOwner !== null && root.powered;
            if (!autoStartPending || session.adapter !== adapter)
                requestStop();
            startIfPending();
        }

        function startIfPending(): void {
            if (autoStartPending)
                root.startScan();
        }

        function requestStop(): void {
            stopRequested = true;
            if (!session.adapter)
                scanTimer.stop();

            // Quickshell only sends StopDiscovery after BlueZ reports discovery.
            if (session.adapter?.discovering && !stopRetryTimer.running) {
                scanTimer.stop();
                stopRetryTimer.start();
                session.adapter.discovering = false;
            }
        }
    }

    Instantiator {
        model: ScriptModel {
            values: state.devices
            comparisonMode: ObjectComparison.Identity
        }

        delegate: Connections {
            required property BluetoothDevice modelData

            target: modelData

            function onConnectedChanged(): void {
                if (root.deviceRequest(modelData) !== BluetoothController.Pair)
                    state.setDeviceRequest(modelData, BluetoothController.NoRequest);
            }

            function onPairedChanged(): void {
                state.setDeviceRequest(modelData, BluetoothController.NoRequest);
            }
        }
    }

    PersistentProperties {
        id: session

        // BlueZ keeps Quickshell's discovery session across config reloads.
        property BluetoothAdapter adapter: null
        onReloaded: if (adapter?.discovering)
            stopRetryTimer.start()
    }

    Timer {
        id: scanTimer

        // Allow two seconds for startup, then scan for up to 30 seconds.
        interval: session.adapter?.discovering ? 30000 : 2000
        onTriggered: {
            // Quickshell reports power on before BlueZ is ready to start discovery.
            if (state.retryAfterPowerOn && !state.stopRequested && !session.adapter?.discovering)
                state.autoStartPending = true;
            state.retryAfterPowerOn = false;
            state.requestStop();
            Qt.callLater(state.startIfPending);
        }
    }

    Timer {
        id: stopRetryTimer

        interval: 1000
        onTriggered: {
            if (session.adapter?.discovering)
                session.adapter.discovering = false;
        }
    }

    Connections {
        target: session.adapter

        function onDiscoveringChanged(): void {
            if (!session.adapter?.discovering) {
                scanTimer.stop();
                stopRetryTimer.stop();
                session.adapter = null;
                state.startIfPending();
            } else if (state.stopRequested || !scanTimer.running) {
                state.requestStop();
            } else {
                state.retryAfterPowerOn = false;
            }
        }
    }
}
