// Windows adapter for qs.services.Nmcli.  NetworkManager does not exist on
// Windows; connectivity comes from WinINet through WindowsInfo.interface.
pragma Singleton

import QtQuick
import Quickshell
import qs.utils

Singleton {
    id: root

    readonly property bool connected: WindowsInfo.networkConnected
    readonly property var activeEthernet: null
    readonly property var active: connected ? ({ active: true, strength: 80, ssid: "Windows", security: "" }) : null
    readonly property var networks: active ? [active] : []
    readonly property bool wifiEnabled: true
    readonly property bool scanning: false
    property var wirelessInterfaces: []
    property var ethernetInterfaces: []
    property var ethernetDevices: []
    property bool isConnected: connected
}
