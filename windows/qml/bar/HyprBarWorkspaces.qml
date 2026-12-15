// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

import QtQuick

// Workspace switcher, visually ported from the recorded demo (showcase.gif):
// a single m3primary capsule with dark m3onPrimary workspace glyphs, the
// focused workspace as a small dot and five further workspaces as rounded
// squares. NOTE: shell/modules/bar/components/workspaces/Workspaces.qml at
// this revision paints a surfaceContainer capsule with a separate primary
// ActiveIndicator behind the focused workspace; the demo GIF does not match
// that source, and this port follows the demo as the visual reference (see
// windows/docs/P1.2_VISUAL_COMPARISON.md). Workspace switching is deferred:
// the capsule is display-only (six simulated workspaces, no fake input).
Item {
    id: root

    readonly property int workspaceCount: 6
    readonly property int focusedIndex: 0
    readonly property int itemSize: 18
    readonly property int itemGap: 4
    readonly property int inset: 4

    implicitWidth: workspaceCount * itemSize + (workspaceCount - 1) * itemGap + inset * 2
    implicitHeight: Theme.barInnerWidth

    Accessible.role: Accessible.StaticText
    Accessible.name: "Workspaces (simulated): 6, workspace 1 active"

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Theme.primary
        antialiasing: true
    }

    Row {
        anchors.centerIn: parent
        spacing: root.itemGap

        Repeater {
            model: root.workspaceCount

            Item {
                required property int index
                readonly property bool focused: index === root.focusedIndex

                width: root.itemSize
                height: root.itemSize

                Rectangle {
                    anchors.centerIn: parent
                    width: parent.focused ? 8 : 16
                    height: width
                    radius: parent.focused ? width / 2 : 4.5
                    color: Theme.textOnPrimary
                    antialiasing: true
                }
            }
        }
    }
}
