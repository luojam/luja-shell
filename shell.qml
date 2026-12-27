//@ pragma UseQApplication
//@ pragma DefaultEnv QT_QPA_PLATFORMTHEME = gtk3

import Quickshell
import "config"
import "modules/bar"
import "modules/connectivity"
import "modules/menu"
import "modules/notifications"
import "modules/wallpaper"

ShellRoot {
    Settings {}

    Wallpaper {}

    Connectivity {
        id: connectivityState
    }

    Bar {
        connectivity: connectivityState
    }

    Menu {}

    Notifications {}
}
