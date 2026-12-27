import Quickshell

Scope {
    readonly property alias wifi: wifi
    readonly property alias bluetooth: bluetooth

    WifiController {
        id: wifi
    }

    BluetoothController {
        id: bluetooth
    }
}
