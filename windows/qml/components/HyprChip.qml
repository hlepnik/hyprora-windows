// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

import QtQuick
import QtQuick.Layouts

// Small M3 tonal label chip (optional leading icon + short text).
Rectangle {
    id: root

    property string text: ""
    property string icon: ""
    property color foreground: Theme.tertiary
    property color background: Theme.alpha(Theme.tertiary, 0.12)
    property color borderColor: Theme.alpha(Theme.tertiary, 0.28)
    property color iconColor: root.foreground
    property int textPixelSize: 11
    property real textWeight: 600
    property real letterSpacing: 0.2
    property real iconSize: 13
    property real iconFill: 1
    property real horizontalPadding: 7

    implicitWidth: row.implicitWidth + horizontalPadding * 2
    implicitHeight: 18
    radius: Theme.radiusSmall
    color: root.background
    border.width: 1
    border.color: root.borderColor
    antialiasing: true

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 4

        HyprIcon {
            visible: root.icon.length > 0
            text: root.icon
            glyphSize: root.iconSize
            fill: root.iconFill
            weightValue: 500
            grade: -20
            color: root.iconColor
            Layout.preferredWidth: root.iconSize + 1
            Layout.preferredHeight: root.iconSize + 1
            Layout.alignment: Qt.AlignVCenter
        }
        HyprText {
            visible: root.text.length > 0
            text: root.text
            color: root.foreground
            font.pixelSize: root.textPixelSize
            font.letterSpacing: root.letterSpacing
            weightValue: root.textWeight
            Layout.alignment: Qt.AlignVCenter
        }
    }
}
