// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

import QtQuick

// Root surface of a single Hyprora panel window (module Hyprora.Ui).
// P1.2: faithful Windows port of the Hyprstack bar (BarWrapper.qml + Bar.qml).
// The overlay window starts 60 DIP high (top / Scrolling bar) and interpolates
// to 40 DIP at the bottom of the available work area (bottom / Stacking bar)
// while stackingProgress animates 0..1. The work area is never reserved.
//
// stacking is a TEMPORARY internal simulator of Hyprland's Scrolling/Stacking
// layout mode (Hypr.stacking); it is not a real window manager or Hyprland
// integration. The bar carries a clearly labelled test toggle for it.
PanelWindow {
    id: root

    heightLogical: Theme.barTopHeight            // 60 DIP (top bar)
    stackingHeightLogical: Theme.barStackingHeight // 40 DIP (stacking bar)
    stackingProgress: barWrapper.stackingProgress
    color: "transparent"

    // Exposed for diagnostics and the manual acceptance harness.
    // (`stackingProgress` itself is the PanelWindow geometry property above,
    // bound to barWrapper.stackingProgress; it must not be aliased again.)
    readonly property alias bar: barWrapper.bar
    readonly property alias simulatedStacking: barWrapper.stacking

    HyprBarWrapper {
        id: barWrapper

        anchors.fill: parent
        onPowerClicked: root.requestClose()
        onLayoutToggleRequested: toggleStacking()
    }

    function toggleStacking() {
        barWrapper.toggleStacking();
    }
}
