// Windows adapter for qs.services.Notifs.  Windows toast notifications are
// not bridged yet; the service exposes the upstream surface with an empty
// notification list so the NotificationCenterButton renders its idle state.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    property var list: []
    readonly property var notClosed: []
    readonly property var popups: []
    readonly property int unreadCount: 0
    property bool dnd: false
    property bool loaded: true

    function markAllRead(): void {}
    function clearAll(): void {}
    function clearGroup(appName: string): void {}
}
