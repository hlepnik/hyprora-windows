// Windows adapter for qs.services.VPN.  On Windows VPN profiles are the
// Remote Access Service (RAS) phonebook entries enumerated by
// WindowsInfo.vpnConnections(); the same public surface used by VpnToggle and
// the VPN quick-actions popout is kept.
pragma Singleton

import QtQuick
import Quickshell
import qs.components

Singleton {
    id: root

    property var connections: WindowsInfo.vpnConnections()
    readonly property var current: connections.find(c => c.connected) ?? connections[0] ?? null
    readonly property bool connected: connections.some(c => c.connected)
    readonly property bool connecting: connections.some(c => c.state === "connecting")
    readonly property bool disconnecting: false

    // The active provider descriptor expected by the original UI.
    readonly property var active: ({
        name: "native",
        displayName: root.current?.name || "Windows VPN",
        interface: "",
        statusCmd: ["rasdial"],
        connectHint: null,
        service: "rasman"
    })
    readonly property var status: ({
        connected: root.connected,
        state: root.connected ? "connected" : (root.current?.state ?? "disconnected"),
        reason: "",
        authUrl: "",
        server: root.current?.name ?? ""
    })
    readonly property string providerName: active.name
    readonly property string interfaceName: ""
    readonly property var currentConfig: active
    readonly property var providers: []
    readonly property var selected: null
    readonly property var selectedProvider: ""
    readonly property bool connectPending: false
    readonly property bool disconnectPending: false
    property double connectedSince: 0
    property string bytesIn: ""
    property string bytesOut: ""
    property int pingMs: -1
    property string serverLocation: ""
    readonly property bool busy: connecting || disconnecting

    Timer {
        interval: 1500
        running: true
        repeat: true
        onTriggered: root.connections = WindowsInfo.vpnConnections()
    }

    function refresh(): void {
        connections = WindowsInfo.vpnConnections();
    }

    function checkStatus(): void {
        connections = WindowsInfo.vpnConnections();
    }

    function refreshStats(): void {}

    function selectManagedProvider(): bool {
        return root.current !== null;
    }

    function connect(): void {
        if (!current) {
            ManagedVPN.openSettings();
            return;
        }
        // Connects a dial-up/VPN phonebook entry; Windows prompts for
        // credentials in its own credential dialog when needed.
        WindowsInfo.launch(`rasdial "${current.name}"`);
    }

    function disconnect(): void {
        const conn = connections.find(c => c.connected);
        if (conn)
            WindowsInfo.launch(`rasdial "${conn.name}" /disconnect`);
    }
}
