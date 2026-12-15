// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

import QtQuick

// Google Sans Flex text with the same variable axes and distance-field
// rendering used by shell/components/StyledText.qml and FontBuilder.
Text {
    id: root

    property real weightValue: 500
    property real roundness: 25
    property real opticalSize: root.font.pixelSize

    color: Theme.text
    renderType: Text.QtRendering
    textFormat: Text.PlainText
    wrapMode: Text.NoWrap
    verticalAlignment: Text.AlignVCenter

    font.family: Theme.textFamily
    font.weight: root.weightValue
    font.variableAxes: ({
        "opsz": root.opticalSize,
        "wght": root.weightValue,
        "ROND": root.roundness
    })
}
