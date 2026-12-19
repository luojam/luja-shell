pragma Singleton

import QtQml
import Quickshell
import Quickshell.Io

QtObject {
    property string preferredOutput: "DP-3"
    property alias barStyle: persisted.barStyle
    property string wallpaperPath: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/quickshell/wallpaper"
    readonly property int notificationTimeout: 5000
    readonly property int maxVisibleNotifications: 5

    readonly property var preferredScreen: screenForOutput(preferredOutput)

    function screenForOutput(name: string): var {
        return Quickshell.screens.find(screen => screen.name === name) ?? Quickshell.screens[0];
    }

    readonly property JsonAdapter persistentOptions: JsonAdapter {
        id: persisted

        property string barStyle: "notch"

        onBarStyleChanged: {
            if (barStyle !== "pill" && barStyle !== "notch")
                barStyle = "notch";
        }
    }
}
