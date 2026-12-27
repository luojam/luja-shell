import QtQuick
import Quickshell.Services.UPower
import qs.config
import qs.modules.bar.style

Row {
    id: root

    readonly property UPowerDevice battery: UPower.displayDevice
    readonly property int percentage: Math.round(battery.percentage * 100)
    readonly property bool charging: battery.state === UPowerDeviceState.Charging
    readonly property bool low: !charging && percentage <= 15

    function resolveIcon(): string {
        if (charging)
            return "\u{f0084}";
        if (low)
            return "\u{f0083}";
        // Nerd Font's 10% through 90% battery glyphs are consecutive.
        const level = Math.round(percentage / 10);
        return level >= 10 ? "\u{f0079}" : String.fromCodePoint(0xf0079 + level);
    }

    visible: battery.ready && battery.isPresent && battery.isLaptopBattery
    height: Theme.bar.widgetHeight
    leftPadding: Theme.bar.widgetPadding
    rightPadding: Theme.bar.widgetPadding
    spacing: Theme.bar.spacing

    BarText {
        anchors.verticalCenter: parent.verticalCenter
        font.family: Theme.typography.iconFontFamily
        font.styleName: Theme.typography.iconFontStyle
        font.pixelSize: Theme.typography.barIconFontPixelSize
        color: root.low ? Theme.colors.critical : Theme.colors.text
        text: root.resolveIcon()
    }

    BarText {
        anchors.verticalCenter: parent.verticalCenter
        text: root.percentage + "%"
    }
}
