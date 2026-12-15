// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

import QtQuick

// Bar typography, ported from shell/components/StyledText.qml +
// shell/plugin/src/Hyprstack/Config/fontbuilder.cpp. Unlike the generic
// HyprText helper, the bar specifies fonts in points with the same variable
// axes (opsz = point size, wght, ROND = 25) and distance-field rendering that
// the upstream FontBuilder produces. A color transition mirrors CAnim.
Text {
    id: root

    property real weightValue: 400
    property real roundness: 25
    property real letterSpacing: 0
    readonly property real opticalPointSize: root.font.pointSize

    color: Theme.text
    renderType: Text.QtRendering
    textFormat: Text.PlainText
    wrapMode: Text.NoWrap
    verticalAlignment: Text.AlignVCenter

    font.family: Theme.textFamily
    font.weight: root.weightValue
    font.pointSize: 12
    font.letterSpacing: root.letterSpacing
    font.variableAxes: ({
        "opsz": root.opticalPointSize,
        "wght": root.weightValue,
        "ROND": root.roundness
    })

    Behavior on color {
        ColorAnimation {
            duration: Theme.durationSlowEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.curveSlowEffects
        }
    }
}
