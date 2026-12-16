// Windows adapter for Quickshell.Bluetooth.Bluetooth.
// No WinRT Bluetooth radio bridge is wired yet, so there is no adapter.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property var defaultAdapter: null
    readonly property var devices: ({ values: [] })
}
