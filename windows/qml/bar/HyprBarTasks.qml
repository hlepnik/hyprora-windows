// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

import QtQuick

// Stacking-mode taskbar, ported from shell/modules/bar/components/Tasks.qml.
// Shows the simulated demo group: one active "kitty" application with two
// windows. All metrics follow upstream: 40 DIP capsule with GroupBackground
// (2*scale vertical inset while stacking), 4 DIP flickable margins, 4 DIP row
// spacing, active selection pill 28 DIP high inset 6 DIP, tile width
// min(210, max(100, (maxWidth - 8) / n)), 20 DIP icon at x=9, label inset
// 37/39 DIP at body.small (12pt), and the 24x20 multiplicity glyph at
// rightMargin 10. Clicking/activating real windows is deferred: the tile is
// hoverable (0.12 state overlay) but does not pretend to switch windows.
Item {
    id: root

    clip: true
    property real maxWidth: 0
    property bool stacking: true
    // Simulated task groups (upstream builds these from Hypr.taskWindows).
    readonly property int groupCount: 1
    property int windowCount: 2

    readonly property bool compact: groupCount > 0
        && (maxWidth - 8 - (groupCount - 1) * 4) / groupCount < 100 * Theme.barScale
    readonly property real buttonHeight: Math.max(0, height - 8 - 4 * Theme.barScale)
    readonly property real buttonInset: (height - buttonHeight) / 2
    readonly property real tileWidth: compact
        ? 40 * Theme.barScale
        : Math.min(210 * Theme.barScale,
                   Math.max(100 * Theme.barScale,
                            (maxWidth - 8 - (groupCount - 1) * 4) / Math.max(1, groupCount)))

    implicitWidth: Math.min(maxWidth, taskRow.implicitWidth + 8)
    implicitHeight: 40 * Theme.barScale

    Accessible.role: Accessible.List
    Accessible.name: "Taskbar (simulated): kitty, 2 windows"

    // GroupBackground
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        height: Math.max(0, root.height - (root.stacking ? 2 * Theme.barScale * 2 : 0))
        z: -1
        radius: height / 2
        color: Theme.surfaceContainer
        antialiasing: true
    }

    Flickable {
        id: taskFlickable

        anchors.fill: parent
        anchors.leftMargin: 4
        anchors.rightMargin: 4
        contentWidth: taskRow.implicitWidth
        contentHeight: height
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        // Active task selection pill (m3primary, 28 DIP high).
        Rectangle {
            x: 0
            y: root.buttonInset
            width: root.tileWidth
            height: root.buttonHeight
            radius: height / 2
            color: Theme.primary
            antialiasing: true
        }

        Row {
            id: taskRow

            spacing: 4 // Tokens.spacing.extraSmall

            Item {
                id: tile

                width: root.tileWidth
                height: root.implicitHeight

                readonly property bool active: true
                readonly property bool emphasized: true
                readonly property bool hovered: mouse.containsMouse

                // Hover overlay.
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: root.buttonInset
                    width: parent.width
                    height: root.buttonHeight
                    radius: height / 2
                    antialiasing: true
                    color: tile.hovered
                        ? Theme.alpha(tile.emphasized ? Theme.textOnPrimary : Theme.text, 0.12)
                        : "transparent"
                }

                // App icon fallback (Material Symbols) for the simulated kitty
                // terminal application, 20 DIP at x=9 (or centred if compact).
                HyprBarIcon {
                    id: appIcon

                    x: root.compact ? (parent.width - width) / 2 : 9 * Theme.barScale
                    anchors.verticalCenter: parent.verticalCenter
                    width: 20 * Theme.barScale
                    text: "terminal"
                    fill: 1
                    color: tile.emphasized ? Theme.textOnPrimary : Theme.text
                    font.pointSize: 15 // icon.small
                }

                HyprBarText {
                    anchors.left: parent.left
                    anchors.leftMargin: 37 * Theme.barScale
                    anchors.right: parent.right
                    anchors.rightMargin: (root.windowCount > 1 ? 39 : 9) * Theme.barScale
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !root.compact
                    text: "kitty"
                    elide: Text.ElideRight
                    color: tile.emphasized ? Theme.textOnPrimary : Theme.text
                    font.pointSize: 12 // body.small
                }

                // Window-count multiplicity glyph: min(windows, 3) stacked
                // rounded rectangles (15x12, radius 3, offset 4, ink onPrimary).
                Item {
                    id: multiplicity

                    readonly property int count: Math.min(root.windowCount, 3)
                    readonly property color ink: tile.emphasized ? Theme.textOnPrimary : Theme.textVariant

                    anchors.right: parent.right
                    anchors.rightMargin: 10 * Theme.barScale
                    anchors.verticalCenter: parent.verticalCenter
                    width: 24 * Theme.barScale
                    height: 20 * Theme.barScale
                    visible: root.windowCount > 1 && !root.compact

                    Repeater {
                        model: multiplicity.count

                        Rectangle {
                            required property int index

                            x: index * 4
                            y: (multiplicity.count - index - 1) * 4
                            width: 15 * Theme.barScale
                            height: 12 * Theme.barScale
                            radius: 3 * Theme.barScale
                            color: tile.emphasized ? Theme.primary : Theme.surfaceContainer
                            border.width: 1.5
                            border.color: multiplicity.ink
                            antialiasing: true

                            Rectangle {
                                x: 3
                                y: 3
                                width: parent.width - 6
                                height: 1 * Theme.barScale
                                color: multiplicity.ink
                            }
                        }
                    }
                }

                MouseArea {
                    id: mouse

                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton
                    preventStealing: true
                    cursorShape: Qt.PointingHandCursor
                }
            }
        }
    }
}
