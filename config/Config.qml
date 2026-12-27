pragma Singleton

import QtQml
import Quickshell
import Quickshell.Io

QtObject {
    property alias barStyle: persisted.barStyle
    property string wallpaperPath: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/quickshell/wallpaper"
    readonly property int notificationTimeout: 5000
    readonly property int maxVisibleNotifications: 5

    readonly property var preferredScreen: resolvePreferredOutput()

    readonly property JsonAdapter persistentOptions: JsonAdapter {
        id: persisted

        property string barStyle: "notch"
        property list<string> outputPriority: []

        onBarStyleChanged: {
            if (barStyle !== "pill" && barStyle !== "notch")
                barStyle = "notch";
        }
    }

    function resolvePreferredOutput(): var {
        for (const name of persisted.outputPriority) {
            const screen = screenForOutput(name);
            if (screen)
                return screen;
        }
        return Quickshell.screens[0];
    }

    function screenForOutput(name: string): var {
        return Quickshell.screens.find(screen => screen.name === name);
    }
}
