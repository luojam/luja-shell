//@ pragma UseQApplication
//@ pragma DefaultEnv QT_QPA_PLATFORMTHEME = gtk3

import Quickshell
import qs.config
import qs.modules.bar
import qs.modules.connectivity
import qs.modules.menu
import qs.modules.notifications
import qs.modules.wallpaper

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
