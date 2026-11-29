pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Networking

Scope {
    id: root

    enum Phase {
        Idle,
        Starting,
        StartingTimedOut,
        Activating,
        Finishing
    }

    signal passwordRequested(network: WifiNetwork)

    readonly property bool canTogglePower: state.device !== null && Networking.wifiHardwareEnabled
    readonly property bool powered: state.activeDevice !== null
    readonly property bool connected: state.activeDevice?.connected ?? false
    readonly property string powerDetail: {
        if (Networking.backend === NetworkBackendType.None)
            return "NetworkManager unavailable";
        if (!state.device)
            return "No Wi-Fi adapter";
        if (!Networking.wifiHardwareEnabled)
            return "Blocked by radio switch";
        return powered ? state.device.name : "Powered off";
    }

    readonly property var networks: {
        const connected = [];
        const available = [];
        const unseen = [];
        for (const network of state.activeDevice?.networks.values ?? []) {
            if (network.connected)
                connected.push(network);
            else if (isUnseen(network))
                unseen.push(network);
            else
                available.push(network);
        }
        return connected.concat(available, unseen);
    }
    readonly property WifiNetwork connectingNetwork: pending ? state.network : null
    readonly property bool pending: state.tracking && state.phase !== WifiController.StartingTimedOut

    function requestScan(owner: QtObject): void {
        state.scanOwner = owner;
    }

    function releaseScan(owner: QtObject): void {
        if (state.scanOwner === owner)
            state.scanOwner = null;
    }

    function togglePower(): void {
        if (canTogglePower)
            Networking.wifiEnabled = !Networking.wifiEnabled;
    }

    function isUnseen(network: WifiNetwork): bool {
        return network.known && !network.connected && network.signalStrength === 0;
    }

    function supportsConnection(network: WifiNetwork): bool {
        return state.canConnectWithoutPassword(network) || state.usesPassword(network);
    }

    function canChoose(network: WifiNetwork): bool {
        return state.isActiveNetwork(network) && !pending && !network.stateChanging && (network.connected || supportsConnection(network));
    }

    function choose(network: WifiNetwork): void {
        if (!canChoose(network))
            return;

        if (network.connected) {
            network.disconnect();
        } else if (state.canConnectWithoutPassword(network)) {
            state.beginConnection(network, false);
            network.connect();
        } else {
            passwordRequested(network);
        }
    }

    function canEnterPassword(network: WifiNetwork): bool {
        return state.isActiveNetwork(network) && !network.connected && state.usesPassword(network);
    }

    function canSubmitPassword(network: WifiNetwork): bool {
        return canEnterPassword(network) && !pending && !network.stateChanging;
    }

    function submitPassword(network: WifiNetwork, psk: string): string {
        if (!canSubmitPassword(network) || !psk.length)
            return "";
        if (network.security !== WifiSecurityType.Sae && !state.isValidWpaKey(psk))
            return "Use 8–63 UTF-8 bytes or 64 hexadecimal digits.";

        state.beginConnection(network, true);
        network.connectWithPsk(psk);
        return "";
    }

    function canForget(network: WifiNetwork): bool {
        return state.isActiveNetwork(network) && network.known && !network.connected && !network.stateChanging && !pending && !(state.tracking && state.network === network);
    }

    function forget(network: WifiNetwork): void {
        if (canForget(network))
            network.forget();
    }

    Component.onDestruction: state.scanOwner = null

    QtObject {
        id: state

        readonly property WifiDevice device: {
            const devices = Networking.devices.values.filter(device => device.type === DeviceType.Wifi && device.nmManaged);
            return devices.find(device => device.connected) ?? devices[0] ?? null;
        }
        readonly property WifiDevice activeDevice: Networking.wifiEnabled && Networking.wifiHardwareEnabled ? device : null

        property QtObject scanOwner: null
        property WifiNetwork network: null
        property int phase: WifiController.Idle
        property bool usedPassword: false
        readonly property bool tracking: network !== null && phase !== WifiController.Idle

        onActiveDeviceChanged: network = null
        onNetworkChanged: {
            phase = WifiController.Idle;
            usedPassword = false;
        }

        function isActiveNetwork(network: WifiNetwork): bool {
            return activeDevice !== null && network !== null && network.device === activeDevice;
        }

        function beginConnection(network: WifiNetwork, usedPassword: bool): void {
            state.network = network;
            state.usedPassword = usedPassword;
            phase = WifiController.Starting;
        }

        function usesPassword(network: WifiNetwork): bool {
            return network.security === WifiSecurityType.WpaPsk || network.security === WifiSecurityType.Wpa2Psk || network.security === WifiSecurityType.Sae;
        }

        function canConnectWithoutPassword(network: WifiNetwork): bool {
            return network.known || network.security === WifiSecurityType.Open || network.security === WifiSecurityType.Owe;
        }

        function isValidWpaKey(psk: string): bool {
            let byteLength = 0;
            for (const character of psk) {
                const codePoint = character.codePointAt(0);
                if (codePoint < 0x80)
                    byteLength += 1;
                else if (codePoint < 0x800)
                    byteLength += 2;
                else if (codePoint < 0x10000)
                    byteLength += 3;
                else
                    byteLength += 4;
            }

            if (byteLength === 64)
                return /^[0-9a-fA-F]{64}$/.test(psk);
            return byteLength >= 8 && byteLength <= 63;
        }

        function notify(message: string): void {
            const name = network?.name || "Unnamed network";
            Quickshell.execDetached(["notify-send", "--app-name=luja-shell", "--", "Wi-Fi: " + name, message]);
        }

        function fail(message: string, needsPassword: bool): void {
            const failedNetwork = network;
            const retryPassword = (usedPassword || needsPassword) && isActiveNetwork(failedNetwork);
            notify(message);
            network = null;
            if (retryPassword)
                root.passwordRequested(failedNetwork);
        }
    }

    Binding {
        target: state.activeDevice
        property: "scannerEnabled"
        when: state.scanOwner !== null && state.activeDevice !== null
        value: true
    }

    Timer {
        interval: state.phase === WifiController.Finishing ? 250 : 15000
        running: state.tracking && (state.phase === WifiController.Starting || state.phase === WifiController.Finishing)
        onTriggered: {
            if (state.phase === WifiController.Finishing) {
                state.fail("Could not connect.", false);
            } else {
                state.phase = WifiController.StartingTimedOut;
                state.notify("Timed out waiting for NetworkManager. It may still connect.");
            }
        }
    }

    Connections {
        target: state.network

        function onConnectionFailed(reason): void {
            if (!state.tracking)
                return;

            const needsPassword = reason === ConnectionFailReason.NoSecrets && state.usesPassword(state.network);
            state.fail(needsPassword ? "A new password is needed." : ConnectionFailReason.toString(reason), needsPassword);
        }

        function onStateChanged(): void {
            const networkState = state.network?.state;
            if (networkState === ConnectionState.Connected)
                state.network = null;
            else if (state.tracking && networkState === ConnectionState.Connecting)
                state.phase = WifiController.Activating;
            else if (state.phase === WifiController.Activating && networkState === ConnectionState.Disconnected)
                state.phase = WifiController.Finishing;
        }
    }
}
