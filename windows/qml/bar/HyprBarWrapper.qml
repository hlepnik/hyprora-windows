// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

import QtQuick

// Bar wrapper, ported from shell/modules/bar/BarWrapper.qml.
//
// The top (Scrolling) bar is contentWidth = 60 DIP high (innerWidth 40 +
// padding 10 * 2); the Stacking bar is 40 DIP high. Hypr.stacking toggles the
// atBottom state immediately, while Hypr.stackingProgress animates 0..1 with
// StyledAnim (default preset: 420 ms, Easing.OutCubic) and drives both the
// native panel window geometry (PanelWindow.stackingProgress) and the bar's
// slide/opacity here:
//   y       = atBottom ? 0 : height - barHeight
//   opacity = atBottom ? progress : 1 - progress
// The wrapper is clipped to the (moving) panel window and paints the
// m3surface strip that upstream ContentWindow provides behind the bar.
Item {
    id: root

    property bool stacking: false
    property real uiScale: Theme.barScale
    property real stackingProgress: stacking ? 1 : 0

    readonly property alias bar: content
    readonly property int padding: Math.max(Theme.spaceSmall, Math.round(10 * uiScale))
    readonly property real contentWidth: stacking
        ? 40 * uiScale
        : Theme.barInnerWidth + padding * 2

    signal powerClicked()
    signal layoutToggleRequested()

    clip: true

    // Hypr.qml: Behavior on stackingProgress { StyledAnim { bounded: true;
    // defaultDuration: 420; defaultEasing: Easing.OutCubic; ... } }
    Behavior on stackingProgress {
        NumberAnimation {
            duration: Theme.barStackingDuration
            easing.type: Easing.OutCubic
        }
    }

    function toggleStacking() {
        stacking = !stacking;
    }

    // m3surface strip behind the bar (supplied by ContentWindow upstream).
    Rectangle {
        anchors.fill: parent
        color: Theme.surface
    }

    HyprBar {
        id: content

        anchors.left: parent.left
        anchors.right: parent.right
        height: root.contentWidth
        y: root.stacking ? 0 : root.height - height
        opacity: root.stacking ? root.stackingProgress : 1 - root.stackingProgress
        stacking: root.stacking
        uiScale: root.uiScale
        onPowerClicked: root.powerClicked()
        onLayoutToggleRequested: root.layoutToggleRequested()
    }
}
