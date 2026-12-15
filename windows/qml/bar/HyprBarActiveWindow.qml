// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

import QtQuick

// Centred active-window title, ported from
// shell/modules/bar/components/ActiveWindow.qml. The static sample title
// "Hyprstack / Creative" is the one shown in the recorded showcase demo; on
// Windows it is display-only sample data (real foreground-window tracking is
// deferred), so no popout or fake button behaviour is attached.
Item {
    id: root

    property real taskbarWidth: 0
    property real barHeight: Theme.barTopHeight
    property string windowTitle: "Hyprstack / Creative"

    readonly property real gap: 8 // Tokens.spacing.small

    implicitWidth: Math.min(root.taskbarWidth, icon.implicitWidth + title.implicitWidth + gap)
    implicitHeight: root.barHeight
    clip: true

    Accessible.role: Accessible.StaticText
    Accessible.name: root.windowTitle

    HyprBarIcon {
        id: icon

        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        text: "desktop_windows"
        color: Theme.primary
        font.pointSize: 15 // icon.small
    }

    TextMetrics {
        id: metrics

        text: root.windowTitle
        font.family: Theme.textFamily
        font.pointSize: 12 // body.small
        font.weight: 400
        font.letterSpacing: 1.4
        elide: Qt.ElideRight
        elideWidth: Math.max(0, root.taskbarWidth - icon.width - root.gap)
    }

    HyprBarText {
        id: title

        anchors.verticalCenter: parent.verticalCenter
        anchors.left: icon.right
        anchors.leftMargin: root.gap
        text: metrics.elidedText
        color: Theme.primary
        font.pointSize: 12
        letterSpacing: 1.4
    }
}
