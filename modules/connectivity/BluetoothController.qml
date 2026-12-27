pragma ComponentBehavior: Bound

import QtQml
import QtQml.Models
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io

Scope {
    id: root

    enum DeviceStatus {
        Blocked,
        Unpaired,
        Pairing,
        PairingFailed,
        Disconnected,
        Connecting,
        ConnectFailed,
        Connected,
        Disconnecting,
        DisconnectFailed
    }

    // Quickshell falls back to Disabled when BlueZ lacks PowerState, even if Powered is true.
    readonly property bool powered: state.adapter?.state === BluetoothAdapterState.Enabled || (state.adapter?.state === BluetoothAdapterState.Disabled && state.adapter.enabled)
    readonly property bool canTogglePower: powered || state.adapter?.state === BluetoothAdapterState.Disabled
    readonly property bool connected: state.devices.some(device => device.connected)
    readonly property string powerDetail: resolvePowerDetail()
    readonly property var pairedDevices: state.devices.filter(device => device.paired)
    readonly property var nearbyDevices: state.devices.filter(device => !device.paired)
    readonly property bool discovering: state.adapter?.discovering ?? false
    readonly property bool canStopScan: state.adapter !== null && session.adapter === state.adapter && scanTimer.running && !state.stopRequested
    readonly property bool scanStarting: canStopScan && !discovering
    readonly property bool canStartScan: scanDemand.requested && powered && !discovering && !scanTimer.running && (!session.adapter || session.adapter === state.adapter)
    readonly property ScanDemand scanDemand: ScanDemand {
        onOwnerChanged: {
            if (owner)
                Qt.callLater(state.syncDiscovery);
            else
                root.stopScan();
        }
    }

    function resolvePowerDetail(): string {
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

    function togglePower(): void {
        if (canTogglePower)
            state.adapter.enabled = !powered;
    }

    function deviceStatus(device: BluetoothDevice): int {
        if (!device.paired) {
            if (device.blocked)
                return BluetoothController.Blocked;
            if (device.pairing)
                return BluetoothController.Pairing;
            return state.attempts.get(device) === BluetoothController.Pairing ? BluetoothController.PairingFailed : BluetoothController.Unpaired;
        }

        if (device.state === BluetoothDeviceState.Connecting)
            return BluetoothController.Connecting;
        if (device.state === BluetoothDeviceState.Disconnecting)
            return BluetoothController.Disconnecting;
        if (device.blocked)
            return BluetoothController.Blocked;

        const attempt = state.attempts.get(device);
        if (device.connected)
            return attempt === BluetoothController.Disconnecting ? BluetoothController.DisconnectFailed : BluetoothController.Connected;
        return attempt === BluetoothController.Connecting ? BluetoothController.ConnectFailed : BluetoothController.Disconnected;
    }

    function canForget(device: BluetoothDevice): bool {
        if (!state.hasDevice(device) || !device.paired)
            return false;

        const status = deviceStatus(device);
        return status !== BluetoothController.Connecting && status !== BluetoothController.Disconnecting;
    }

    function forget(device: BluetoothDevice): void {
        if (canForget(device))
            device.forget();
    }

    function canToggleConnection(device: BluetoothDevice): bool {
        return canForget(device) && !device.blocked;
    }

    function toggleConnection(device: BluetoothDevice): void {
        if (!canToggleConnection(device))
            return;

        device.connected = !device.connected;
    }

    function canTogglePairing(device: BluetoothDevice): bool {
        return state.hasDevice(device) && !device.paired && !device.blocked;
    }

    function togglePairing(device: BluetoothDevice): void {
        if (!canTogglePairing(device))
            return;

        if (device.pairing) {
            state.clearAttempt(device);
            device.cancelPair();
        } else {
            device.pair();
        }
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
        if (powered && scanDemand.requested)
            state.retryAfterPowerOn = true;
        Qt.callLater(state.syncDiscovery);
    }
    Component.onDestruction: stopScan()

    QtObject {
        id: state

        readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
        readonly property var devices: adapter?.devices.values ?? []
        property var attempts: new Map()
        property bool stopRequested: false
        property bool autoStartPending: false
        property bool retryAfterPowerOn: false

        function hasDevice(device: BluetoothDevice): bool {
            return root.powered && device !== null && device.adapter === adapter;
        }

        function recordAttempt(device: BluetoothDevice, status: int): void {
            attempts = new Map(attempts).set(device, status);
        }

        function clearAttempt(device: BluetoothDevice): void {
            if (!attempts.has(device))
                return;

            const remaining = new Map(attempts);
            remaining.delete(device);
            attempts = remaining;
        }

        function syncDiscovery(): void {
            autoStartPending = root.scanDemand.requested && root.powered;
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

        onAdapterChanged: Qt.callLater(syncDiscovery)
        onDevicesChanged: {
            if (attempts.size)
                attempts = new Map([...attempts].filter(([device]) => devices.includes(device)));
        }
    }

    Process {
        id: agent

        command: ["bluetoothctl", "--agent", "NoInputNoOutput"]
        running: root.powered
        stdinEnabled: true

        stdout: SplitParser {
            onRead: line => {
                if (line.endsWith("Agent registered"))
                    agent.write("default-agent\n");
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

            function onStateChanged(): void {
                if (!modelData.paired)
                    return;

                const status = root.deviceStatus(modelData);
                if (status === BluetoothController.Connecting || status === BluetoothController.Disconnecting)
                    state.recordAttempt(modelData, status);
            }

            function onConnectedChanged(): void {
                if (state.attempts.get(modelData) !== BluetoothController.Pairing)
                    state.clearAttempt(modelData);
            }

            function onPairingChanged(): void {
                if (modelData.pairing)
                    state.recordAttempt(modelData, BluetoothController.Pairing);
            }

            function onPairedChanged(): void {
                state.clearAttempt(modelData);
            }

            target: modelData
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

        target: session.adapter
    }
}
