// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

import QtQuick

// Material Symbols Rounded glyph. Ported from shell/components/MaterialIcon.qml:
// filled variable glyphs use native rendering to keep overlapping contours crisp.
Text {
    id: root

    property real glyphSize: 18
    property real fill: 0
    property real weightValue: 500
    property real grade: -25

    color: Theme.text
    renderType: Text.NativeRendering
    textFormat: Text.PlainText
    wrapMode: Text.NoWrap
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter

    font.family: Theme.iconFamily
    font.pixelSize: root.glyphSize
    font.weight: root.weightValue
    font.variableAxes: ({
        "FILL": root.fill,
        "GRAD": root.grade,
        "opsz": root.glyphSize,
        "wght": root.weightValue
    })
}
