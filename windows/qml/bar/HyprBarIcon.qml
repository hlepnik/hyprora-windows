// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

import QtQuick

// Bar Material Symbols glyph, ported from shell/components/MaterialIcon.qml.
// The upstream icon fonts are sized in points (icon.small = int(20/1.33) = 15,
// icon.medium = int(24/1.33) = 18) and filled glyphs use native rendering.
Text {
    id: root

    property real fill: 0
    property real weightValue: 400
    property real grade: -25
    // Reading the resolved font size through a plain property keeps the
    // variableAxes binding from referring to the font group it belongs to.
    readonly property real resolvedPointSize: root.font.pointSize

    color: Theme.text
    renderType: Text.NativeRendering
    textFormat: Text.PlainText
    wrapMode: Text.NoWrap
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter

    font.family: Theme.iconFamily
    font.weight: root.weightValue
    font.pointSize: 15
    font.variableAxes: ({
        "FILL": root.fill,
        "GRAD": root.grade,
        "opsz": root.resolvedPointSize,
        "wght": root.weightValue
    })

    Behavior on color {
        ColorAnimation {
            duration: Theme.durationSlowEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.curveSlowEffects
        }
    }
}
