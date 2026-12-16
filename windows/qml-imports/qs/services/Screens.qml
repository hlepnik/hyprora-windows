// Windows adapter for qs.services.Screens.  QGuiApplication screens are
// wrapped as ShellScreen objects by WindowsInfo.
pragma Singleton

import QtQuick
import Quickshell
import Hyprstack.Config

Singleton {
    id: root

    readonly property var screens: WindowsInfo.screens

    function isExcluded(screen: var): bool {
        return false;
    }
}
