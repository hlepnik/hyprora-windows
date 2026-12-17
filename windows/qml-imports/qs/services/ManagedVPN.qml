// Windows adapter for qs.services.ManagedVPN.  The Linux service manages a
// Python VPN helper; on Windows the equivalent settings live in the native
// Windows VPN settings page and connections are enumerated through RAS.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property var data: state
    property var state: ({ profiles: [], groups: [], routes: [], selectedProfile: "", mode: "tun", installed: true, canTun: true, connected: false })
    readonly property var profiles: state.profiles ?? []
    readonly property var selectedProfile: profiles.find(p => p.id === state.selectedProfile) ?? profiles[0] ?? null
    readonly property bool connected: VPN.connected
    readonly property bool needsSetup: profiles.length === 0
    readonly property bool busy: false
    property string action
    property string error
    property var locationCodes: ({})
    property bool loaded: true

    signal operationFinished(command: string, success: bool)

    function refresh(): void {
        const profiles = VPN.connections.map(c => ({ id: c.name, name: c.name, country: "" }));
        let selected = state.selectedProfile;
        if (!profiles.some(p => p.id === selected))
            selected = profiles[selectedIndex()]?.id ?? profiles[0]?.id ?? "";
        state = Object.assign({}, state, {
            profiles: profiles,
            selectedProfile: selected,
            connected: VPN.connected
        });
    }

    function selectedIndex(): int {
        const idx = VPN.connections.findIndex(c => c.connected);
        return idx < 0 ? 0 : idx;
    }

    function refreshLocations(): void {}

    function openSettings(): void {
        WindowsInfo.launch("ms-settings:network-vpn");
    }

    function connectSelected(): void {
        const profile = selectedProfile;
        if (!profile) {
            openSettings();
            return;
        }
        WindowsInfo.launch(`rasdial "${profile.name}"`);
        operationFinished("connect", true);
    }

    function disconnectSelected(): void {
        VPN.disconnect();
        operationFinished("disconnect", true);
    }

    function run(command: string, value: var): void {
        if (command === "select") {
            state = Object.assign({}, state, { selectedProfile: value?.id ?? "" });
            operationFinished(command, true);
        } else if (command === "connect") {
            connectSelected();
        } else if (command === "disconnect") {
            disconnectSelected();
        } else {
            operationFinished(command, false);
        }
    }

    onProfilesChanged: error = ""
}
