// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

pragma Singleton

import QtQuick

// Design tokens ported from the Hyprstack Shell sources:
// - palette: shell/assets/schemes/kanagawa/wave/dark.txt (M3 roles)
// - shape / spacing / motion: shell/plugin/src/Hyprstack/Config/tokens.hpp
// - fonts: shell/assets/google-sans-flex and shell/assets/material-symbols
QtObject {
    id: theme

    // ---------------------------------------------------------------------
    // Typography
    // ---------------------------------------------------------------------
    readonly property string textFamily: "Google Sans Flex"
    readonly property string iconFamily: "Material Symbols Rounded"

    // ---------------------------------------------------------------------
    // Palette: Kanagawa Wave, dark (M3 colour roles)
    // ---------------------------------------------------------------------
    readonly property color surfaceLowest: "#16161d"
    readonly property color surfaceLow: "#1a1a22"
    readonly property color surface: "#1f1f28"
    readonly property color surfaceBright: "#363646"
    readonly property color surfaceContainer: "#2a2a37"
    readonly property color surfaceContainerHigh: "#363646"
    readonly property color surfaceContainerHighest: "#54546d"

    readonly property color text: "#dcd7ba"
    readonly property color textVariant: "#c8c093"
    readonly property color outline: "#727169"
    readonly property color outlineVariant: "#54546d"

    readonly property color primary: "#7e9cd8"
    readonly property color textOnPrimary: "#16161d"
    readonly property color primaryContainer: "#2d4f67"

    readonly property color secondary: "#957fb8"
    readonly property color textOnSecondary: "#16161d"

    readonly property color tertiary: "#68ad99"
    readonly property color textOnTertiary: "#16161d"

    readonly property color error: "#e46876"
    readonly property color textOnError: "#16161d"

    readonly property color shadow: "#16161d"
    readonly property color scrim: "#000000"

    // ---------------------------------------------------------------------
    // Shape and spacing (DIP)
    // ---------------------------------------------------------------------
    readonly property int radiusExtraSmall: 4
    readonly property int radiusSmall: 8
    readonly property int radiusMedium: 12
    readonly property int radiusLarge: 16

    readonly property int spaceExtraSmall: 4
    readonly property int spaceSmall: 8
    readonly property int spaceMedium: 12
    readonly property int spaceLarge: 16

    // P1 panel metrics. The window itself stays 40 DIP high.
    readonly property int panelInsetX: 8
    readonly property int panelInsetY: 4
    readonly property int panelHeight: 32
    readonly property int groupHeight: 26
    readonly property int groupInset: 4
    readonly property int exitButtonSize: 30

    // ---------------------------------------------------------------------
    // Motion: M3 Expressive durations and Bezier spline curves
    // ---------------------------------------------------------------------
    readonly property int durationFastEffects: 150
    readonly property int durationDefaultEffects: 200
    readonly property int durationSlowEffects: 300
    readonly property int durationFastSpatial: 350
    readonly property int durationDefaultSpatial: 500

    // Curves are stored as BezierSpline point lists (c1, c2, end).
    readonly property var curveStandard: [0.2, 0.0, 0.0, 1.0, 1.0, 1.0]
    readonly property var curveFastEffects: [0.31, 0.94, 0.34, 1.0, 1.0, 1.0]
    readonly property var curveDefaultEffects: [0.34, 0.8, 0.34, 1.0, 1.0, 1.0]
    readonly property var curveSlowEffects: [0.34, 0.88, 0.34, 1.0, 1.0, 1.0]
    readonly property var curveFastSpatial: [0.42, 1.67, 0.21, 0.9, 1.0, 1.0]

    // ---------------------------------------------------------------------
    // Helpers
    // ---------------------------------------------------------------------
    function alpha(colour, opacity) {
        return Qt.rgba(colour.r, colour.g, colour.b, colour.a * opacity);
    }

    // Google Sans Flex axes used by the upstream FontBuilder (ROND defaults to 25).
    function textAxes(weight, pixelSize) {
        return { "opsz": pixelSize, "wght": weight, "ROND": 25 };
    }

    // Material Symbols Rounded axes (see shell/components/MaterialIcon.qml).
    function iconAxes(pixelSize, fill, weight, grade) {
        return { "FILL": fill, "GRAD": grade, "opsz": pixelSize, "wght": weight };
    }
}
