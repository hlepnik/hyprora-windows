// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

import QtQuick
import QtQuick.Layouts

// One status glyph inside HyprBarStatusIcons. Mirrors the EntryWrapper in
// shell/modules/bar/components/StatusIcons.qml: left/right layout margins of
// half the group spacing (2 DIP for audio/microphone, 3 DIP otherwise, zero at
// the first/last present entry), and a FontMetrics-based vertical adjustment
// that centres the visible glyph rather than the font line box.
Item {
    id: root

    property string glyph: ""
    property string kind: "icon"      // "icon" | "mono"
    property int pointSize: 15
    property real fill: 0
    property real weightValue: 400
    property color colour: Theme.secondary
    property int margin: 3
    property bool first: false
    property bool last: false

    readonly property real gapBefore: first ? 0 : margin
    readonly property real gapAfter: last ? 0 : margin

    Layout.leftMargin: Math.round(gapBefore)
    Layout.rightMargin: Math.round(gapAfter)
    Layout.alignment: Qt.AlignVCenter

    implicitWidth: label.implicitWidth
    implicitHeight: label.implicitHeight

    Text {
        id: label

        text: root.glyph
        color: root.colour
        renderType: root.kind === "icon" ? Text.NativeRendering : Text.QtRendering
        textFormat: Text.PlainText
        wrapMode: Text.NoWrap
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        font.family: root.kind === "icon" ? Theme.iconFamily : Theme.monoFamily
        font.pointSize: root.pointSize
        font.weight: root.weightValue
        font.variableAxes: root.kind === "icon"
            ? { "FILL": root.fill, "GRAD": -25, "opsz": root.pointSize, "wght": root.weightValue }
            : ({})
    }

    FontMetrics {
        id: glyphMetrics
        font: label.font
    }

    // Same formula as StatusIcons.qml: centre the tight glyph bounds.
    Component.onCompleted: alignGlyph()
    onHeightChanged: alignGlyph()
    Connections {
        target: label
        function onTextChanged() { root.alignGlyph(); }
        function onFontChanged() { root.alignGlyph(); }
    }

    function alignGlyph() {
        const bounds = glyphMetrics.tightBoundingRect(label.text);
        label.y = (root.height - bounds.height) / 2 - label.baselineOffset - bounds.y;
    }
}
