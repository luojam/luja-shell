pragma Singleton

import Quickshell
import Quickshell.Hyprland

Singleton {
    readonly property ShellScreen primary: resolvePrimaryScreen()
    readonly property ShellScreen focused: screenForMonitor(Hyprland.focusedMonitor) ?? primary

    function resolvePrimaryScreen(): ShellScreen {
        const workspace = Hyprland.workspaces.values.find(ws => ws.id === 1);
        return screenForMonitor(workspace?.monitor ?? null) ?? Quickshell.screens[0] ?? null;
    }

    function screenForMonitor(monitor: HyprlandMonitor): ShellScreen {
        return Quickshell.screens.find(screen => screen.name === monitor?.name) ?? null;
    }
}
