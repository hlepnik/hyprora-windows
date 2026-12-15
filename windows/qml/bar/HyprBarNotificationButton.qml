// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

import QtQuick

// Notification-centre button, ported from
// shell/modules/bar/components/NotificationCenterButton.qml: layout width is
// icon.implicitHeight + 8, a circular StateLayer of the same diameter is
// centred on the item, and the icon uses icon.small at Bold weight. Unread
// count and sidebar state are simulated sample data; opening the notification
// sidebar on Windows is deferred, so pressing the button only plays the state
// layer ripple and does not pretend to open anything.
Item {
    id: root

    property bool sidebarOpen: false
    property int unreadCount: 0
    property bool dnd: false

    readonly property bool active: root.sidebarOpen || root.unreadCount > 0
    readonly property real layerSize: Math.max(32, icon.implicitHeight + 8)

    implicitWidth: icon.implicitHeight + 8
    implicitHeight: icon.implicitHeight

    Accessible.role: Accessible.Button
    Accessible.name: "Notification center (not wired on Windows)"
    Accessible.description: "Simulated unread notifications: " + root.unreadCount

    HyprBarStateLayer {
        anchors.centerIn: parent
        width: root.layerSize
        height: root.layerSize
        stateColor: Theme.text
        cornerRadius: width / 2
    }

    HyprBarIcon {
        id: icon

        anchors.centerIn: parent
        text: root.dnd ? "notifications_paused" : "notifications"
        color: root.active ? Theme.primary : Theme.secondary
        weightValue: 700 // icon.small weight(Font.Bold)
        fill: root.active ? 1 : 0
        font.pointSize: 15
    }
}
