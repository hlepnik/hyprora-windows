// Windows adapter placeholder for Quickshell.Hyprland.  The Hyprland types
// imported by the original Hyprstack QML (HyprlandMonitor, HyprlandWorkspace,
// HyprlandToplevel) are replaced with plain `var` annotations in the port;
// this singleton only keeps the module import resolvable.
pragma Singleton

import QtQuick

QtObject {
    readonly property bool available: false
}
