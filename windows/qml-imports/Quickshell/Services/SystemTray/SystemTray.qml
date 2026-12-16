// Windows adapter for Quickshell.Services.SystemTray.SystemTray.
// The Windows notification-area bridge is not wired yet; the list is empty,
// which keeps the original Tray item hidden at zero width.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property var items: ({ values: [] })
}
