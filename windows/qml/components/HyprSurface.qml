// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

import QtQuick

// Rounded Material 3 surface used for the panel shell and its group pills.
// Ported from the visual language of shell/components/StyledRect.qml and
// shell/modules/bar/components/GroupBackground.qml.
Rectangle {
    id: root

    property bool topHighlight: true
    property color highlightColor: Theme.alpha(Theme.text, 0.06)

    color: Theme.surfaceLow
    radius: Theme.radiusLarge
    antialiasing: true
    border.width: 1
    border.color: Theme.alpha(Theme.outlineVariant, 0.42)

    // Fine inner highlight along the top edge: gives the flat tonal surface a
    // crisp, tactile rim without a decorative gradient.
    Rectangle {
        visible: root.topHighlight
        anchors.top: parent.top
        anchors.topMargin: root.border.width
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: root.radius
        anchors.rightMargin: root.radius
        height: 1
        color: root.highlightColor
        antialiasing: true
    }
}
