// Windows adapter stub for qs.modules.bar.components.VpnToggle.
// VPN integration (upstream: NetworkManager / managed VPN service) is not
// available on Windows yet.  The entry is disabled in the default bar layout,
// so this item is a zero-sized placeholder exposing the required property.
import QtQuick

Item {
    id: root

    required property var screenState

    visible: false
    implicitWidth: 0
    implicitHeight: 0
}
