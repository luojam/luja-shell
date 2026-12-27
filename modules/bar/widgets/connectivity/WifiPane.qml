pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Networking
import qs.config
import qs.modules.connectivity

Column {
    id: root

    required property WifiController controller
    property WifiNetwork networkToForget: null
    property WifiNetwork passwordNetwork: null
    readonly property bool confirmingForget: controller.canForget(networkToForget)
    readonly property bool showPassword: controller.canEnterPassword(passwordNetwork)
    readonly property bool showNetworks: !showPassword && !confirmingForget
    readonly property bool canSubmitPassword: controller.canSubmitPassword(passwordNetwork)

    function dismissPassword(): void {
        passwordNetwork = null;
    }

    function submitPassword(): void {
        if (!canSubmitPassword || !password.length)
            return;

        passwordError.text = controller.submitPassword(passwordNetwork, password.text);
        if (!passwordError.text)
            password.clear();
    }

    spacing: Theme.menu.rowSpacing

    onConfirmingForgetChanged: if (!confirmingForget)
        networkToForget = null
    onShowPasswordChanged: if (!showPassword)
        dismissPassword()

    Connections {
        function onPasswordRequested(network: WifiNetwork): void {
            root.networkToForget = null;
            root.passwordNetwork = network;
        }

        target: root.controller
    }

    PaneRow {
        width: root.width
        title: "Wi-Fi"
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
        visible: root.controller.powered && root.showNetworks
        title: "Networks"
    }

    PaneRow {
        width: root.width
        visible: root.controller.powered && root.showNetworks && networks.count === 0
        enabled: false
        title: "Looking for networks…"
    }

    Column {
        width: root.width
        visible: root.confirmingForget
        spacing: Theme.menu.rowSpacing

        onVisibleChanged: if (visible)
            cancelForget.forceActiveFocus()

        PaneHeading {
            id: cancelForget

            width: parent.width
            title: root.networkToForget?.name || "Unnamed network"
            actionText: "Cancel"

            onClicked: root.networkToForget = null
        }

        PaneRow {
            width: parent.width
            title: "Remove all saved profiles?"
            actionText: "Forget"

            onClicked: {
                root.controller.forget(root.networkToForget);
                root.networkToForget = null;
            }
        }
    }

    Column {
        width: root.width
        visible: root.showPassword
        spacing: Theme.menu.rowSpacing

        onVisibleChanged: {
            passwordError.text = "";
            password.clear();
            if (visible)
                password.forceActiveFocus();
        }

        PaneHeading {
            width: root.width
            title: root.passwordNetwork?.name || "Unnamed network"
            actionText: root.controller.pending ? "" : "Back"

            onClicked: root.dismissPassword()
        }

        TextField {
            id: password

            width: root.width
            placeholderText: "Wi-Fi password"
            readOnly: root.controller.pending
            echoMode: TextInput.Password
            passwordMaskDelay: 0
            inputMethodHints: Qt.ImhHiddenText | Qt.ImhNoPredictiveText | Qt.ImhSensitiveData
            color: Theme.colors.text
            placeholderTextColor: Theme.colors.mutedText
            font.family: Theme.typography.fontFamily
            font.pixelSize: Theme.typography.barFontPixelSize
            padding: Theme.menu.rowPadding

            background: Rectangle {
                color: Theme.colors.barBackground
                radius: Theme.menu.rowRadius
                border.color: {
                    if (passwordError.visible)
                        return Theme.colors.critical;
                    return password.activeFocus ? Theme.colors.accent : Theme.colors.menuBorder;
                }
            }

            onTextEdited: passwordError.text = ""
            onAccepted: root.submitPassword()
        }

        Text {
            id: passwordError

            width: parent.width
            visible: text.length > 0
            wrapMode: Text.WordWrap
            color: Theme.colors.critical
            font.family: Theme.typography.fontFamily
            font.pixelSize: Theme.typography.barFontPixelSize
        }

        PaneRow {
            width: root.width
            title: root.controller.pending ? "Connecting…" : "Connect"
            enabled: password.length > 0 && root.canSubmitPassword

            onClicked: root.submitPassword()
        }
    }

    Repeater {
        id: networks

        model: ScriptModel {
            comparisonMode: ObjectComparison.Identity
            values: root.controller.networks
        }

        RowLayout {
            id: networkRow

            required property WifiNetwork modelData

            width: root.width
            visible: root.showNetworks
            spacing: Theme.menu.rowSpacing

            PaneRow {
                readonly property WifiNetwork network: networkRow.modelData
                readonly property bool unseen: root.controller.isUnseen(network)
                readonly property bool supported: root.controller.supportsConnection(network)
                readonly property bool waiting: root.controller.connectingNetwork === network

                function resolveNetworkDetail(): string {
                    if (unseen)
                        return "Saved · Not seen in scan";
                    const strength = Math.round(network.signalStrength * 100);
                    const security = WifiSecurityType.toString(network.security);
                    return strength + "% · " + security + (network.known ? " · Saved" : "");
                }

                function resolveActionText(): string {
                    if (waiting)
                        return "Connecting…";
                    if (network.stateChanging)
                        return ConnectionState.toString(network.state);
                    if (network.connected)
                        return "Disconnect";
                    return supported ? "Connect" : "Setup required";
                }

                Layout.fillWidth: true
                enabled: root.controller.canChoose(network)
                title: network.name || "Unnamed network"
                detail: resolveNetworkDetail()
                actionText: resolveActionText()

                onClicked: root.controller.choose(network)
            }

            PaneRow {
                Layout.preferredWidth: implicitContentWidth + leftPadding + rightPadding
                visible: root.controller.canForget(networkRow.modelData)
                title: "Forget"
                Accessible.name: "Forget " + (networkRow.modelData.name || "unnamed network")

                onClicked: root.networkToForget = networkRow.modelData
            }
        }
    }
}
